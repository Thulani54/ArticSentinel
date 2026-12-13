"""Company stores, products and orders.

Each company may run one store. Shoppers buy from one store per order (guest
checkout or signed in). Payment goes straight to the company: through a
Paystack subaccount linked to the company's bank account, or paid on delivery
/ by EFT and marked paid by the company. Artic Sentinel never holds the money.
"""
import secrets
import string
from decimal import Decimal

from django.conf import settings
from django.core.validators import MinValueValidator
from django.db import models
from django.utils import timezone
from django.utils.text import slugify

COMPANY_MODEL = getattr(settings, 'STORE_COMPANY_MODEL', 'company.Company')


def _random_name(prefix, filename):
    ext = (filename.rsplit('.', 1)[-1] or 'jpg').lower()[:5]
    return f'store/{prefix}/{secrets.token_hex(12)}.{ext}'


def logo_path(instance, filename):
    return _random_name('logos', filename)


def product_image_path(instance, filename):
    return _random_name('products', filename)


class Store(models.Model):
    company = models.OneToOneField(COMPANY_MODEL, on_delete=models.CASCADE, related_name='store')
    name = models.CharField(max_length=120)
    slug = models.SlugField(max_length=80, unique=True)
    tagline = models.CharField(max_length=160, blank=True)
    description = models.TextField(blank=True)
    logo = models.FileField(upload_to=logo_path, blank=True)
    is_published = models.BooleanField(default=False)

    # Supplier details shown to shoppers (ECT Act section 43).
    legal_name = models.CharField(max_length=200, blank=True)
    registration_number = models.CharField(max_length=60, blank=True)
    vat_number = models.CharField(max_length=40, blank=True)
    contact_email = models.EmailField(blank=True)
    contact_phone = models.CharField(max_length=30, blank=True)
    physical_address = models.TextField(blank=True)
    returns_policy = models.TextField(blank=True)
    order_email = models.EmailField(blank=True, help_text='Where new-order emails go; defaults to the contact email.')

    # Delivery, set by the company.
    offers_delivery = models.BooleanField(default=True)
    delivery_fee = models.DecimalField(max_digits=10, decimal_places=2, default=Decimal('0.00'), validators=[MinValueValidator(0)])
    free_delivery_over = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True, validators=[MinValueValidator(0)])
    delivery_areas = models.JSONField(default=list, blank=True, help_text='Cities, suburbs or postal codes; empty means anywhere in South Africa.')
    delivery_time = models.CharField(max_length=120, blank=True, help_text='For example: 2 to 4 working days.')
    offers_collection = models.BooleanField(default=False)
    collection_address = models.TextField(blank=True)
    collection_hours = models.CharField(max_length=160, blank=True)

    # Payment, paid straight to the company.
    accepts_paystack = models.BooleanField(default=False)
    paystack_subaccount_code = models.CharField(max_length=60, blank=True)
    paystack_bank_name = models.CharField(max_length=120, blank=True)
    paystack_account_last4 = models.CharField(max_length=4, blank=True)
    accepts_pay_later = models.BooleanField(default=True, help_text='Pay on delivery or collection, or by EFT.')
    pay_later_instructions = models.TextField(blank=True, help_text='Shown to the shopper, e.g. EFT banking details or cash/card on delivery.')

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return self.name

    @property
    def can_take_paystack(self):
        return self.accepts_paystack and bool(self.paystack_subaccount_code)

    def notify_email(self):
        return self.order_email or self.contact_email or getattr(self.company, 'email', '') or ''

    def delivery_fee_for(self, subtotal):
        if self.free_delivery_over is not None and subtotal >= self.free_delivery_over:
            return Decimal('0.00')
        return self.delivery_fee

    def delivers_to(self, *parts):
        areas = [a.strip().lower() for a in (self.delivery_areas or []) if str(a).strip()]
        if not areas:
            return True
        values = {str(p).strip().lower() for p in parts if str(p or '').strip()}
        return any(a in values for a in areas)

    @staticmethod
    def unique_slug(name, exclude_pk=None):
        base = slugify(name)[:60] or 'store'
        slug, n = base, 2
        while Store.objects.filter(slug=slug).exclude(pk=exclude_pk).exists():
            slug, n = f'{base}-{n}', n + 1
        return slug


class Product(models.Model):
    store = models.ForeignKey(Store, on_delete=models.CASCADE, related_name='products')
    name = models.CharField(max_length=160)
    description = models.TextField(blank=True)
    category = models.CharField(max_length=80, blank=True)
    sku = models.CharField(max_length=60, blank=True)
    price = models.DecimalField(max_digits=10, decimal_places=2, validators=[MinValueValidator(Decimal('0.01'))])
    compare_at_price = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    stock = models.PositiveIntegerField(null=True, blank=True, help_text='Empty means not tracked (always available).')
    is_active = models.BooleanField(default=True)
    sort_order = models.IntegerField(default=0)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['sort_order', 'name']

    def __str__(self):
        return self.name

    @property
    def in_stock(self):
        return self.stock is None or self.stock > 0


class ProductImage(models.Model):
    product = models.ForeignKey(Product, on_delete=models.CASCADE, related_name='images')
    image = models.FileField(upload_to=product_image_path)
    sort_order = models.IntegerField(default=0)

    class Meta:
        ordering = ['sort_order', 'id']


def _token():
    return secrets.token_urlsafe(24)


def _reference():
    alphabet = string.ascii_uppercase.replace('O', '').replace('I', '') + '23456789'
    return 'AS' + ''.join(secrets.choice(alphabet) for _ in range(8))


class Order(models.Model):
    AWAITING_PAYMENT, NEW, CONFIRMED, PACKED = 'awaiting_payment', 'new', 'confirmed', 'packed'
    DISPATCHED, READY, DELIVERED, COLLECTED, CANCELLED = 'dispatched', 'ready_for_collection', 'delivered', 'collected', 'cancelled'
    STATUSES = [
        (AWAITING_PAYMENT, 'Awaiting payment'), (NEW, 'New'), (CONFIRMED, 'Confirmed'), (PACKED, 'Packed'),
        (DISPATCHED, 'Dispatched'), (READY, 'Ready for collection'), (DELIVERED, 'Delivered'),
        (COLLECTED, 'Collected'), (CANCELLED, 'Cancelled'),
    ]
    DELIVERY, COLLECTION = 'delivery', 'collection'
    PAYSTACK, PAY_LATER = 'paystack', 'pay_later'
    UNPAID, PAID, FAILED, REFUNDED = 'unpaid', 'paid', 'failed', 'refunded'

    reference = models.CharField(max_length=20, unique=True, default=_reference)
    access_token = models.CharField(max_length=48, default=_token, editable=False)
    store = models.ForeignKey(Store, on_delete=models.PROTECT, related_name='orders')
    user = models.ForeignKey(settings.AUTH_USER_MODEL, null=True, blank=True, on_delete=models.SET_NULL, related_name='store_orders')

    customer_name = models.CharField(max_length=120)
    customer_email = models.EmailField()
    customer_phone = models.CharField(max_length=30)

    fulfilment = models.CharField(max_length=12, choices=[(DELIVERY, 'Delivery'), (COLLECTION, 'Collection')])
    address_line1 = models.CharField(max_length=160, blank=True)
    address_line2 = models.CharField(max_length=160, blank=True)
    suburb = models.CharField(max_length=80, blank=True)
    city = models.CharField(max_length=80, blank=True)
    province = models.CharField(max_length=60, blank=True)
    postal_code = models.CharField(max_length=10, blank=True)
    customer_note = models.TextField(blank=True)

    subtotal = models.DecimalField(max_digits=12, decimal_places=2)
    delivery_fee = models.DecimalField(max_digits=10, decimal_places=2, default=Decimal('0.00'))
    total = models.DecimalField(max_digits=12, decimal_places=2)
    currency = models.CharField(max_length=3, default='ZAR')

    payment_method = models.CharField(max_length=12, choices=[(PAYSTACK, 'Paystack'), (PAY_LATER, 'Pay on delivery or EFT')])
    payment_status = models.CharField(max_length=10, default=UNPAID, choices=[(UNPAID, 'Unpaid'), (PAID, 'Paid'), (FAILED, 'Failed'), (REFUNDED, 'Refunded')])
    payment_reference = models.CharField(max_length=60, blank=True, db_index=True)
    paid_at = models.DateTimeField(null=True, blank=True)

    status = models.CharField(max_length=24, choices=STATUSES, default=NEW, db_index=True)
    courier = models.CharField(max_length=80, blank=True)
    tracking_number = models.CharField(max_length=80, blank=True)
    tracking_url = models.URLField(blank=True)
    stock_released = models.BooleanField(default=False)

    created_at = models.DateTimeField(auto_now_add=True, db_index=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return self.reference

    @property
    def is_final(self):
        return self.status in (self.DELIVERED, self.COLLECTED, self.CANCELLED)

    def tracking_link(self):
        base = getattr(settings, 'STORE_PUBLIC_URL', 'https://uat.articsentinel.com').rstrip('/')
        return f'{base}/store/order/{self.reference}?t={self.access_token}'


class OrderItem(models.Model):
    order = models.ForeignKey(Order, on_delete=models.CASCADE, related_name='items')
    product = models.ForeignKey(Product, null=True, on_delete=models.SET_NULL, related_name='+')
    name = models.CharField(max_length=160)
    sku = models.CharField(max_length=60, blank=True)
    unit_price = models.DecimalField(max_digits=10, decimal_places=2)
    quantity = models.PositiveIntegerField()
    line_total = models.DecimalField(max_digits=12, decimal_places=2)


class OrderEvent(models.Model):
    order = models.ForeignKey(Order, on_delete=models.CASCADE, related_name='events')
    status = models.CharField(max_length=24, blank=True)
    title = models.CharField(max_length=160)
    note = models.TextField(blank=True)
    by_store = models.BooleanField(default=False)
    created_at = models.DateTimeField(default=timezone.now)

    class Meta:
        ordering = ['created_at', 'id']


class StoreEmail(models.Model):
    """Outbox: emails are saved with the change that causes them, then sent with retries."""
    order = models.ForeignKey(Order, on_delete=models.CASCADE, related_name='emails')
    kind = models.CharField(max_length=40)
    recipient = models.EmailField()
    subject = models.CharField(max_length=200)
    body = models.TextField()
    html = models.TextField(blank=True)
    reply_to = models.EmailField(blank=True)
    attempts = models.PositiveIntegerField(default=0)
    next_attempt_at = models.DateTimeField(default=timezone.now, db_index=True)
    sent_at = models.DateTimeField(null=True, blank=True)
    last_error = models.CharField(max_length=80, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
