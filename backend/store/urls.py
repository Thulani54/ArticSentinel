from django.urls import path

from . import views as v

# Mounted at api/store/
urlpatterns = [
    path('stores/', v.stores),
    path('stores/<slug:slug>/', v.store_detail),
    path('products/', v.products),
    path('products/<int:pk>/', v.product_detail),
    path('checkout/', v.checkout),
    path('orders/mine/', v.my_orders),
    path('orders/<str:reference>/', v.order_detail),
    path('orders/<str:reference>/pay/', v.order_pay),
    path('orders/<str:reference>/verify/', v.order_verify),
    path('paystack/webhook/', v.paystack_webhook),
    path('paystack/banks/', v.paystack_banks),
    path('manage/<int:company_id>/summary/', v.manage_summary),
    path('manage/<int:company_id>/store/', v.manage_store),
    path('manage/<int:company_id>/store/logo/', v.manage_logo),
    path('manage/<int:company_id>/paystack/', v.manage_paystack),
    path('manage/<int:company_id>/products/', v.manage_products),
    path('manage/<int:company_id>/products/<int:pk>/', v.manage_product),
    path('manage/<int:company_id>/products/<int:pk>/images/', v.manage_product_images),
    path('manage/<int:company_id>/products/<int:pk>/images/<int:image_id>/', v.manage_product_image),
    path('manage/<int:company_id>/orders/', v.manage_orders),
    path('manage/<int:company_id>/orders/<str:reference>/', v.manage_order),
    path('manage/<int:company_id>/orders/<str:reference>/status/', v.manage_order_status),
    path('manage/<int:company_id>/orders/<str:reference>/paid/', v.manage_order_paid),
]
