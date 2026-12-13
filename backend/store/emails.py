"""Order emails, queued in StoreEmail inside the same transaction as the change."""
from django.conf import settings
from django.utils.html import escape

from .models import Order, StoreEmail


def money(v):
    return f'R{v:,.2f}'.replace(',', ' ')


def _lines(order):
    rows = [f'  {i.quantity} x {i.name} @ {money(i.unit_price)} = {money(i.line_total)}' for i in order.items.all()]
    rows += [f'  Subtotal: {money(order.subtotal)}']
    if order.fulfilment == Order.DELIVERY:
        rows += [f'  Delivery: {money(order.delivery_fee) if order.delivery_fee else "Free"}']
    rows += [f'  Total: {money(order.total)}']
    return rows


def _where(order):
    if order.fulfilment == Order.COLLECTION:
        s = order.store
        return ['Collection from:', f'  {s.collection_address or s.physical_address}'] + ([f'  Hours: {s.collection_hours}'] if s.collection_hours else [])
    parts = [order.address_line1, order.address_line2, order.suburb, order.city, order.province, order.postal_code]
    return ['Delivery to:', '  ' + ', '.join(p for p in parts if p)]


def _signoff(order):
    s = order.store
    contact = ', '.join(x for x in [s.contact_email, s.contact_phone] if x)
    return ['', f'{s.legal_name or s.name}' + (f' ({contact})' if contact else ''),
            'Sold through Artic Sentinel. Questions about this order go to the store: reply to this email.']


def _html(text):
    return ('<div style="font-family:Helvetica,Arial,sans-serif;font-size:14px;line-height:1.55;color:#173648">'
            + escape(text).replace('\n', '<br>') + '</div>')


def _queue(order, kind, recipient, subject, lines, reply_to=''):
    if not recipient:
        return
    body = '\n'.join(lines)
    StoreEmail.objects.create(order=order, kind=kind, recipient=recipient, subject=subject[:200],
                              body=body, html=_html(body), reply_to=reply_to or '')


def order_placed(order):
    """Shopper confirmation, and the company alert for orders that need no online payment."""
    s = order.store
    pay = []
    if order.payment_method == Order.PAYSTACK and order.payment_status != Order.PAID:
        pay = ['Payment: your order is reserved while you complete payment with Paystack.',
               f'If you closed the payment page, pay here: {order.tracking_link()}']
    elif order.payment_method == Order.PAY_LATER:
        pay = ['Payment: pay on delivery or collection, or by EFT as below.'] + ([s.pay_later_instructions] if s.pay_later_instructions else [])
    _queue(order, 'customer_placed', order.customer_email, f'Order {order.reference} received - {s.name}', [
        f'Hi {order.customer_name},', '', f'Thank you for your order from {s.name}.', f'Order number: {order.reference}', '',
        *_lines(order), '', *_where(order), '', *pay, '', f'Track your order: {order.tracking_link()}', *_signoff(order)],
        reply_to=s.contact_email)
    if order.payment_method == Order.PAY_LATER:
        company_new_order(order)


def company_new_order(order):
    s = order.store
    paid = 'Paid online (Paystack).' if order.payment_status == Order.PAID else 'Payment: on delivery/collection or EFT. Mark it paid when you receive it.'
    _queue(order, 'store_new_order', s.notify_email(), f'New order {order.reference} - {money(order.total)}', [
        f'You have a new order on your Artic Sentinel store ({s.name}).', '', f'Order number: {order.reference}', paid, '',
        *_lines(order), '', 'Customer:', f'  {order.customer_name}', f'  {order.customer_email}', f'  {order.customer_phone}', '',
        *_where(order), *(['', 'Customer note:', order.customer_note] if order.customer_note else []), '',
        'Open Store > Orders in the Artic Sentinel app or website to confirm and update it.',
        f'{getattr(settings, "STORE_PUBLIC_URL", "https://uat.articsentinel.com").rstrip("/")}/store-admin/orders/{order.reference}'],
        reply_to=order.customer_email)


def payment_received(order):
    s = order.store
    _queue(order, 'customer_paid', order.customer_email, f'Payment received for order {order.reference}', [
        f'Hi {order.customer_name},', '', f'{s.name} has received your payment of {money(order.total)} for order {order.reference}.',
        '', f'Track your order: {order.tracking_link()}', *_signoff(order)], reply_to=s.contact_email)


STATUS_MESSAGES = {
    Order.CONFIRMED: ('confirmed', 'The store has confirmed your order and is preparing it.'),
    Order.PACKED: ('packed', 'Your order has been packed.'),
    Order.DISPATCHED: ('on its way', 'Your order has been dispatched.'),
    Order.READY: ('ready for collection', 'Your order is ready for collection.'),
    Order.DELIVERED: ('delivered', 'Your order has been delivered. Thank you for shopping with us.'),
    Order.COLLECTED: ('collected', 'Your order has been collected. Thank you for shopping with us.'),
    Order.CANCELLED: ('cancelled', 'Your order has been cancelled.'),
}


def status_changed(order, note=''):
    message = STATUS_MESSAGES.get(order.status)
    if not message:
        return
    s = order.store
    extra = []
    if order.status == Order.DISPATCHED and (order.courier or order.tracking_number):
        extra = ['', f'Courier: {order.courier or "Not specified"}', f'Tracking number: {order.tracking_number or "Not provided"}'] + ([f'Track the parcel: {order.tracking_url}'] if order.tracking_url else [])
    if order.status == Order.READY:
        extra = [''] + _where(order)
    if order.status == Order.CANCELLED and order.payment_status == Order.PAID:
        extra = ['', 'You paid online: the store will arrange your refund. Reply to this email if you have questions.']
    _queue(order, f'customer_{order.status}', order.customer_email, f'Order {order.reference} is {message[0]} - {s.name}', [
        f'Hi {order.customer_name},', '', message[1], *extra, *(['', f'Message from {s.name}:', note] if note else []),
        '', f'Track your order: {order.tracking_link()}', *_signoff(order)], reply_to=s.contact_email)
