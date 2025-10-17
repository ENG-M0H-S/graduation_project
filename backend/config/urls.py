
from django.contrib import admin
from django.urls import include, path
from web_project.views import SystemView
from django.conf import settings
from django.conf.urls.static import static
from drf_spectacular.views import SpectacularAPIView, SpectacularRedocView, SpectacularSwaggerView


urlpatterns = [
    path("admin/", admin.site.urls),
    # starter urls
    path("", include("apps.usermanage.urls")),
    # pages urls
    path("", include("apps.pages.urls")),
    # auth urls
    path("", include("auth.urls")),
    # generals urls
    path("", include("apps.generals.urls")),
    # plantations urls
    path("", include("apps.plantations.urls")),
    # notifications urls
    path("", include("apps.notifications.urls")),
    # marketing urls
    path("", include("apps.marketing.urls")),
    # FrontPages urls
    path("", include("apps.front_pages.urls")),
    # auth api
    path("", include('auth.urls_api')),
    # usermanage api
    path("", include('apps.usermanage.urls_api')),
    # plantations api
    path("api/", include('apps.plantations.api_urls')),
    # marketing api
    path("api/", include('apps.marketing.api_urls')),
    # notifications api
    path("api/", include('apps.notifications.api_urls')),
    # notifications api
    path("api/", include('apps.generals.api_urls')),
    # soil api
    path("api/", include('apps.soil_classifier.urls')),
    

    path('schema/', SpectacularAPIView.as_view(), name='schema'),
    path('swagger/', SpectacularSwaggerView.as_view(url_name='schema'), name='swagger-ui'),
    path('redoc/', SpectacularRedocView.as_view(url_name='schema'), name='redoc'),
    
    
]+ static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)


# if settings.DEBUG:
#     urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)


handler404 = SystemView.as_view(template_name="pages_misc_error.html", status=404)
handler403 = SystemView.as_view(template_name="pages_misc_not_authorized.html", status=403)
handler400 = SystemView.as_view(template_name="pages_misc_error.html", status=400)
handler500 = SystemView.as_view(template_name="pages_misc_error.html", status=500)
