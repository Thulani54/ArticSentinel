import json
import logging
import re
from decimal import Decimal, InvalidOperation

from django.conf import settings
from django.db import transaction
from django.db.models import Count, Q
from django.utils.module_loading import import_string
from rest_framework import status
from rest_framework.decorators import api_view, authentication_classes, permission_classes, throttle_classes
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.throttling import SimpleRateThrottle

from . import paystack, serializers as S, service
from .models import Order, Product, ProductImage, Store

logger = logging.getLogger(__name__)
MAX_IMAGE_BYTES = 5 * 1024 * 1024
MAX_IMAGES = 8


class _Throttle(SimpleRateThrottle):
    def get_cache_key(self, request, view):
        return self.cache_format % {'scope': self.scope, 'ident': self.get_ident(request)}


class CheckoutThrottle(_Throttle):
    scope, rate = 'store_checkout', '20/hour'


class TrackingThrottle(_Throttle):
    scope, rate = 'store_tracking', '120/hour'


def error(message, code=400, field=None):
    return Response({'error': message, **({'field': field} if field else {})}, status=code)


def can_manage(user, company_id):
    check = import_string(getattr(settings, 'STORE_ACCESS_CHECK', 'exvr.company_access.can_access'))
    return check(user, company_id)


def managed_store(request, company_id, create=False):
    """(store, error_response). The store may be None when create=True."""
    if not can_manage(request.user, company_id):
        return None, error('Access denied to this business.', 403)
    store = Store.objects.select_related('company').filter(company_id=company_id).first()
    if store is None and not create:
        return None, error('Set up your store first.', 404)
    return store, None


def _check_image(upload):
    if upload is None:
        return 'Choose an image.'
    if upload.size > MAX_IMAGE_BYTES:
        return 'Images must be 5 MB or smaller.'
    try:
        from PIL import Image
        img = Image.open(upload)
        img.verify()
        if img.format not in ('JPEG', 'PNG', 'WEBP'):
            return 'Use a JPEG, PNG or WebP image.'
    except Exception:
        return 'That file is not a valid image.'
    upload.seek(0)
    return None


def _decimal(value, field, allow_none=False, minimum=Decimal('0')):
    if value in (None, '') and allow_none:
        return None
    try:
        d = Decimal(str(value)).quantize(Decimal('0.01'))
    except (InvalidOperation, ValueError):
        raise service.CheckoutError('Enter an amount in rand, for example 49.99.', field)
    if d < minimum:
        raise service.CheckoutError('Enter a positive amount.', field)
    return d


# ---------------------------------------------------------------- public

@api_view(['GET'])
@permission_classes([AllowAny])
def stores(request):
    rows = Store.objects.filter(is_published=True).annotate(
        n=Count('products', filter=Q(products__is_active=True))).filter(n__gt=0).order_by('name')
    return Response({'stores': [{**S.store_public(request, s), 'product_count': s.n} for s in rows]})


@api_view(['GET'])
@permission_classes([AllowAny])
def store_detail(request, slug):
    s = Store.objects.filter(slug=slug, is_published=True).first()
    if s is None:
        return error('Store not found.', 404)
    products = s.products.filter(is_active=True).prefetch_related('images')
    return Response(S.store_public(request, s, products))


@api_view(['GET'])
@permission_classes([AllowAny])
def products(request):
    qs = Product.objects.filter(is_active=True, store__is_published=True).select_related('store').prefetch_related('images')
    q = str(request.GET.get('q') or '').strip()[:80]
    if q:
        qs = qs.filter(Q(name__icontains=q) | Q(description__icontains=q) | Q(category__icontains=q) | Q(store__name__icontains=q))
    if request.GET.get('store'):
        qs = qs.filter(store__slug=request.GET['store'])
    if request.GET.get('category'):
        qs = qs.filter(category__iexact=request.GET['category'])
    return Response({'products': [S.product(request, p, with_store=True) for p in qs.order_by('store__name', 'sort_order', 'name')[:200]]})


@api_view(['GET'])
@permission_classes([AllowAny])
def product_detail(request, pk):
    p = Product.objects.select_related('store').prefetch_related('images').filter(pk=pk, is_active=True, store__is_published=True).first()
    if p is None:
        return error('Product not found.', 404)
    return Response(S.product(request, p, with_store=True))


def _callback(order):
    return f'{order.tracking_link()}&paid=1'


@api_view(['POST'])
@permission_classes([AllowAny])
@throttle_classes([CheckoutThrottle])
def checkout(request):
    try:
        order = service.checkout(request.data, request.user)
    except service.CheckoutError as e:
        return error(str(e), field=e.field)
    result = {'order': S.order_public(order), 'access_token': order.access_token, 'tracking_url': order.tracking_link()}
    if order.payment_method == Order.PAYSTACK:
        try:
            result['payment_url'] = paystack.initialize(order, _callback(order))
        except paystack.PaystackError as e:
            result['payment_error'] = str(e)
    return Response(result, status=201)


def _guest_order(request, reference):
    token = request.GET.get('t') or (request.data.get('t') if request.method == 'POST' else None)
    order = Order.objects.select_related('store').prefetch_related('items', 'events').filter(reference=reference).first()
    if order is None:
        return None
    user = request.user
    if token and token == order.access_token:
        return order
    if user.is_authenticated and (order.user_id == user.pk or (user.email and order.customer_email.lower() == user.email.lower())):
        return order
    return None


@api_view(['GET'])
@permission_classes([AllowAny])
@throttle_classes([TrackingThrottle])
def order_detail(request, reference):
    order = _guest_order(request, reference)
    if order is None:
        return error('Order not found. Use the link from your order email.', 404)
    return Response(S.order_public(order))


@api_view(['POST'])
@permission_classes([AllowAny])
@throttle_classes([TrackingThrottle])
def order_pay(request, reference):
    order = _guest_order(request, reference)
    if order is None:
        return error('Order not found.', 404)
    if order.payment_method != Order.PAYSTACK or order.status != Order.AWAITING_PAYMENT:
        return error('This order does not need an online payment.', 409)
    with transaction.atomic():
        locked = Order.objects.select_for_update().get(pk=order.pk)
        # A new reference per attempt: Paystack rejects re-used references.
        attempt = int(locked.payment_reference.rsplit('-', 1)[-1]) + 1 if '-' in locked.payment_reference else 2
        locked.payment_reference = f'{locked.reference}-{attempt}'
        locked.save(update_fields=['payment_reference'])
    try:
        return Response({'payment_url': paystack.initialize(locked, _callback(locked))})
    except paystack.PaystackError as e:
        return error(str(e), 502)


@api_view(['POST'])
@permission_classes([AllowAny])
@throttle_classes([TrackingThrottle])
def order_verify(request, reference):
    order = _guest_order(request, reference)
    if order is None:
        return error('Order not found.', 404)
    try:
        with transaction.atomic():
            locked = Order.objects.select_for_update().get(pk=order.pk)
            # Find the attempt that succeeded (the latest reference first).
            if locked.payment_method == Order.PAYSTACK and locked.payment_status != Order.PAID:
                service.verify_online_payment(locked, str(request.data.get('reference') or '') or None)
    except paystack.PaystackError as e:
        return error(str(e), 502)
    locked.refresh_from_db()
    return Response(S.order_public(Order.objects.prefetch_related('items', 'events').get(pk=locked.pk)))


@api_view(['POST'])
@authentication_classes([])
@permission_classes([AllowAny])
def paystack_webhook(request):
    if not paystack.valid_signature(request.body, request.META.get('HTTP_X_PAYSTACK_SIGNATURE', '')):
        return Response(status=401)
    try:
        payload = json.loads(request.body)
    except ValueError:
        return Response(status=400)
    if payload.get('event') == 'charge.success':
        reference = str((payload.get('data') or {}).get('reference') or '')
        with transaction.atomic():
            # References are ORDER-attempt; an earlier attempt can still succeed.
            order = Order.objects.select_for_update().filter(reference=reference.rsplit('-', 1)[0]).first()
            if order is not None:
                try:
                    service.verify_online_payment(order, reference)  # confirm with Paystack, never trust the body alone
                except paystack.PaystackError:
                    logger.warning('Store webhook could not verify %s', order.reference)
                    return Response(status=503)  # Paystack retries
    return Response({'received': True})


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def my_orders(request):
    u = request.user
    qs = Order.objects.filter(Q(user=u) | (Q(customer_email__iexact=u.email) if u.email else Q(pk__in=[]))).select_related('store').prefetch_related('items')
    return Response({'orders': [{**S.order_row(o), 'access_token': o.access_token} for o in qs[:100]]})


# ---------------------------------------------------------------- company store management

@api_view(['GET'])
@permission_classes([IsAuthenticated])
def paystack_banks(request):
    try:
        return Response({'banks': paystack.banks()})
    except paystack.PaystackError as e:
        return error(str(e), 502)


@api_view(['GET', 'PATCH'])
@permission_classes([IsAuthenticated])
def manage_store(request, company_id):
    store, denied = managed_store(request, company_id, create=True)
    if denied:
        return denied
    if request.method == 'GET':
        if store is None:
            from django.apps import apps
            company = apps.get_model(getattr(settings, 'STORE_COMPANY_MODEL', 'company.Company')).objects.filter(pk=company_id).first()
            return Response({'store': None, 'defaults': {
                'name': getattr(company, 'name', ''), 'contact_email': getattr(company, 'email', ''),
                'contact_phone': getattr(company, 'phone', ''),
                'physical_address': ', '.join(x for x in [getattr(company, 'address', ''), getattr(company, 'city', '')] if x)}})
        return Response({'store': S.store_manage(request, store)})
    data = request.data
    try:
        with transaction.atomic():
            if store is None:
                name = str(data.get('name') or '').strip()
                if not name:
                    raise service.CheckoutError('Give your store a name.', 'name')
                store = Store(company_id=company_id, name=name[:120], slug=Store.unique_slug(name))
            for field in S.STORE_FIELDS:
                if field not in data:
                    continue
                value = data[field]
                if field in ('delivery_fee',):
                    value = _decimal(value, field)
                elif field == 'free_delivery_over':
                    value = _decimal(value, field, allow_none=True)
                elif field == 'delivery_areas':
                    if isinstance(value, str):
                        value = [a for a in re.split(r'[\n,;]+', value)]
                    value = [str(a).strip()[:60] for a in (value or []) if str(a).strip()][:200]
                elif field in ('is_published', 'offers_delivery', 'offers_collection', 'accepts_paystack', 'accepts_pay_later'):
                    value = value in (True, 'true', '1', 1, 'on')
                elif field == 'slug':
                    from django.utils.text import slugify
                    value = slugify(str(value))[:80]
                    if not value:
                        raise service.CheckoutError('The store address can use letters, numbers and dashes.', 'slug')
                    if Store.objects.filter(slug=value).exclude(pk=store.pk).exists():
                        raise service.CheckoutError('That store address is taken. Try another.', 'slug')
                else:
                    limit = Store._meta.get_field(field).max_length
                    value = str(value or '').strip()[:limit] if limit else str(value or '').strip()[:5000]
                setattr(store, field, value)
            if store.is_published:
                missing = [label for ok, label in [(store.contact_email, 'a contact email'), (store.physical_address, 'a physical address'),
                                                   (store.returns_policy, 'a returns policy'), (store.offers_delivery or store.offers_collection, 'delivery or collection'),
                                                   (store.accepts_pay_later or store.can_take_paystack, 'a payment method')] if not ok]
                if missing:
                    raise service.CheckoutError('Before publishing, add ' + ', '.join(missing) + '.', 'is_published')
            store.full_clean(exclude=['company', 'logo'])
            store.save()
    except service.CheckoutError as e:
        return error(str(e), field=e.field)
    except Exception as e:  # model validation
        from django.core.exceptions import ValidationError
        if isinstance(e, ValidationError):
            field, messages = next(iter(e.message_dict.items()))
            return error(f'{field.replace("_", " ").capitalize()}: {messages[0]}', field=field)
        raise
    return Response({'store': S.store_manage(request, store)})


@api_view(['POST', 'DELETE'])
@permission_classes([IsAuthenticated])
def manage_logo(request, company_id):
    store, denied = managed_store(request, company_id)
    if denied:
        return denied
    if request.method == 'DELETE':
        store.logo.delete(save=True)
        return Response({'store': S.store_manage(request, store)})
    upload = request.FILES.get('image')
    problem = _check_image(upload)
    if problem:
        return error(problem, field='image')
    store.logo.save(upload.name, upload, save=True)
    return Response({'store': S.store_manage(request, store)})


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def manage_paystack(request, company_id):
    store, denied = managed_store(request, company_id)
    if denied:
        return denied
    bank = str(request.data.get('bank_code') or '').strip()
    account = re.sub(r'\D', '', str(request.data.get('account_number') or ''))
    if not bank:
        return error('Choose your bank.', field='bank_code')
    if not 6 <= len(account) <= 20:
        return error('Enter your bank account number.', field='account_number')
    try:
        result = paystack.save_subaccount(store, bank, account)
    except paystack.PaystackError as e:
        return error(str(e), 502)
    store.paystack_subaccount_code, store.paystack_bank_name, store.paystack_account_last4 = result['code'], result['bank_name'], result['last4']
    store.accepts_paystack = True
    store.save(update_fields=['paystack_subaccount_code', 'paystack_bank_name', 'paystack_account_last4', 'accepts_paystack', 'updated_at'])
    return Response({'store': S.store_manage(request, store)})


PRODUCT_FIELDS = ['name', 'description', 'category', 'sku', 'price', 'compare_at_price', 'stock', 'is_active', 'sort_order']


def _apply_product(p, data):
    for field in PRODUCT_FIELDS:
        if field not in data:
            continue
        value = data[field]
        if field == 'price':
            value = _decimal(value, field, minimum=Decimal('0.01'))
        elif field == 'compare_at_price':
            value = _decimal(value, field, allow_none=True)
        elif field in ('stock', 'sort_order'):
            if value in (None, '') and field == 'stock':
                value = None
            else:
                try:
                    value = int(value)
                except (TypeError, ValueError):
                    raise service.CheckoutError('Enter a whole number.', field)
                if field == 'stock' and value < 0:
                    raise service.CheckoutError('Stock cannot be negative.', field)
        elif field == 'is_active':
            value = value in (True, 'true', '1', 1, 'on')
        else:
            limit = Product._meta.get_field(field).max_length
            value = str(value or '').strip()[:limit] if limit else str(value or '').strip()[:5000]
        setattr(p, field, value)
    if not p.name:
        raise service.CheckoutError('Give the product a name.', 'name')
    if p.price is None:
        raise service.CheckoutError('Enter a price.', 'price')


@api_view(['GET', 'POST'])
@permission_classes([IsAuthenticated])
def manage_products(request, company_id):
    store, denied = managed_store(request, company_id)
    if denied:
        return denied
    if request.method == 'GET':
        return Response({'products': [S.product(request, p) for p in store.products.prefetch_related('images')]})
    p = Product(store=store)
    try:
        _apply_product(p, request.data)
    except service.CheckoutError as e:
        return error(str(e), field=e.field)
    p.save()
    return Response({'product': S.product(request, p)}, status=201)


@api_view(['GET', 'PATCH', 'DELETE'])
@permission_classes([IsAuthenticated])
def manage_product(request, company_id, pk):
    store, denied = managed_store(request, company_id)
    if denied:
        return denied
    p = store.products.prefetch_related('images').filter(pk=pk).first()
    if p is None:
        return error('Product not found.', 404)
    if request.method == 'GET':
        return Response({'product': S.product(request, p)})
    if request.method == 'DELETE':
        # Past orders keep their own copy of the name and price.
        for image in p.images.all():
            image.image.delete(save=False)
        p.delete()
        return Response(status=204)
    try:
        _apply_product(p, request.data)
    except service.CheckoutError as e:
        return error(str(e), field=e.field)
    p.save()
    return Response({'product': S.product(request, p)})


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def manage_product_images(request, company_id, pk):
    store, denied = managed_store(request, company_id)
    if denied:
        return denied
    p = store.products.filter(pk=pk).first()
    if p is None:
        return error('Product not found.', 404)
    if p.images.count() >= MAX_IMAGES:
        return error(f'A product can have up to {MAX_IMAGES} photos.')
    upload = request.FILES.get('image')
    problem = _check_image(upload)
    if problem:
        return error(problem, field='image')
    ProductImage.objects.create(product=p, image=upload, sort_order=p.images.count())
    return Response({'product': S.product(request, Product.objects.prefetch_related('images').get(pk=p.pk))}, status=201)


@api_view(['DELETE'])
@permission_classes([IsAuthenticated])
def manage_product_image(request, company_id, pk, image_id):
    store, denied = managed_store(request, company_id)
    if denied:
        return denied
    image = ProductImage.objects.filter(pk=image_id, product__pk=pk, product__store=store).first()
    if image is None:
        return error('Photo not found.', 404)
    image.image.delete(save=False)
    image.delete()
    return Response({'product': S.product(request, Product.objects.prefetch_related('images').get(pk=pk))})


OPEN = [Order.NEW, Order.CONFIRMED, Order.PACKED, Order.DISPATCHED, Order.READY]


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def manage_orders(request, company_id):
    store, denied = managed_store(request, company_id)
    if denied:
        return denied
    qs = store.orders.select_related('store').prefetch_related('items')
    status_filter = request.GET.get('status') or 'open'
    if status_filter == 'open':
        qs = qs.filter(status__in=OPEN)
    elif status_filter != 'all':
        qs = qs.filter(status=status_filter)
    q = str(request.GET.get('q') or '').strip()[:80]
    if q:
        qs = qs.filter(Q(reference__icontains=q) | Q(customer_name__icontains=q) | Q(customer_email__icontains=q))
    try:
        offset, limit = max(0, int(request.GET.get('offset', 0))), min(100, max(1, int(request.GET.get('limit', 50))))
    except ValueError:
        offset, limit = 0, 50
    counts = dict(store.orders.values_list('status').annotate(n=Count('id')))
    return Response({'orders': [S.order_row(o) for o in qs[offset:offset + limit]], 'total': qs.count(),
                     'counts': {**counts, 'open': sum(counts.get(s, 0) for s in OPEN)}})


def _managed_order(request, company_id, reference, lock=False):
    store, denied = managed_store(request, company_id)
    if denied:
        return None, denied
    qs = Order.objects.select_for_update() if lock else Order.objects.prefetch_related('items', 'events')
    order = qs.filter(store=store, reference=reference).first()
    return (order, None) if order else (None, error('Order not found.', 404))


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def manage_order(request, company_id, reference):
    order, denied = _managed_order(request, company_id, reference)
    return denied or Response({'order': S.order_manage(order)})


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def manage_order_status(request, company_id, reference):
    with transaction.atomic():
        order, denied = _managed_order(request, company_id, reference, lock=True)
        if denied:
            return denied
        d = request.data
        try:
            service.set_status(order, str(d.get('status') or ''), str(d.get('note') or '')[:1000],
                               str(d.get('courier') or ''), str(d.get('tracking_number') or ''), str(d.get('tracking_url') or ''))
        except service.CheckoutError as e:
            return error(str(e), 409, e.field)
    return Response({'order': S.order_manage(Order.objects.prefetch_related('items', 'events').get(pk=order.pk))})


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def manage_order_paid(request, company_id, reference):
    with transaction.atomic():
        order, denied = _managed_order(request, company_id, reference, lock=True)
        if denied:
            return denied
        if order.status == Order.CANCELLED:
            return error('This order is cancelled.', 409)
        service.mark_paid(order, by_store=True, note=str(request.data.get('note') or '')[:500])
    return Response({'order': S.order_manage(Order.objects.prefetch_related('items', 'events').get(pk=order.pk))})


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def manage_summary(request, company_id):
    if not can_manage(request.user, company_id):
        return error('Access denied to this business.', 403)
    store = Store.objects.filter(company_id=company_id).first()
    if store is None:
        return Response({'has_store': False})
    return Response({'has_store': True, 'published': store.is_published, 'slug': store.slug,
                     'new_orders': store.orders.filter(status=Order.NEW).count(),
                     'open_orders': store.orders.filter(status__in=OPEN).count(),
                     'products': store.products.count()})
