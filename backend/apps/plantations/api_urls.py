from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .api_views import  CropCreateAPIView, PlantsViewSet, CropsViewSet

router = DefaultRouter()
router.register(r'plants', PlantsViewSet, basename='plants')
router.register(r'crops', CropsViewSet, basename='crops')

urlpatterns = [
    path('plantation/', include(router.urls)),
    path('crops/create/', CropCreateAPIView.as_view(), name='crop-create'),
]