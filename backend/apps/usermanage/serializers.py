from apps.usermanage.models import Account, Transactions
from rest_framework import serializers


class AccountOutputSerializer(serializers.ModelSerializer):
    
    STATUS_CHOICES = [
        ("active", "مفعل"),
        ("inactive", "معطل"),
    ]
    
    image = serializers.ImageField(source='account.user.profile.image')
    user_name = serializers.CharField(source='account.user.username')
    balance = serializers.DecimalField(source='account.balance', max_digits=10, decimal_places=2, default=0.00)
    status = serializers.CharField(source='account.status', max_length=10, default="active")
    account_number = serializers.CharField(source='account.account_number')

    class Meta:
        model = Account
        fields = ['user_name', 'image', 'account_number', 'balance', 'status']


class TransactionSerializer(serializers.ModelSerializer):
    class Meta:
        model = Transactions
        fields = ['id', 'account', 'transaction_date', 'amount', 'transaction_type', 'description']