import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/models/NotificationModels.dart';
import '../controllers/notification_controller.dart';

class NotificationsView extends GetView<NotificationController> {
  const NotificationsView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الإشعارات'),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'غير المقروءة'),
              Tab(text: 'المقروءة'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildUnreadNotificationsTab(),
            _buildReadNotificationsTab(),
          ],
        ),
      ),
    );
  }

  // تبويب الإشعارات غير المقروءة
  Widget _buildUnreadNotificationsTab() {
    return Column(
      children: [
        // شريط التصفية
        _buildFilterBar(),
        // قائمة الإشعارات
        Expanded(
          child: Obx(() {
            if (controller.isLoading.value) {
              return const Center(child: CircularProgressIndicator());
            }

            final filteredNotifications = _getFilteredNotifications(false);

            return RefreshIndicator(
              onRefresh: controller.loadNotifications,
              child: filteredNotifications.isEmpty
                  ? const Center(child: Text('لا توجد إشعارات غير مقروءة'))
                  : ListView.builder(
                itemCount: filteredNotifications.length,
                itemBuilder: (context, index) {
                  return _buildNotificationItem(filteredNotifications[index]);
                },
              ),
            );
          }),
        ),
      ],
    );
  }

  // تبويب الإشعارات المقروءة
  Widget _buildReadNotificationsTab() {
    return Column(
      children: [
        // شريط التصفية
        _buildFilterBar(),
        // قائمة الإشعارات
        Expanded(
          child: Obx(() {
            if (controller.isLoading.value) {
              return const Center(child: CircularProgressIndicator());
            }

            final filteredNotifications = _getFilteredNotifications(true);

            return RefreshIndicator(
              onRefresh: controller.loadNotifications,
              child: filteredNotifications.isEmpty
                  ? const Center(child: Text('لا توجد إشعارات مقروءة'))
                  : ListView.builder(
                itemCount: filteredNotifications.length,
                itemBuilder: (context, index) {
                  return _buildNotificationItem(filteredNotifications[index]);
                },
              ),
            );
          }),
        ),
      ],
    );
  }

  // شريط تصفية الإشعارات
  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      color: Colors.grey[100],
      child: Obx(() {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip(
                label: 'الكل',
                selected: controller.selectedFilter.value == null,
                onSelected: () => controller.selectedFilter.value = null,
              ),
              const SizedBox(width: 8),
              _buildFilterChip(
                label: 'الموسم',
                selected: controller.selectedFilter.value == NotificationCategory.season,
                onSelected: () => controller.selectedFilter.value = NotificationCategory.season,
                icon: Icons.calendar_today,
                color: Colors.blue,
              ),
              const SizedBox(width: 8),
              _buildFilterChip(
                label: 'المعاملات',
                selected: controller.selectedFilter.value == NotificationCategory.transaction,
                onSelected: () => controller.selectedFilter.value = NotificationCategory.transaction,
                icon: Icons.receipt,
                color: Colors.green,
              ),
              const SizedBox(width: 8),
              _buildFilterChip(
                label: 'المحاصيل',
                selected: controller.selectedFilter.value == NotificationCategory.crop,
                onSelected: () => controller.selectedFilter.value = NotificationCategory.crop,
                icon: Icons.eco,
                color: Colors.orange,
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.settings),
                onPressed: () => _showNotificationSettings(),
                tooltip: 'الإعدادات',
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onSelected,
    IconData? icon,
    Color? color,
  }) {
    return FilterChip(
      label: icon != null
          ? Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 4),
          Text(label),
        ],
      )
          : Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      backgroundColor: Colors.white,
      selectedColor: color?.withOpacity(0.2) ?? Colors.grey[200],
      checkmarkColor: color,
      labelStyle: TextStyle(
        color: selected ? color : Colors.black,
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? color ?? Colors.grey : Colors.grey[300]!,
          width: selected ? 1.5 : 1,
        ),
      ),
    );
  }

  // الحصول على الإشعارات المصفاة
  List<FarmNotification> _getFilteredNotifications(bool read) {
    final notifications = read
        ? controller.getReadNotifications()
        : controller.getUnreadNotifications();


    var filtered = notifications.where((n) => n.isRead == read).toList();

    if (controller.selectedFilter.value != null) {
      filtered = filtered.where((n) => n.category == controller.selectedFilter.value).toList();
    }

    // ترتيب الإشعارات من الأحدث إلى الأقدم
    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return filtered;
  }

  // عنصر الإشعار
  Widget _buildNotificationItem(FarmNotification notification) {
    final color = controller.getNotificationTypeColor(notification.category);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          final parts = notification.id.split('_');
          if (parts.length == 2) {
            final alertType = parts[0];
            final alertId = int.tryParse(parts[1]) ?? 0;
            if (alertId > 0 && !notification.isRead) {
              controller.markAsRead(alertType, alertId);
            }
          }
          _showNotificationDetails(notification);
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // أيقونة الإشعار
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  controller.getNotificationTypeIcon(notification.category),
                  color: color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              // محتوى الإشعار
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: notification.isRead ? FontWeight.normal : FontWeight.bold,
                            ),
                          ),
                        ),
                        if (!notification.isRead)
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: color,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.body,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          controller.getNotificationTypeText(notification.category),
                          style: TextStyle(
                            fontSize: 12,
                            color: color,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          _formatDateTime(notification.createdAt),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // عرض تفاصيل الإشعار
  void _showNotificationDetails(FarmNotification notification) {
    final color = controller.getNotificationTypeColor(notification.category);

    Get.dialog(
      AlertDialog(
        title: Row(
          children: [
            Icon(
              controller.getNotificationTypeIcon(notification.category),
              color: color,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                notification.title,
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                notification.body,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Chip(
                    label: Text(
                      controller.getNotificationTypeText(notification.category),
                      style: TextStyle(color: color),
                    ),
                    backgroundColor: color.withOpacity(0.1),
                  ),
                  const Spacer(),
                  Text(
                    _formatDateTime(notification.createdAt),
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            child: const Text('إغلاق'),
            onPressed: () => Get.back(),
          ),
        ],
      ),
    );
  }

  // عرض شاشة الإعدادات
  void _showNotificationSettings() {
    Get.bottomSheet(
      Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Center(
                child: Text(
                  'إعدادات الإشعارات',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'أنواع الإشعارات',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    Obx(() => SwitchListTile(
                      title: const Text('إشعارات الري'),
                      subtitle: const Text('تنبيهات لمواعيد الري القادمة'),
                      secondary: Icon(
                        Icons.water_drop,
                        color: Colors.blue[700],
                      ),
                      value: controller.irrigationNotificationsEnabled.value,
                      onChanged: (value) => controller.updateNotificationSettings(
                        irrigationEnabled: value,
                      ),
                    )),
                    const Divider(height: 1),
                    Obx(() => SwitchListTile(
                      title: const Text('إشعارات التسميد'),
                      subtitle: const Text('تنبيهات لمواعيد التسميد القادمة'),
                      secondary: Icon(
                        Icons.compost,
                        color: Colors.brown[700],
                      ),
                      value: controller.fertilizationNotificationsEnabled.value,
                      onChanged: (value) => controller.updateNotificationSettings(
                        fertilizationEnabled: value,
                      ),
                    )),
                    const Divider(height: 1),
                    Obx(() => SwitchListTile(
                      title: const Text('إشعارات مكافحة الآفات'),
                      subtitle: const Text('تنبيهات لمواعيد مكافحة الآفات'),
                      secondary: Icon(
                        Icons.pest_control,
                        color: Colors.purple[700],
                      ),
                      value: controller.pestControlNotificationsEnabled.value,
                      onChanged: (value) => controller.updateNotificationSettings(
                        pestControlEnabled: value,
                      ),
                    )),
                    const Divider(height: 1),
                    Obx(() => SwitchListTile(
                      title: const Text('إشعارات الحصاد'),
                      subtitle: const Text('تنبيهات لمواعيد الحصاد القادمة'),
                      secondary: Icon(
                        Icons.agriculture,
                        color: Colors.orange[700],
                      ),
                      value: controller.harvestNotificationsEnabled.value,
                      onChanged: (value) => controller.updateNotificationSettings(
                        harvestEnabled: value,
                      ),
                    )),
                    const Divider(height: 1),
                    Obx(() => SwitchListTile(
                      title: const Text('تنبيهات الطقس'),
                      subtitle: const Text('تنبيهات عن تغيرات الطقس الهامة'),
                      secondary: Icon(
                        Icons.wb_sunny,
                        color: Colors.amber[700],
                      ),
                      value: controller.weatherNotificationsEnabled.value,
                      onChanged: (value) => controller.updateNotificationSettings(
                        weatherEnabled: value,
                      ),
                    )),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'قنوات الإشعارات',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    Obx(() => SwitchListTile(
                      title: const Text('إشعارات داخل التطبيق'),
                      subtitle: const Text('عرض الإشعارات داخل التطبيق'),
                      secondary: const Icon(Icons.notifications, color: Colors.blue),
                      value: controller.inAppNotificationsEnabled.value,
                      onChanged: (value) => controller.updateNotificationSettings(
                        inAppEnabled: value,
                      ),
                    )),
                    const Divider(height: 1),
                    Obx(() => SwitchListTile(
                      title: const Text('رسائل SMS'),
                      subtitle: const Text('إرسال إشعارات عبر رسائل نصية'),
                      secondary: const Icon(Icons.sms, color: Colors.green),
                      value: controller.smsNotificationsEnabled.value,
                      onChanged: (value) => controller.updateNotificationSettings(
                        smsEnabled: value,
                      ),
                    )),
                    if (controller.smsNotificationsEnabled.value)
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: TextField(
                          decoration: const InputDecoration(
                            labelText: 'رقم الهاتف',
                            hintText: 'أدخل رقم الهاتف لتلقي الإشعارات',
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.phone,
                          onChanged: (value) => controller.updateNotificationSettings(
                            phone: value,
                          ),
                          controller: TextEditingController(text: controller.phoneNumber.value),
                        ),
                      ),
                    const Divider(height: 1),
                    Obx(() => SwitchListTile(
                      title: const Text('بريد إلكتروني'),
                      subtitle: const Text('إرسال إشعارات عبر البريد الإلكتروني'),
                      secondary: const Icon(Icons.email, color: Colors.red),
                      value: controller.emailNotificationsEnabled.value,
                      onChanged: (value) => controller.updateNotificationSettings(
                        emailEnabled: value,
                      ),
                    )),
                    if (controller.emailNotificationsEnabled.value)
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: TextField(
                          decoration: const InputDecoration(
                            labelText: 'البريد الإلكتروني',
                            hintText: 'أدخل البريد الإلكتروني لتلقي الإشعارات',
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.emailAddress,
                          onChanged: (value) => controller.updateNotificationSettings(
                            emailAddress: value,
                          ),
                          controller: TextEditingController(text: controller.email.value),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: ElevatedButton(
                  child: const Text('حفظ الإعدادات'),
                  onPressed: () => Get.back(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // تنسيق التاريخ
  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays == 0) {
      return 'اليوم ${DateFormat('HH:mm').format(dateTime)}';
    } else if (difference.inDays == 1) {
      return 'أمس ${DateFormat('HH:mm').format(dateTime)}';
    } else if (difference.inDays < 7) {
      return 'منذ ${difference.inDays} أيام';
    } else {
      return DateFormat('yyyy/MM/dd HH:mm').format(dateTime);
    }
  }
} 