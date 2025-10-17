from django.urls import path
from . import views
from django.contrib.auth.decorators import login_required

urlpatterns = [
   path('products/', login_required(views.ProductView.as_view()), name='products'),
   path('products/category/<int:category_id>/', login_required(views.ProductByCategoryListView.as_view()), name='products_by_category'),
   path('products/direct-sell/', login_required(views.direct_sell), name='direct_sell'),
   
   path('user-sales/', login_required(views.user_sales), name='user_sales'),
   
   path('market-product/', login_required(views.MarketProductsView.as_view()), name='market_products'),
   path('market-product/category/<int:category_id>/', login_required(views.CategoryProductsView.as_view()), name='category_products'),
   
   path('confirm_order/', login_required(views.confirm_order), name='confirm_order'),
   path('orders/', login_required(views.OrdersView.as_view()), name='orders'),
   path('orders/get-order-details/<int:order_id>/', login_required(views.OrderDetailsView.as_view()), name='order_details'),
   path('orders/<int:order_id>/confirm/', login_required(views.confirm_delivery), name='confirm_delivery'),
   path('orders/<int:order_id>/cancel/', login_required(views.cancel_order), name='cancel_order'),
   
   path('manage_orders/', login_required(views.AdminOrdersView.as_view()), name='admin_orders'),
   
   path('inventory/', login_required(views.InventoryView.as_view()), name='inventory'),
   
   path('reports/active/', login_required(views.ActiveReportsListView.as_view()), name='active_reports'),
   path('reports/<int:report_id>/resolve/', login_required(views.ResolveReportView.as_view()), name='resolve_report'),
   path('reports/<int:order_id>/create/', views.submit_order_report, name='submit_order_report'),
   
   path('manage_orders/<int:order_id>/confirm/', login_required(views.admin_confirm_order), name='admin_confirm_delivery'),
   path('manage_orders/<int:order_id>/cancel/', login_required(views.admin_cancel_order), name='admin_cancel_order'),
]
