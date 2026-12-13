"""Run: DJANGO_SETTINGS_MODULE=store.test_settings python -m django test store -v 2
In-memory database, local mail, Paystack mocked: nothing leaves the machine."""
import hashlib
import hmac
import io
import json
from datetime import timedelta
from decimal import Decimal
from unittest import mock

from django.contrib.auth import get_user_model
from django.core import mail
from django.core.cache import cache
from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import TestCase, override_settings
from django.utils import timezone
from rest_framework.authtoken.models import Token
from rest_framework.test import APIClient

from store import tasks
from store.models import Order, Product, Store, StoreEmail
from store.testapp.models import Company


def access_check(user, company_id):
    """Test stand-in for exvr.company_access.can_access."""
    return bool(user and user.is_authenticated and (user.is_superuser or user.username == f'member-{company_id}'))


def png():
    from PIL import Image
    buf = io.BytesIO()
    Image.new('RGB', (8, 8), (200, 30, 30)).save(buf, 'PNG')
    return SimpleUploadedFile('photo.png', buf.getvalue(), content_type='image/png')


class Base(TestCase):
    def setUp(self):
        cache.clear()
        self.company = Company.objects.create(name='Leon Co.', email='owner@leon.example', phone='0110000000', address='1 Main Rd', city='Cape Town')
        self.other = Company.objects.create(name='Fish and Chips', email='fc@example.com')
        self.store = Store.objects.create(
            company=self.company, name='Leon Co. Supplies', slug='leon', is_published=True, contact_email='shop@leon.example',
            physical_address='1 Main Rd, Cape Town', returns_policy='Returns within 7 days.', delivery_fee=Decimal('80.00'),
            free_delivery_over=Decimal('1000.00'), delivery_areas=['Cape Town', '8001'], offers_collection=True,
            collection_address='1 Main Rd', accepts_pay_later=True, pay_later_instructions='EFT to Leon Co.',
            accepts_paystack=True, paystack_subaccount_code='ACCT_test')
        self.ice = Product.objects.create(store=self.store, name='Ice bag 5 kg', price=Decimal('45.00'), stock=10)
        self.gas = Product.objects.create(store=self.store, name='LPG 9 kg refill', price=Decimal('399.00'))
        self.hidden = Product.objects.create(store=self.store, name='Old item', price=Decimal('10.00'), is_active=False)
        User = get_user_model()
        self.member = User.objects.create_user('member-%d' % self.company.pk, email='m@leon.example')
        self.outsider = User.objects.create_user('member-%d' % self.other.pk, email='x@fc.example')
        self.client = APIClient()

    def as_user(self, user):
        c = APIClient()
        c.credentials(HTTP_AUTHORIZATION='Token ' + Token.objects.get_or_create(user=user)[0].key)
        return c

    def checkout(self, **over):
        data = {'store': 'leon', 'items': [{'product_id': self.ice.pk, 'quantity': 2}, {'product_id': self.gas.pk, 'quantity': 1}],
                'customer_name': 'Thandi', 'customer_email': 'thandi@example.com', 'customer_phone': '0821234567',
                'fulfilment': 'delivery', 'address_line1': '5 Long St', 'city': 'Cape Town', 'postal_code': '8001',
                'payment_method': 'pay_later', 'accept_terms': True, **over}
        return self.client.post('/api/store/checkout/', data, format='json')


class PublicStoreTests(Base):
    def test_lists_published_stores_and_active_products_only(self):
        Store.objects.create(company=self.other, name='Hidden', slug='hidden', is_published=False)
        r = self.client.get('/api/store/stores/')
        self.assertEqual([s['slug'] for s in r.json()['stores']], ['leon'])
        self.assertEqual(r.json()['stores'][0]['product_count'], 2)
        detail = self.client.get('/api/store/stores/leon/').json()
        self.assertEqual([p['name'] for p in detail['products']], ['Ice bag 5 kg', 'LPG 9 kg refill'])
        self.assertEqual(detail['payment_methods'], ['paystack', 'pay_later'])
        self.assertEqual(self.client.get('/api/store/stores/hidden/').status_code, 404)
        self.assertEqual(self.client.get(f'/api/store/products/{self.hidden.pk}/').status_code, 404)
        self.assertEqual([p['name'] for p in self.client.get('/api/store/products/?q=lpg').json()['products']], ['LPG 9 kg refill'])


class CheckoutTests(Base):
    def test_pay_later_order_uses_server_prices_reserves_stock_and_emails_both(self):
        r = self.checkout(items=[{'product_id': self.ice.pk, 'quantity': 2, 'price': '0.01'}, {'product_id': self.gas.pk, 'quantity': 1}])
        self.assertEqual(r.status_code, 201, r.content)
        o = r.json()['order']
        self.assertEqual((o['subtotal'], o['delivery_fee'], o['total'], o['status']), ('489.00', '80.00', '569.00', 'new'))
        self.ice.refresh_from_db()
        self.assertEqual(self.ice.stock, 8)
        self.assertEqual(sorted(StoreEmail.objects.values_list('kind', flat=True)), ['customer_placed', 'store_new_order'])
        self.assertEqual(StoreEmail.objects.get(kind='store_new_order').recipient, 'shop@leon.example')
        self.assertIn(r.json()['access_token'], r.json()['tracking_url'])

    def test_free_delivery_threshold_and_collection(self):
        r = self.checkout(items=[{'product_id': self.gas.pk, 'quantity': 3}])
        self.assertEqual(r.json()['order']['delivery_fee'], '0.00')
        r = self.checkout(fulfilment='collection', address_line1='', city='', postal_code='')
        self.assertEqual(r.status_code, 201)
        self.assertEqual(r.json()['order']['delivery_fee'], '0.00')
        self.assertIsNone(r.json()['order']['address'])

    def test_rejections(self):
        cases = [
            (dict(city='Durban', postal_code='4001'), 'city'),
            (dict(accept_terms=False), 'accept_terms'),
            (dict(items=[{'product_id': self.ice.pk, 'quantity': 11}]), 'items'),
            (dict(items=[{'product_id': self.hidden.pk, 'quantity': 1}]), 'items'),
            (dict(items=[]), 'items'),
            (dict(customer_email='not-an-email'), 'customer_email'),
            (dict(address_line1=''), 'address_line1'),
            (dict(store='nope'), 'store'),
        ]
        for over, field in cases:
            r = self.checkout(**over)
            self.assertEqual((r.status_code, r.json().get('field')), (400, field), over)
        self.store.offers_collection = False
        self.store.save()
        self.assertEqual(self.checkout(fulfilment='collection').json()['field'], 'fulfilment')
        self.ice.refresh_from_db()
        self.assertEqual(self.ice.stock, 10, 'failed checkouts reserve nothing')
        self.assertEqual(Order.objects.count(), 0)


SIG = lambda body: hmac.new(b'sk_test_only', body, hashlib.sha512).hexdigest()


class PaystackTests(Base):
    def pay(self):
        with mock.patch('store.paystack._call', return_value={'authorization_url': 'https://checkout.paystack.com/abc'}) as call:
            r = self.checkout(payment_method='paystack')
        self.assertEqual(r.status_code, 201, r.content)
        payload = call.call_args[0][2]
        self.assertEqual((payload['amount'], payload['currency'], payload['subaccount'], payload['bearer']), (56900, 'ZAR', 'ACCT_test', 'subaccount'))
        self.assertEqual(r.json()['payment_url'], 'https://checkout.paystack.com/abc')
        return Order.objects.get(reference=r.json()['order']['reference'])

    def webhook(self, reference, signature=None):
        body = json.dumps({'event': 'charge.success', 'data': {'reference': reference}}).encode()
        return self.client.post('/api/store/paystack/webhook/', body, content_type='application/json',
                                HTTP_X_PAYSTACK_SIGNATURE=signature or SIG(body))

    def test_online_payment_confirmed_by_verified_webhook(self):
        order = self.pay()
        self.assertEqual((order.status, order.payment_status), ('awaiting_payment', 'unpaid'))
        self.assertEqual(list(StoreEmail.objects.values_list('kind', flat=True)), ['customer_placed'], 'the store hears about it once paid')
        self.assertEqual(self.webhook(order.payment_reference, signature='forged').status_code, 401)
        verified = {'status': 'success', 'amount': 56900, 'currency': 'ZAR'}
        with mock.patch('store.paystack._call', return_value=verified) as call:
            self.assertEqual(self.webhook(order.payment_reference).status_code, 200)
            self.webhook(order.payment_reference)  # Paystack retries are harmless
        self.assertIn(f'/transaction/verify/{order.payment_reference}', call.call_args[0][1])
        order.refresh_from_db()
        self.assertEqual((order.status, order.payment_status), ('new', 'paid'))
        self.assertEqual(sorted(StoreEmail.objects.values_list('kind', flat=True)), ['customer_paid', 'customer_placed', 'store_new_order'])

    def test_wrong_amount_is_not_paid_and_earlier_attempts_still_count(self):
        order = self.pay()
        with mock.patch('store.paystack._call', return_value={'authorization_url': 'https://checkout.paystack.com/2'}):
            r = self.client.post(f'/api/store/orders/{order.reference}/pay/?t={order.access_token}')
        self.assertEqual(r.status_code, 200)
        order.refresh_from_db()
        self.assertTrue(order.payment_reference.endswith('-2'))
        with mock.patch('store.paystack._call', return_value={'status': 'success', 'amount': 100, 'currency': 'ZAR'}):
            self.webhook(f'{order.reference}-1')
        order.refresh_from_db()
        self.assertEqual(order.payment_status, 'unpaid')
        with mock.patch('store.paystack._call', return_value={'status': 'success', 'amount': 56900, 'currency': 'ZAR'}):
            self.webhook(f'{order.reference}-1')
        order.refresh_from_db()
        self.assertEqual(order.payment_status, 'paid')

    def test_unpaid_orders_expire_and_release_stock_unless_paystack_says_paid(self):
        a, b = self.pay(), self.pay()
        Order.objects.filter(pk__in=[a.pk, b.pk]).update(created_at=timezone.now() - timedelta(hours=3))
        self.ice.refresh_from_db()
        self.assertEqual(self.ice.stock, 6)

        def answer(method, path, *args, **kw):
            return {'status': 'success', 'amount': 56900, 'currency': 'ZAR'} if b.reference in path else {'status': 'abandoned'}
        with mock.patch('store.paystack._call', side_effect=answer):
            self.assertEqual(tasks.expire_unpaid()['expired'], 2)
        a.refresh_from_db(); b.refresh_from_db(); self.ice.refresh_from_db()
        self.assertEqual((a.status, b.status, b.payment_status), ('cancelled', 'new', 'paid'))
        self.assertEqual(self.ice.stock, 8)

    def test_verify_after_return_from_paystack(self):
        order = self.pay()
        with mock.patch('store.paystack._call', return_value={'status': 'success', 'amount': 56900, 'currency': 'ZAR'}):
            r = self.client.post(f'/api/store/orders/{order.reference}/verify/?t={order.access_token}', {'reference': order.payment_reference}, format='json')
        self.assertEqual(r.json()['payment_status'], 'paid')


class TrackingTests(Base):
    def test_order_link_needs_its_token_or_the_buyer(self):
        ref = self.checkout().json()['order']['reference']
        order = Order.objects.get(reference=ref)
        self.assertEqual(self.client.get(f'/api/store/orders/{ref}/').status_code, 404)
        self.assertEqual(self.client.get(f'/api/store/orders/{ref}/?t=wrong').status_code, 404)
        r = self.client.get(f'/api/store/orders/{ref}/?t={order.access_token}')
        self.assertEqual((r.status_code, r.json()['status']), (200, 'new'))
        self.assertNotIn('customer', r.json())
        buyer = get_user_model().objects.create_user('buyer', email='Thandi@example.com')
        self.assertEqual(self.as_user(buyer).get(f'/api/store/orders/{ref}/').status_code, 200)
        self.assertEqual([o['reference'] for o in self.as_user(buyer).get('/api/store/orders/mine/').json()['orders']], [ref])


class ManageTests(Base):
    def test_another_company_cannot_manage_or_see_orders(self):
        c = self.as_user(self.outsider)
        pk = self.company.pk
        for url in [f'/api/store/manage/{pk}/store/', f'/api/store/manage/{pk}/products/', f'/api/store/manage/{pk}/orders/', f'/api/store/manage/{pk}/summary/']:
            self.assertEqual(c.get(url).status_code, 403, url)
        self.assertEqual(c.patch(f'/api/store/manage/{pk}/store/', {'name': 'Hijack'}, format='json').status_code, 403)
        self.assertEqual(self.client.get(f'/api/store/manage/{pk}/orders/').status_code, 401)

    def test_create_store_and_publish_only_when_complete(self):
        c = self.as_user(self.outsider)
        pk = self.other.pk
        r = c.get(f'/api/store/manage/{pk}/store/').json()
        self.assertIsNone(r['store'])
        self.assertEqual(r['defaults']['name'], 'Fish and Chips')
        r = c.patch(f'/api/store/manage/{pk}/store/', {'name': 'Fish and Chips', 'is_published': True}, format='json')
        self.assertEqual((r.status_code, r.json()['field']), (400, 'is_published'))
        self.assertIn('returns policy', r.json()['error'])
        r = c.patch(f'/api/store/manage/{pk}/store/', {'name': 'Fish and Chips', 'contact_email': 'fc@example.com', 'physical_address': '2 Beach Rd',
                                                       'returns_policy': '7 days', 'delivery_fee': '50', 'delivery_areas': 'Durban, 4001',
                                                       'is_published': True}, format='json')
        self.assertEqual(r.status_code, 200, r.content)
        s = r.json()['store']
        self.assertEqual((s['slug'], s['delivery_areas'], s['delivery_fee'], s['is_published']), ('fish-and-chips', ['Durban', '4001'], '50.00', True))
        self.assertEqual(c.patch(f'/api/store/manage/{pk}/store/', {'slug': 'leon'}, format='json').json()['field'], 'slug')

    def test_products_and_photos(self):
        c = self.as_user(self.member)
        pk = self.company.pk
        r = c.post(f'/api/store/manage/{pk}/products/', {'name': 'Cooler box', 'price': '899.9', 'stock': '4', 'category': 'Equipment'}, format='json')
        self.assertEqual(r.status_code, 201, r.content)
        pid = r.json()['product']['id']
        self.assertEqual(r.json()['product']['price'], '899.90')
        self.assertEqual(c.post(f'/api/store/manage/{pk}/products/', {'name': 'Free', 'price': '0'}, format='json').json()['field'], 'price')
        r = c.post(f'/api/store/manage/{pk}/products/{pid}/images/', {'image': png()}, format='multipart')
        self.assertEqual(r.status_code, 201, r.content)
        url = r.json()['product']['images'][0]['url']
        self.assertTrue(url.startswith('https://api.example.com/media/store/products/'))
        bad = SimpleUploadedFile('x.png', b'not an image', content_type='image/png')
        self.assertEqual(c.post(f'/api/store/manage/{pk}/products/{pid}/images/', {'image': bad}, format='multipart').status_code, 400)
        self.assertEqual(c.patch(f'/api/store/manage/{pk}/products/{pid}/', {'stock': ''}, format='json').json()['product']['stock'], None)
        self.assertEqual(c.delete(f'/api/store/manage/{pk}/products/{pid}/').status_code, 204)

    def test_fulfilment_flow_emails_and_cancel_releases_stock(self):
        ref = self.checkout().json()['order']['reference']
        c = self.as_user(self.member)
        base = f'/api/store/manage/{self.company.pk}/orders/{ref}/'
        listing = c.get(f'/api/store/manage/{self.company.pk}/orders/').json()
        self.assertEqual((listing['total'], listing['counts']['open']), (1, 1))
        detail = c.get(base).json()['order']
        self.assertEqual(detail['customer']['email'], 'thandi@example.com')
        self.assertNotIn('ready_for_collection', [s['status'] for s in detail['next_statuses']])
        self.assertEqual(c.post(base + 'status/', {'status': 'delivered'}, format='json').status_code, 409)
        r = c.post(base + 'status/', {'status': 'dispatched', 'courier': 'The Courier Guy', 'tracking_number': 'TCG123', 'note': 'Arrives Friday'}, format='json')
        self.assertEqual(r.json()['order']['status'], 'dispatched')
        email = StoreEmail.objects.get(kind='customer_dispatched')
        self.assertIn('TCG123', email.body)
        self.assertIn('Arrives Friday', email.body)
        self.assertEqual(c.post(base + 'paid/', {}, format='json').json()['order']['payment_status'], 'paid')
        self.assertEqual(c.post(base + 'status/', {'status': 'delivered'}, format='json').json()['order']['status'], 'delivered')
        self.assertEqual(c.post(base + 'status/', {'status': 'cancelled'}, format='json').status_code, 409)

        ref2 = self.checkout().json()['order']['reference']
        self.ice.refresh_from_db()
        self.assertEqual(self.ice.stock, 6)
        c.post(f'/api/store/manage/{self.company.pk}/orders/{ref2}/status/', {'status': 'cancelled', 'note': 'Out of stock'}, format='json')
        self.ice.refresh_from_db()
        self.assertEqual(self.ice.stock, 8)
        self.assertIn('Out of stock', StoreEmail.objects.get(kind='customer_cancelled').body)


class EmailDeliveryTests(Base):
    def test_outbox_sends_and_retries(self):
        self.checkout()
        self.assertEqual(tasks.deliver_pending()['sent'], 2)
        self.assertEqual(len(mail.outbox), 2)
        customer = next(m for m in mail.outbox if m.to == ['thandi@example.com'])
        self.assertIn('Ice bag 5 kg', customer.body)
        self.assertEqual(customer.reply_to, ['shop@leon.example'])
        self.assertTrue(customer.alternatives)
        self.assertEqual(tasks.deliver_pending()['sent'], 0)
        with override_settings(EMAIL_BACKEND='store.tests.FailingBackend'):
            self.checkout()
            tasks.deliver_pending()
        failed = StoreEmail.objects.filter(sent_at__isnull=True)
        self.assertEqual(failed.count(), 2)
        self.assertTrue(all(e.attempts == 1 and e.next_attempt_at > timezone.now() for e in failed))


from django.core.mail.backends.base import BaseEmailBackend


class FailingBackend(BaseEmailBackend):
    def send_messages(self, messages):
        raise ConnectionError('smtp down')
