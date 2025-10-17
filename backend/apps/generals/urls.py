from django.contrib.auth.decorators import login_required
from django.urls import path
from . import views

# قائمة المسارات الأصلية
urlpatterns = [
    path(
        "index/",
        login_required(views.website_dashboard.as_view(template_name="index.html")),
        name="index",
    ),
    path("govarnates/", login_required(views.GeneralsView.as_view(template_name="govarnates.html")), name="govarnates"),  
    path("governates-view/", login_required(views.GovernatesListView.as_view()), name="governates_view"),  
    
    path("areas/", login_required(views.GeneralsView.as_view(template_name="areas.html")), name="areas"), 
    path("areas-view/", login_required(views.AreasListView.as_view()), name="areas_view"),  
    
    path("ajax/plants/", login_required(views.plants_list_ajax), name="plants_list_ajax"),
    path("seasons/", login_required(views.GeneralsView.as_view(template_name="seasons.html")), name="seasons"),  
    path("seasons-view/", login_required(views.SeasonsListView.as_view()), name="seasons_view"),  
    
    path("areaseasons/", login_required(views.GeneralsView.as_view(template_name="areaseasons.html")), name="areaseasons"),  
    path("areaseasons-view/", login_required(views.AreaSeasonsListView.as_view()), name="areaseasons_view"),  
    
    path('governates/new/', login_required(views.Add_Governate), name='add_governate'),
    path('governates/edit/', login_required(views.Add_Governate), name='edit_governate'),
    path('governates/delete/<int:governate_id>/', login_required(views.Delete_Governate), name='delete_governate'),
    
    path('areas/new/', login_required(views.Add_Area), name='add_area'),
    path('areas/edit/', login_required(views.Add_Area), name='edit_area'),
    path('areas/delete/<int:area_id>/', login_required(views.Delete_Area), name='delete_area'),
    
    path('seasons/new/', login_required(views.Add_Season), name='add_season'),
    path('seasons/edit/', login_required(views.Add_Season), name='edit_season'),
    path('seasons/delete/<int:season_id>/', login_required(views.Delete_Season), name='delete_season'),
    
    path('areaseasons/new/', login_required(views.Add_Area_Season), name='add_area_season'),
    path('areaseasons/edit/', login_required(views.Add_Area_Season), name='edit_area_season'),
    path('areaseasons/delete/<int:area_season_id>/', login_required(views.Delete_Area_Season), name='delete_area_season'),
    
    
    #--------------------reports--------------------
    
    path('users/dashboard/', views.website_dashboard.as_view(), name='users_dashboard'),
    path('users/export/pdf/', views.export_users_pdf, name='export_users_pdf'),
    path('users/export/excel/', views.export_users_excel, name='export_users_excel'),
    
    
    
    path('export-crops-pdf/', views.export_crops_pdf, name='export-crops-pdf'),
    path('export-crops-excel/', views.export_crops_excel, name='export-crops-excel'),
    
    path('export/sales-orders/pdf/', views.export_sales_orders_pdf, name='export_sales_orders_pdf'),
    path('export/sales-orders/excel/', views.export_sales_orders_excel, name='export_sales_orders_excel'),
    
    path('export/product/pdf/', views.export_products_report_pdf, name='export_product_pdf'),
    path('export/product/excel/', views.export_products_report_excel, name='export_product_excel'),
    
    path('weather/', login_required(views.GovernateWeatherView.as_view()), name='weather_page'),
]