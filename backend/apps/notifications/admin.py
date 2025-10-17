from django.contrib import admin
from .models import *

admin.site.register(Notifications)
admin.site.register(SeasonAreaAlert)
admin.site.register(TransactionAlert)
admin.site.register(CropsAlert)