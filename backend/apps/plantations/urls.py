from django.urls import path
from . import views
from django.contrib.auth.decorators import login_required


urlpatterns = [
   path("categories/", login_required(views.PlantationsView.as_view(template_name="categories.html")), name="categories"),  
    path("categories-view/", login_required(views.CategoriesListView.as_view()), name="categories_view"),  
    path("plants/", login_required(views.PlantationsView.as_view(template_name="plant_list.html")), name="plants"),
    
    path("crops/", login_required(views.CropListView.as_view(template_name="crop_list.html")), name="crops"),
    path('detail/<int:pk>/', login_required(views.CropDetailView.as_view(template_name="crop_detail.html")), name='crop_detail'),  # رابط صفحة التفاصيل
    path('crops/harvested/',login_required(views.CropListView.as_view()), {'status': 'harvested'}, name='crop_list_harvested'),  # المحاصيل التي تم حصادها
    path('crops/failed/', login_required(views.CropListView.as_view()), {'status': 'failed'}, name='crop_list_failed'),  # المحاصيل التالفة
    path('crop/<int:crop_id>/watering/', login_required(views.watering_crop), name='watering_crop'),
    path('crop/<int:crop_id>/fertilization/', login_required(views.fertilization_crop), name='fertilization_crop'),
    path('crop/<int:crop_id>/harvest/', login_required(views.harvest_crop), name='harvest_crop'),
    path('crop/<int:crop_id>/fail/', login_required(views.fail_crop), name='fail_crop'),    
    path('crops/manage/', login_required(views.manage_crop), name='manage_crop'),
    path('crops/delete/<int:crop_id>/',login_required( views.delete_crop), name='delete_crop'),
    
    path("vegetables/", login_required(views.PlantationsView.as_view(template_name="plant_list.html")), name="vegetables"),
    path("fruits/", login_required(views.PlantationsView.as_view(template_name="plant_list.html")), name="fruits"),
    path("grains/", login_required(views.PlantationsView.as_view(template_name="plant_list.html")), name="grains"),
    path("herbs/", login_required(views.PlantationsView.as_view(template_name="plant_list.html")), name="herbs"),
    
    path("plant/<int:plant_id>/", login_required(views.PlantationsView.as_view(template_name="plant_details.html")), name="plant_details"),
    
    path("plants/manage/", login_required(views.manage_plant), name="manage_plant"),
    path("plants/delete/<int:plant_id>/", login_required(views.delete_plant), name="delete_plant"),
    
]
