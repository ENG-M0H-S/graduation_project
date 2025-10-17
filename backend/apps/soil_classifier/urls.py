from django.urls import path
from .views import SoilClassificationView

urlpatterns = [
    path('classify-soil/', SoilClassificationView.as_view(), name='classify-soil'),
]
