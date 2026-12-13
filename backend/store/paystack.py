"""Paystack client for company stores.

Artic Sentinel has one Paystack account (PAYSTACK_SECRET_KEY, from the server
environment). Each company links its own bank account as a Paystack
subaccount with a 0% platform share, so payments settle to the company.
Account numbers are passed to Paystack and never stored here.
"""
import hashlib
import hmac
from decimal import Decimal

import requests
from django.conf import settings
from django.core.cache import cache

API = 'https://api.paystack.co'


class PaystackError(Exception):
    """A Paystack call failed; the message is safe to show to the user."""


def secret_key():
    return getattr(settings, 'PAYSTACK_SECRET_KEY', '') or ''


def enabled():
    return bool(secret_key())


def _call(method, path, payload=None, params=None):
    if not enabled():
        raise PaystackError('Online payment is not available yet.')
    try:
        response = requests.request(method, f'{API}{path}', json=payload, params=params, timeout=20,
                                    headers={'Authorization': f'Bearer {secret_key()}'})
        body = response.json()
    except (requests.RequestException, ValueError):
        raise PaystackError('Paystack could not be reached. Please try again.')
    if response.status_code >= 400 or not body.get('status'):
        raise PaystackError(str(body.get('message') or 'Paystack declined the request.')[:200])
    return body.get('data')


def to_subunit(amount):
    """Rand to cents, as Paystack expects."""
    return int((Decimal(amount) * 100).quantize(Decimal('1')))


def initialize(order, callback_url):
    data = _call('POST', '/transaction/initialize', {
        'email': order.customer_email,
        'amount': to_subunit(order.total),
        'currency': order.currency,
        'reference': order.payment_reference,
        'callback_url': callback_url,
        'subaccount': order.store.paystack_subaccount_code,
        'bearer': 'subaccount',  # the company bears Paystack's fee, as a direct sale would
        'metadata': {'order_reference': order.reference, 'store': order.store.slug},
    })
    return data['authorization_url']


def verify(reference):
    """The transaction data for a reference (status, amount, currency)."""
    return _call('GET', f'/transaction/verify/{reference}')


def banks():
    cached = cache.get('store:paystack:banks')
    if cached is not None:
        return cached
    data = _call('GET', '/bank', params={'country': 'south africa', 'perPage': 100})
    result = [{'name': b['name'], 'code': b['code']} for b in data or [] if b.get('active', True)]
    cache.set('store:paystack:banks', result, 6 * 3600)
    return result


def save_subaccount(store, bank_code, account_number):
    payload = {'business_name': (store.legal_name or store.name)[:100], 'settlement_bank': bank_code,
               'account_number': account_number, 'percentage_charge': 0}
    if store.paystack_subaccount_code:
        data = _call('PUT', f'/subaccount/{store.paystack_subaccount_code}', payload)
    else:
        data = _call('POST', '/subaccount', payload)
    return {'code': data.get('subaccount_code') or store.paystack_subaccount_code,
            'bank_name': data.get('settlement_bank') or '', 'last4': account_number[-4:]}


def valid_signature(raw_body, signature):
    if not enabled() or not signature:
        return False
    expected = hmac.new(secret_key().encode(), raw_body, hashlib.sha512).hexdigest()
    return hmac.compare_digest(expected, signature)
