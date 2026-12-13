"""Checkout, payment and fulfilment rules. Callers hold a transaction."""
from decimal import Decimal

from django.db import transaction
from django.utils import timezone

from . import emails, paystack
from .models import Order, OrderEvent, OrderItem, Product, Store


class CheckoutError(Exception):
    def __init__(self, message, field=None):
        super().__init__(message)
        self.field = field


MAX_LINES, MAX_QTY = 50, 99

# Next statuses a company may set. Cancelling is allowed until delivery or collection.
FLOW = {
    Order.NEW: [Order.CONFIRMED, Order.PACKED, Order.DISPATCHED, Order.READY],
    Order.CONFIRMED: [Order.PACKED, Order.DISPATCHED, Order.READY],
    Order.PACKED: [Order.DISPATCHED, Order.READY],
    Order.DISPATCHED: [Order.DELIVERED],
    Order.READY: [Order.COLLECTED],
}
TITLES = dict(Order.STATUSES)


def next_statuses(order):
    if order.status == Order.AWAITING_PAYMENT:
        return [Order.CANCELLED]
    options = [s for s in FLOW.get(order.status, [])
               if not (order.fulfilment == Order.DELIVERY and s in (Order.READY, Order.COLLECTED))
               and not (order.fulfilment == Order.COLLECTION and s in (Order.DISPATCHED, Order.DELIVERED))]
    return options + ([Order.CANCELLED] if not order.is_final else [])


def event(order, title, status='', note='', by_store=False):
    OrderEvent.objects.create(order=order, title=title, status=status, note=note, by_store=by_store)


def _text(data, key, limit, required=False, label=None):
    value = str(data.get(key) or '').strip()[:limit]
    if required and not value:
        raise CheckoutError(f'{label or key.replace("_", " ").capitalize()} is required.', key)
    return value


@transaction.atomic
def checkout(data, user=None):
    store = Store.objects.select_related('company').filter(slug=str(data.get('store') or ''), is_published=True).first()
    if store is None:
        raise CheckoutError('This store is not available.', 'store')
    lines = data.get('items') or []
    if not isinstance(lines, list) or not lines:
        raise CheckoutError('Your cart is empty.', 'items')
    if len(lines) > MAX_LINES:
        raise CheckoutError('Too many different products in one order.', 'items')
    wanted = {}
    for line in lines:
        try:
            pid, qty = int(line.get('product_id')), int(line.get('quantity'))
        except (TypeError, ValueError, AttributeError):
            raise CheckoutError('An item in your cart is not valid.', 'items')
        if qty < 1 or qty > MAX_QTY:
            raise CheckoutError(f'Quantities must be between 1 and {MAX_QTY}.', 'items')
        wanted[pid] = wanted.get(pid, 0) + qty
    products = {p.pk: p for p in Product.objects.select_for_update().filter(store=store, pk__in=wanted, is_active=True)}
    for pid, qty in wanted.items():
        p = products.get(pid)
        if p is None:
            raise CheckoutError('A product in your cart is no longer available. Refresh the store and try again.', 'items')
        if p.stock is not None and p.stock < qty:
            raise CheckoutError(f'Only {p.stock} of {p.name} left in stock.' if p.stock else f'{p.name} is out of stock.', 'items')

    fulfilment = data.get('fulfilment')
    if fulfilment == Order.DELIVERY and not store.offers_delivery or fulfilment == Order.COLLECTION and not store.offers_collection or fulfilment not in (Order.DELIVERY, Order.COLLECTION):
        raise CheckoutError('Choose delivery or collection.', 'fulfilment')
    customer = {k: _text(data, k, n, True, label) for k, n, label in [('customer_name', 120, 'Your name'), ('customer_email', 254, 'Email'), ('customer_phone', 30, 'Phone number')]}
    if '@' not in customer['customer_email'] or '.' not in customer['customer_email'].split('@')[-1]:
        raise CheckoutError('Enter a valid email address.', 'customer_email')
    address = {k: _text(data, k, n) for k, n in [('address_line1', 160), ('address_line2', 160), ('suburb', 80), ('city', 80), ('province', 60), ('postal_code', 10)]}
    if fulfilment == Order.DELIVERY:
        for key, label in [('address_line1', 'Street address'), ('city', 'City'), ('postal_code', 'Postal code')]:
            if not address[key]:
                raise CheckoutError(f'{label} is required for delivery.', key)
        if not store.delivers_to(address['suburb'], address['city'], address['postal_code']):
            raise CheckoutError(f'{store.name} does not deliver to that area yet.' + (' You can collect instead.' if store.offers_collection else ''), 'city')
    else:
        address = {k: '' for k in address}
    method = data.get('payment_method')
    if method == Order.PAYSTACK and not (store.can_take_paystack and paystack.enabled()) or method == Order.PAY_LATER and not store.accepts_pay_later or method not in (Order.PAYSTACK, Order.PAY_LATER):
        raise CheckoutError('Choose a payment method this store accepts.', 'payment_method')
    if not data.get('accept_terms'):
        raise CheckoutError("Please accept the store's delivery and returns terms.", 'accept_terms')

    subtotal = sum((products[pid].price * qty for pid, qty in wanted.items()), Decimal('0.00'))
    fee = store.delivery_fee_for(subtotal) if fulfilment == Order.DELIVERY else Decimal('0.00')
    order = Order.objects.create(
        store=store, user=user if user is not None and user.is_authenticated else None, fulfilment=fulfilment,
        customer_note=_text(data, 'customer_note', 1000), subtotal=subtotal, delivery_fee=fee, total=subtotal + fee,
        payment_method=method, status=Order.AWAITING_PAYMENT if method == Order.PAYSTACK else Order.NEW,
        **customer, **address)
    order.payment_reference = f'{order.reference}-1'
    order.save(update_fields=['payment_reference'])
    for pid, qty in wanted.items():
        p = products[pid]
        OrderItem.objects.create(order=order, product=p, name=p.name, sku=p.sku, unit_price=p.price, quantity=qty, line_total=p.price * qty)
        if p.stock is not None:
            p.stock -= qty
            p.save(update_fields=['stock', 'updated_at'])
    event(order, 'Order placed', order.status)
    emails.order_placed(order)
    return order


def mark_paid(order, by_store=False, note=''):
    """Idempotent. Online payments arrive here after Paystack verification."""
    if order.payment_status == Order.PAID:
        return False
    if order.status == Order.CANCELLED:
        # Paid after the hold expired: keep it cancelled but record it so the store can refund.
        order.payment_status, order.paid_at = Order.PAID, timezone.now()
        order.save(update_fields=['payment_status', 'paid_at', 'updated_at'])
        event(order, 'Payment received after the order was cancelled: refund needed', note=note)
        return True
    order.payment_status, order.paid_at = Order.PAID, timezone.now()
    first_alert = order.status == Order.AWAITING_PAYMENT
    if first_alert:
        order.status = Order.NEW
    order.save(update_fields=['payment_status', 'paid_at', 'status', 'updated_at'])
    event(order, 'Payment received' + (' (marked by the store)' if by_store else ' (Paystack)'), order.status, note, by_store)
    emails.payment_received(order)
    if first_alert:
        emails.company_new_order(order)
    return True


def verify_online_payment(order, reference=None):
    """Ask Paystack about a payment attempt (the latest by default) and record it.
    Returns True when the order is paid."""
    if order.payment_method != Order.PAYSTACK or order.payment_status == Order.PAID:
        return order.payment_status == Order.PAID
    reference = reference or order.payment_reference
    if not reference.startswith(f'{order.reference}-'):
        return False
    data = paystack.verify(reference)
    if (data or {}).get('status') == 'success' and int(data.get('amount') or 0) == paystack.to_subunit(order.total) \
            and str(data.get('currency') or '').upper() == order.currency:
        mark_paid(order)
        return True
    return False


def _release_stock(order):
    if order.stock_released:
        return
    for item in order.items.select_related(None).all():
        if item.product_id:
            p = Product.objects.select_for_update().filter(pk=item.product_id).first()
            if p is not None and p.stock is not None:
                p.stock += item.quantity
                p.save(update_fields=['stock', 'updated_at'])
    order.stock_released = True


def cancel(order, note='', by_store=True, notify=True):
    if order.status == Order.AWAITING_PAYMENT and not by_store and paystack.enabled():
        try:
            if verify_online_payment(order):
                return  # it was paid after all
        except paystack.PaystackError:
            return  # try again later rather than cancel a possibly paid order
    if order.is_final:
        return
    order.status = Order.CANCELLED
    _release_stock(order)
    order.save(update_fields=['status', 'stock_released', 'updated_at'])
    event(order, 'Order cancelled', Order.CANCELLED, note, by_store)
    if notify:
        emails.status_changed(order, note if by_store else '')


def set_status(order, status, note='', courier='', tracking_number='', tracking_url=''):
    if status not in next_statuses(order):
        raise CheckoutError(f'An order that is {TITLES.get(order.status, order.status).lower()} cannot be marked {TITLES.get(status, status).lower()}.', 'status')
    if status == Order.CANCELLED:
        return cancel(order, note, by_store=True)
    if status == Order.DISPATCHED:
        order.courier, order.tracking_number, order.tracking_url = courier[:80], tracking_number[:80], tracking_url[:200]
    order.status = status
    order.save(update_fields=['status', 'courier', 'tracking_number', 'tracking_url', 'updated_at'])
    event(order, TITLES[status], status, note, by_store=True)
    emails.status_changed(order, note)
