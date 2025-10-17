from django import forms
from apps.usermanage.models import Account,Transactions

from django.contrib.auth.models import User
from django.contrib.auth.forms import UserCreationForm
from auth.models import Profile

class UserCreationForm(UserCreationForm):
    phone_number = forms.IntegerField(
        label='رقم الهاتف',
        required=True,
        widget=forms.NumberInput(attrs={'class': 'form-control'})
    )
    user_type = forms.ChoiceField(
        label='نوع المستخدم',
        choices=Profile.USER_TYPE,
        required=True,
        widget=forms.Select(attrs={'class': 'form-control'})
    )
    email = forms.EmailField(
        label='البريد الإلكتروني',
        required=True,
        widget=forms.EmailInput(attrs={'class': 'form-control'})
    )

    class Meta:
        model = User
        fields = ['username', 'email', 'password1', 'password2', 'phone_number', 'user_type']
        widgets = {
            'username': forms.TextInput(attrs={'class': 'form-control'}),
            'password1': forms.PasswordInput(attrs={'class': 'form-control'}),
            'password2': forms.PasswordInput(attrs={'class': 'form-control'}),
        }

        
    def clean_email(self):
        email = self.cleaned_data.get('email')
        if User.objects.filter(email=email).exclude(pk=self.instance.pk if self.instance else None).exists():
            raise forms.ValidationError("هذا البريد الإلكتروني مسجل مسبقاً")
        return email
    
    def clean_phone_number(self):
        phone_number = self.cleaned_data.get('phone_number')
        if Profile.objects.filter(phone_number=phone_number).exclude(user=self.instance if self.instance else None).exists():
            raise forms.ValidationError("رقم الهاتف مسجل مسبقاً")
        return phone_number


class AccountForm(forms.ModelForm):
    class Meta:
        model = Account
        fields = '__all__'


class TransactionsForm(forms.ModelForm):
    class Meta:
        model = Transactions
        fields = '__all__'
      