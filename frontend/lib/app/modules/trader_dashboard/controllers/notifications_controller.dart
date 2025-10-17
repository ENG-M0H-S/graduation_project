import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../../../core/models/NotificationModels.dart';
import '../../../services/api_service.dart';
import '../../../services/local_notification_service.dart';
class TraderNotificationsController extends GetxController {
  final ApiService _apiService = Get.find<ApiService>();

  // قوائم الإشعارات
  final RxList<TransactionAlert> transactionAlerts = <TransactionAlert>[].obs;

  final RxList<TransactionAlert> ReadTransactionAlerts = <TransactionAlert>[].obs;

  // حالة التحميل
  final RxBool isLoading = false.obs;

  final RxBool irrigationNotificationsEnabled = true.obs;
  final RxBool fertilizationNotificationsEnabled = true.obs;
  final RxBool pestControlNotificationsEnabled = true.obs;
  final RxBool harvestNotificationsEnabled = true.obs;
  final RxBool weatherNotificationsEnabled = true.obs;
  final RxInt preferredNotificationTime = 8.obs;
  final RxBool inAppNotificationsEnabled = true.obs;
  final RxBool smsNotificationsEnabled = false.obs;
  final RxBool emailNotificationsEnabled = false.obs;
  final RxString phoneNumber = ''.obs;
  final RxString email = ''.obs;

  final selectedFilter = Rx<NotificationCategory?>(null);

  @override
  void onInit() {
    super.onInit();
    loadNotifications();
  }

  // جلب الإشعارات من API
  Future<void> loadNotifications() async {
    try {
      isLoading.value = true;
      final response = await _apiService.get('notifications/');

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;

        // معالجة الإشعارات غير المقروءة
        if (data['unread'] != null && data['unread'] is Map) {
          final unread = data['unread'] as Map<String, dynamic>;



          // إشعارات المعاملات
          if (unread['transaction'] != null && unread['transaction'] is List) {
            transactionAlerts.assignAll(
                (unread['transaction'] as List).map((e) => TransactionAlert.fromJson(e)).toList()
            );
          }


        }

        final unread = getUnreadNotificationsForDisplay();
        for (final notification in unread) {
          await LocalNotificationService.displayNotification(
            title: notification.title,
            body: notification.body,
          );
        }

        // معالجة الإشعارات المقروءة
        if (data['read'] != null && data['read'] is Map) {
          final read = data['read'] as Map<String, dynamic>;

          // إشعارات المعاملات
          if (read['transaction'] != null && read['transaction'] is List) {
            ReadTransactionAlerts.assignAll(
                (read['transaction'] as List).map((e) => TransactionAlert.fromJson(e)).toList()
            );
          }
        }

      } else {
        throw Exception('Failed to load notifications: ${response.statusCode}');
      }
    } catch (e) {
      Get.snackbar(
        'خطأ',
        'فشل في جلب الإشعارات',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red[100],
        colorText: Colors.red[800],
      );
      print('Error loading notifications: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // الحصول على جميع الإشعارات غير المقروءة
  List<FarmNotification> getUnreadNotifications() {
    final List<FarmNotification> all = [];
    all.addAll(transactionAlerts.map((e) => e.toFarmNotification()));
    return all;
  }

  // الحصول على جميع الإشعارات غير المقروءة
  List<FarmNotification> getReadNotifications() {
    final List<FarmNotification> all = [];
    all.addAll(ReadTransactionAlerts.map((e) => e.toFarmNotification()));
    return all;
  }

  List<FarmNotification> getUnreadNotificationsForDisplay() {
    final List<FarmNotification> unreadNotifications = [];

    // إضافة إشعارات المعاملات الغير مقروءة
    unreadNotifications.addAll(
        transactionAlerts.where((alert) => !alert.isRead).map((e) => e.toFarmNotification())
    );

    return unreadNotifications;
  }

  // الحصول على عدد الإشعارات غير المقروءة
  int getUnreadCount() {
    return
        transactionAlerts.where((n) => !n.isRead).length ;
  }

  // تحديد إشعار كمقروء
  Future<void> markAsRead(String alertType, int alertId) async {
    try {
      isLoading.value = true;
      await _apiService.post(
        'notifications/mark-as-read/$alertType/$alertId/',
        {},
      );

      // تحديث الحالة المحلية
      switch (alertType) {
        case 'transaction':
          final alert = transactionAlerts.firstWhere((a) => a.id == alertId);
          alert.isRead = true;
          transactionAlerts.refresh();
          break;

      }

      Get.snackbar('تم', 'تم تحديد الإشعار كمقروء',
          snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في تحديث حالة الإشعار');
      print('Error marking notification as read: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // تحديد جميع الإشعارات كمقروءة
  Future<void> markAllAsRead() async {
    try {
      isLoading.value = true;

      // تحديد كل الإشعارات غير المقروءة كمقروءة
      for (final alert in transactionAlerts.where((a) => !a.isRead)) {
        await markAsRead('transaction', alert.id);
      }
      Get.snackbar('تم', 'تم تحديد جميع الإشعارات كمقروءة',
          snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في تحديث حالة الإشعارات');
      print('Error marking all notifications as read: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // تغيير إعدادات الإشعارات
  void updateNotificationSettings({
    bool? irrigationEnabled,
    bool? fertilizationEnabled,
    bool? pestControlEnabled,
    bool? harvestEnabled,
    bool? weatherEnabled,
    int? preferredTime,
    bool? inAppEnabled,
    bool? smsEnabled,
    bool? emailEnabled,
    String? phone,
    String? emailAddress,
  }) {
    if (irrigationEnabled != null) irrigationNotificationsEnabled.value = irrigationEnabled;
    if (fertilizationEnabled != null) fertilizationNotificationsEnabled.value = fertilizationEnabled;
    if (pestControlEnabled != null) pestControlNotificationsEnabled.value = pestControlEnabled;
    if (harvestEnabled != null) harvestNotificationsEnabled.value = harvestEnabled;
    if (weatherEnabled != null) weatherNotificationsEnabled.value = weatherEnabled;

    if (preferredTime != null) preferredNotificationTime.value = preferredTime;

    if (inAppEnabled != null) inAppNotificationsEnabled.value = inAppEnabled;
    if (smsEnabled != null) smsNotificationsEnabled.value = smsEnabled;
    if (emailEnabled != null) emailNotificationsEnabled.value = emailEnabled;

    if (phone != null) phoneNumber.value = phone;
    if (emailAddress != null) email.value = emailAddress;

    // حفظ الإعدادات (في تطبيق حقيقي سيتم حفظها في قاعدة البيانات)
    Get.snackbar(
      'تم الحفظ',
      'تم حفظ إعدادات الإشعارات بنجاح',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green[100],
      colorText: Colors.green[800],
    );
  }

  // الحصول على أيقونة نوع الإشعار
  IconData getNotificationTypeIcon(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.crop:
        return Icons.compost;
      case NotificationCategory.transaction:
        return Icons.receipt;
      case NotificationCategory.season:
        return Icons.calendar_today;
      default:
        return Icons.notifications;
    }
  }

  // الحصول على لون نوع الإشعار
  Color getNotificationTypeColor(NotificationCategory type) {
    switch (type) {
      case NotificationCategory.crop:
        return Colors.amber;
      case NotificationCategory.season:
        return Colors.blue;
      case NotificationCategory.transaction:
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  // الحصول على نص نوع الإشعار
  String getNotificationTypeText(NotificationCategory type) {
    switch (type) {
      case NotificationCategory.crop:
        return 'زراعية';
      case NotificationCategory.season:
        return 'مواسم';
      case NotificationCategory.transaction:
        return 'معاملات مالية';
      default:
        return 'أخرى';
    }
  }
}
