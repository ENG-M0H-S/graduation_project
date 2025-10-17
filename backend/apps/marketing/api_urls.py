from django.urls import path
from .api_views import *

urlpatterns = [
    path('farmer/products/', FarmerProductsView.as_view(), name='farmer-products'),
    path('direct_sell/', DirectSaleAPIView.as_view(), name='direct-sell-api'),
    path('farmer/sales/', FarmerSalesView.as_view(), name='farmer-sales'),
    path('orders/', SimpleOrdersView.as_view(), name='simple-orders'),
    path('orders/confirm/', ConfirmDeliveryView.as_view(), name='confirm-delivery'),
    path('orders/cancel/', CancelOrderView.as_view(), name='cancel-order'),
    path('market/products/', MarketProductsAPIView.as_view(), name='market-products'),
    path('orders/confirm_order/', OrderConfirmAPIView.as_view(), name='confirm-order'),
    path('orders/<int:order_id>/report/', SubmitOrderReportAPI.as_view(), name='submit_order_report'),
    path('merchant/inventory/', MerchantInventoryAPIView.as_view(), name='merchant-inventory-api'),
]