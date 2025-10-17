from rest_framework.response import Response
from rest_framework import status
from rest_framework.views import APIView
from drf_spectacular.utils import extend_schema
from rest_framework import generics
from .models import Transactions
from .serializers import TransactionSerializer, AccountOutputSerializer
from django.db.models import Sum

@extend_schema(tags=['Authentication'])
class MyAccountAPI(APIView):
    serializer_class = AccountOutputSerializer
    
    def get(self, request):
        serializer = self.serializer_class(request.user)
        return Response(serializer.data, status=status.HTTP_200_OK)


class TransactionListView(generics.ListAPIView):
    serializer_class = TransactionSerializer
    
    def get_queryset(self):
        # الحصول على معاملات المستخدم الحالي فقط
        user = self.request.user
        return Transactions.objects.filter(account__user=user).order_by('-transaction_date')
    
    def list(self, request, *args, **kwargs):
        queryset = self.get_queryset()
        serializer = self.get_serializer(queryset, many=True)
        
        # حساب الإجماليات
        total_deposit = queryset.filter(transaction_type='deposit').aggregate(
            total=Sum('amount')
        )['total'] or 0
        
        total_withdraw = queryset.filter(transaction_type='withdraw').aggregate(
            total=Sum('amount')
        )['total'] or 0
        
        response_data = {
            'transactions': serializer.data,
            'summary': {
                'total_deposit': total_deposit,
                'total_withdraw': total_withdraw,
                'current_balance': total_deposit - total_withdraw
            }
        }
        
        return Response(response_data)
    
    