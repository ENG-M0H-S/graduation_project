from django import forms
from.models import AreaSeason, Governates, Areas, Seasons
from django.core.validators import RegexValidator

class GovernateForm(forms.ModelForm):
    class Meta:
        model = Governates
        fields = ['gv_name']

class AreaForm(forms.ModelForm):
    class Meta:
        model = Areas
        fields = ['governates', 'area_name']

class SeasonForm(forms.ModelForm):
    class Meta:
        model = Seasons
        fields = ['season_name', 'plant']
        labels = {
            'season_name': 'اسم الموسم',
            'plant': 'النبات المرتبط',
        }
        widgets = {
            'plant': forms.Select(attrs={'class': 'form-control'}),
            'season_name': forms.TextInput(attrs={'class': 'form-control'}),
        }

class AreaSeasonForm(forms.ModelForm):
    class Meta:
        model = AreaSeason
        fields = ['area', 'season', 'start_date', 'end_date']
        widgets = {
            'start_date': forms.TextInput(attrs={'placeholder': 'MM-DD'}),
            'end_date': forms.TextInput(attrs={'placeholder': 'MM-DD'}),
        }