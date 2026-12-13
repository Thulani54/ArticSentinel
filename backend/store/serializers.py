"""Plain dict shapes for the store API (see README for the contract)."""
from django.conf import settings

from .models import Order
from .service import TITLES, next_statuses
from . import paystack


def media_url(request, file):
    if not file:
        return None
    base = getattr(settings, 'STORE_MEDIA_BASE', '')
    return f'{base.rstrip("/")}{file.url}' if base else request.build_absolute_uri(file.url)


def money(v):
    return None if v is None else f'{v:.2f}'


def product(request, p, with_store=False):
    data = {
        'id': p.pk, 'name': p.name, 'description': p.description, 'category': p.category, 'sku': p.sku,
        'price': money(p.price), 'compare_at_price': money(p.compare_at_price),
        'stock': p.stock, 'in_stock': p.in_stock, 'is_active': p.is_active, 'sort_order': p.sort_order,
        'images': [{'id': i.pk, 'url': media_url(request, i.image)} for i in p.images.all()],
    }
    if with_store:
        data['store'] = {'slug': p.store.slug, 'name': p.store.name}
    return data


def store_public(request, s, products=None):
    data = {
        'slug': s.slug, 'name': s.name, 'tagline': s.tagline, 'description': s.description,
        'logo_url': media_url(request, s.logo),
        'supplier': {'legal_name': s.legal_name or s.name, 'registration_number': s.registration_number, 'vat_number': s.vat_number,
                     'email': s.contact_email, 'phone': s.contact_phone, 'address': s.physical_address},
        'returns_policy': s.returns_policy,
        'delivery': {'offered': s.offers_delivery, 'fee': money(s.delivery_fee), 'free_over': money(s.free_delivery_over),
                     'areas': s.delivery_areas or [], 'time': s.delivery_time},
        'collection': {'offered': s.offers_collection, 'address': s.collection_address, 'hours': s.collection_hours},
        'payment_methods': [m for m, ok in [(Order.PAYSTACK, s.can_take_paystack and paystack.enabled()), (Order.PAY_LATER, s.accepts_pay_later)] if ok],
        'pay_later_instructions': s.pay_later_instructions,
    }
    if products is not None:
        data['products'] = [product(request, p) for p in products]
    return data


STORE_FIELDS = ['name', 'slug', 'tagline', 'description', 'is_published', 'legal_name', 'registration_number', 'vat_number',
                'contact_email', 'contact_phone', 'physical_address', 'returns_policy', 'order_email', 'offers_delivery',
                'delivery_fee', 'free_delivery_over', 'delivery_areas', 'delivery_time', 'offers_collection',
                'collection_address', 'collection_hours', 'accepts_paystack', 'accepts_pay_later', 'pay_later_instructions']


def store_manage(request, s):
    data = store_public(request, s)
    data.update({k: getattr(s, k) for k in STORE_FIELDS})
    data.update({'delivery_fee': money(s.delivery_fee), 'free_delivery_over': money(s.free_delivery_over),
                 'paystack': {'available': paystack.enabled(), 'linked': bool(s.paystack_subaccount_code),
                              'bank_name': s.paystack_bank_name, 'account_last4': s.paystack_account_last4},
                 'public_url': f'{getattr(settings, "STORE_PUBLIC_URL", "https://uat.articsentinel.com").rstrip("/")}/store/{s.slug}'})
    return data


def _items(o):
    return [{'name': i.name, 'sku': i.sku, 'unit_price': money(i.unit_price), 'quantity': i.quantity,
             'line_total': money(i.line_total), 'product_id': i.product_id} for i in o.items.all()]


def _address(o):
    return {'line1': o.address_line1, 'line2': o.address_line2, 'suburb': o.suburb, 'city': o.city,
            'province': o.province, 'postal_code': o.postal_code}


def order_public(o):
    s = o.store
    return {
        'reference': o.reference, 'status': o.status, 'status_label': TITLES.get(o.status, o.status),
        'created_at': o.created_at.isoformat(), 'fulfilment': o.fulfilment,
        'payment_method': o.payment_method, 'payment_status': o.payment_status,
        'can_pay_online': o.payment_method == Order.PAYSTACK and o.status == Order.AWAITING_PAYMENT,
        'items': _items(o), 'subtotal': money(o.subtotal), 'delivery_fee': money(o.delivery_fee), 'total': money(o.total),
        'currency': o.currency, 'address': _address(o) if o.fulfilment == Order.DELIVERY else None,
        'collection': {'address': s.collection_address or s.physical_address, 'hours': s.collection_hours} if o.fulfilment == Order.COLLECTION else None,
        'courier': o.courier, 'tracking_number': o.tracking_number, 'tracking_url': o.tracking_url,
        'pay_later_instructions': s.pay_later_instructions if o.payment_method == Order.PAY_LATER else '',
        'store': {'slug': s.slug, 'name': s.name, 'email': s.contact_email, 'phone': s.contact_phone,
                  'returns_policy': s.returns_policy},
        'events': [{'title': e.title, 'status': e.status, 'note': e.note if e.by_store else '', 'at': e.created_at.isoformat()} for e in o.events.all()],
    }


def order_manage(o):
    data = order_public(o)
    data.update({
        'customer': {'name': o.customer_name, 'email': o.customer_email, 'phone': o.customer_phone},
        'customer_note': o.customer_note, 'paid_at': o.paid_at.isoformat() if o.paid_at else None,
        'next_statuses': [{'status': s, 'label': TITLES[s]} for s in next_statuses(o)],
        'can_mark_paid': o.payment_status != Order.PAID and o.status != Order.CANCELLED,
        'address': _address(o) if o.fulfilment == Order.DELIVERY else None,
        'events': [{'title': e.title, 'status': e.status, 'note': e.note, 'by_store': e.by_store, 'at': e.created_at.isoformat()} for e in o.events.all()],
    })
    return data


def order_row(o):
    return {'reference': o.reference, 'status': o.status, 'status_label': TITLES.get(o.status, o.status),
            'payment_status': o.payment_status, 'payment_method': o.payment_method, 'fulfilment': o.fulfilment,
            'customer_name': o.customer_name, 'total': money(o.total), 'item_count': sum(i.quantity for i in o.items.all()),
            'created_at': o.created_at.isoformat(), 'store': {'slug': o.store.slug, 'name': o.store.name}}
