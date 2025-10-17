from rest_framework import generics, status
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from .models import *
from .serializers import *
from rest_framework.views import APIView



class NotificationController(APIView):
    permission_classes = [IsAuthenticated]
    
    def get_unread_notifications(self, user):
        """جلب جميع الإشعارات غير المقروءة مع تحسين الأداء"""
        return {
            'season': SeasonAreaAlert.objects.filter(user=user, is_read=False)
                    .select_related('notification', 'season'),
            'transaction': TransactionAlert.objects.filter(user=user, is_read=False)
                        .select_related('notification', 'transaction'),
            'crop': CropsAlert.objects.filter(user=user, is_read=False)
                .select_related('notification', 'crop')
        }
    
    def get_read_notifications(self, user):
        """جلب جميع الإشعارات المقروءة مصنفة حسب النوع"""
        return {
            'season': SeasonAreaAlert.objects.filter(user=user, is_read=True),
            'transaction': TransactionAlert.objects.filter(user=user, is_read=True),
            'crop': CropsAlert.objects.filter(user=user, is_read=True)
        }
    
    def get_notification_counts(self, user):
        """جلب عدد الإشعارات غير المقروءة لكل نوع"""
        unread = self.get_unread_notifications(user)
        return {
            'season': unread['season'].count(),
            'transaction': unread['transaction'].count(),
            'crop': unread['crop'].count(),
            'total': sum([unread[k].count() for k in unread])
        }
    
    def get(self, request):
        """جلب جميع الإشعارات مصنفة ومفصلة"""
        user = request.user
        
        # جلب البيانات
        unread_notifications = self.get_unread_notifications(user)
        read_notifications = self.get_read_notifications(user)
        counts = self.get_notification_counts(user)
        
        # تسلسل البيانات
        serialized_data = {
            'counts': counts,
            'unread': {
                'season': SeasonAlertSerializer(unread_notifications['season'], many=True).data,
                'transaction': TransactionAlertSerializer(unread_notifications['transaction'], many=True).data,
                'crop': CropAlertSerializer(unread_notifications['crop'], many=True).data,
            },
            'read': {
                'season': SeasonAlertSerializer(read_notifications['season'], many=True).data,
                'transaction': TransactionAlertSerializer(read_notifications['transaction'], many=True).data,
                'crop': CropAlertSerializer(read_notifications['crop'], many=True).data,
            }
        }
        
        return Response(serialized_data, status=status.HTTP_200_OK)
    
    def post(self, request, alert_type, alert_id):
        """تحديد إشعار كمقروء"""
        user = request.user
        
        model_map = {
            'season': SeasonAreaAlert,
            'transaction': TransactionAlert,
            'crop': CropsAlert
        }
        
        if alert_type not in model_map:
            return Response(
                {'error': 'نوع الإشعار غير صحيح'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        try:
            alert = model_map[alert_type].objects.get(id=alert_id, user=user)
            alert.is_read = True
            alert.save()
            
            return Response(
                {'success': True, 'message': 'تم تحديد الإشعار كمقروء'},
                status=status.HTTP_200_OK
            )
        
        except model_map[alert_type].DoesNotExist:
            return Response(
                {'error': 'الإشعار غير موجود أو لا ينتمي لهذا المستخدم'},
                status=status.HTTP_404_NOT_FOUND
            )
        except Exception as e:
            return Response(
                {'error': str(e)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
            

class MarkNotificationAsRead(generics.GenericAPIView):
    permission_classes = [IsAuthenticated]
    
    def post(self, request, alert_type, alert_id):
        user = request.user
        
        try:
            if alert_type == 'season':
                alert = SeasonAreaAlert.objects.get(id=alert_id, user=user)
            elif alert_type == 'transaction':
                alert = TransactionAlert.objects.get(id=alert_id, user=user)
            elif alert_type == 'crop':
                alert = CropsAlert.objects.get(id=alert_id, user=user)
            else:
                return Response(
                    {'success': False, 'message': 'نوع الإشعار غير صحيح'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            alert.is_read = True
            alert.save()
            
            return Response({'success': True})
        
        except Exception as e:
            return Response(
                {'success': False, 'message': str(e)},
                status=status.HTTP_400_BAD_REQUEST
            )
            
