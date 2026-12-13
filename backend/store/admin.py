from django.contrib import admin

from .models import Order, OrderEvent, OrderItem, Product, Store, StoreEmail


@admin.register(Store)
class StoreAdmin(admin.ModelAdmin):
    list_display = ('name', 'slug', 'company', 'is_published', 'accepts_paystack', 'accepts_pay_later')
    list_filter = ('is_published',)
    search_fields = ('name', 'slug')


@admin.register(Product)
class ProductAdmin(admin.ModelAdmin):
    list_display = ('name', 'store', 'price', 'stock', 'is_active')
    list_filter = ('is_active', 'store')
    search_fields = ('name', 'sku')


class ItemInline(admin.TabularInline):
    model = OrderItem
    extra = 0
    readonly_fields = ('name', 'sku', 'unit_price', 'quantity', 'line_total')


class EventInline(admin.TabularInline):
    model = OrderEvent
    extra = 0


@admin.register(Order)
class OrderAdmin(admin.ModelAdmin):
    list_display = ('reference', 'store', 'customer_name', 'total', 'status', 'payment_status', 'created_at')
    list_filter = ('status', 'payment_status', 'store')
    search_fields = ('reference', 'customer_name', 'customer_email')
    inlines = [ItemInline, EventInline]
    readonly_fields = ('access_token',)


@admin.register(StoreEmail)
class StoreEmailAdmin(admin.ModelAdmin):
    list_display = ('order', 'kind', 'attempts', 'sent_at', 'last_error', 'next_attempt_at')
    list_filter = ('kind',)
    exclude = ('body', 'html')
    actions = ['retry_now']

    @admin.action(description='Retry now')
    def retry_now(self, request, queryset):
        from django.utils import timezone
        queryset.filter(sent_at__isnull=True).update(next_attempt_at=timezone.now())
