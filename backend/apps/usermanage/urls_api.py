
from django.urls import path

from apps.usermanage.views_api import *


urlpatterns = [
       
    path('api/myaccount/', MyAccountAPI.as_view(), name='my-account'),
    path('api/transactions/', TransactionListView.as_view(), name='transactions-list'),
    
]