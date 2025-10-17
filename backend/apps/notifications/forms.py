from django import forms
from .models import Notifications, SeasonAreaAlert



class NotificationForm(forms.ModelForm):
    class Meta:
        model = Notifications
        fields = ['title',  'notification_type','message']


class SeasonAlertForm(forms.ModelForm):
    class Meta:
        model = SeasonAreaAlert
        fields = ['user', 'notification', 'season'] 