from rest_framework import serializers
from .models import Notifications, SeasonAreaAlert, TransactionAlert, CropsAlert

class NotificationSerializer(serializers.ModelSerializer):
    class Meta:
        model = Notifications
        fields = ['id', 'notification_type', 'title', 'message']

class SeasonAlertSerializer(serializers.ModelSerializer):
    notification = NotificationSerializer()
    
    class Meta:
        model = SeasonAreaAlert
        fields = ['id', 'user', 'notification', 'season', 'created_at', 'is_read']
        read_only_fields = ['user', 'created_at']

class TransactionAlertSerializer(serializers.ModelSerializer):
    notification = NotificationSerializer()
    
    class Meta:
        model = TransactionAlert
        fields = ['id', 'user', 'notification', 'transaction', 'created_at', 'is_read']
        read_only_fields = ['user', 'created_at']

class CropAlertSerializer(serializers.ModelSerializer):
    notification = NotificationSerializer()
    
    class Meta:
        model = CropsAlert
        fields = ['id', 'user', 'notification', 'crop', 'created_at', 'is_read']
        read_only_fields = ['user', 'created_at']