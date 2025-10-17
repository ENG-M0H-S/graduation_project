from django.urls import path
from .views import *


urlpatterns = [
    path(
        "",
        FrontPagesView.as_view(template_name="landing_page.html"),
        name="landing-page",
    ),
    path('plant/<int:plant_id>/detail/', plant_detail_modal, name='plant_detail_modal'),
    path('contact/', contact_us, name='contact_us'),
]
