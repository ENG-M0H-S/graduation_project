import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/farm_tracking_controller.dart';
import 'package:agriculture_application/app/core/data/mock_data.dart';

class FarmDetailView extends GetView<FarmTrackingController> {
  final String farmId;

  const FarmDetailView({
    Key? key,
    required this.farmId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // تحديد المزرعة وتحميل بياناتها
    controller.selectFarm(farmId);

    return Scaffold(
      appBar: AppBar(
        title: Obx(() {
          final farm = controller.getFarmById(farmId);
          return Text(farm?['name'] ?? 'تفاصيل المزرعة');
        }),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Obx(() {
          final farm = controller.getFarmById(farmId);
          if (farm == null) {
            return const Center(child: Text('لا توجد بيانات متاحة'));
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildFarmStatusCard(farm, context),
              const SizedBox(height: 20),
              _buildActivityLogSection(context),
              const SizedBox(height: 20),
              _buildAddActivitySection(context),
              const SizedBox(height: 20),
              _buildHarvestSection(context),
            ],
          );
        }),
      ),
    );
  }

  // بطاقة حالة المزرعة
  Widget _buildFarmStatusCard(Map<String, dynamic> farm, BuildContext context) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.eco, color: Colors.green),
                        const SizedBox(width: 8),
                        Text(
                          farm['type'],
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                        const SizedBox(width: 8),
                        Text(
                          'تاريخ الزراعة: ${farm['date']}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getStatusColor(farm['status']),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'حالة: ${farm['status']}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // شريط التقدم الدائري
            Center(
              child: SizedBox(
                width: 120,
                height: 120,
                child: Stack(
                  children: [
                    CircularProgressIndicator(
                      value: farm['progress'] as double,
                      strokeWidth: 10,
                      backgroundColor: Colors.grey[300],
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.green[700]!),
                    ),
                    Center(
                      child: Text(
                        '${(farm['progress'] * 100).toInt()}%',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // معلومات الجدولة
            Card(
              margin: EdgeInsets.zero,
              color: Colors.grey[100],
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  children: [
                    _buildScheduleItem(
                      'الري القادم:',
                      'بعد ${controller.getRemainingIrrigationDays()} يوم',
                      Icons.water_drop,
                      Colors.blue,
                    ),
                    const SizedBox(height: 10),
                    _buildScheduleItem(
                      'التسميد القادم:',
                      'بعد ${controller.getRemainingFertilizationDays()} يوم',
                      Icons.compost,
                      Colors.brown,
                    ),
                    const SizedBox(height: 10),
                    _buildScheduleItem(
                      'الحصاد المتوقع:',
                      DateFormat('dd/MM/yyyy').format(controller.getExpectedHarvestDate()),
                      Icons.calendar_month,
                      Colors.orange,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // عنصر جدولة
  Widget _buildScheduleItem(String title, String value, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            color: Colors.grey[700],
          ),
        ),
      ],
    );
  }

  // قسم سجل الأنشطة
  Widget _buildActivityLogSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.green[700],
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Row(
            children: [
              Icon(Icons.history, color: Colors.white),
              SizedBox(width: 8),
              Text(
                'سجل العمليات الزراعية',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        controller.activities.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('لا توجد أنشطة مسجلة'),
                ),
              )
            : Column(
                children: controller.activities.map((activity) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: _getActivityColor(activity.type),
                        child: _getActivityIcon(activity.type),
                      ),
                      title: Text(controller.getActivityTypeText(activity.type)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(DateFormat('dd/MM/yyyy').format(activity.date)),
                          if (activity.notes.isNotEmpty)
                            Text(
                              activity.notes,
                              style: const TextStyle(fontStyle: FontStyle.italic),
                            ),
                        ],
                      ),
                      isThreeLine: activity.notes.isNotEmpty,
                    ),
                  );
                }).toList(),
              ),
      ],
    );
  }

  // قسم إضافة نشاط
  Widget _buildAddActivitySection(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'إضافة نشاط جديد',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'نوع النشاط',
                border: OutlineInputBorder(),
              ),
              value: ActivityType.irrigation.toString(),
              items: [
                DropdownMenuItem(
                  value: ActivityType.irrigation.toString(),
                  child: const Text('ري'),
                ),
                DropdownMenuItem(
                  value: ActivityType.fertilization.toString(),
                  child: const Text('تسميد'),
                ),
                DropdownMenuItem(
                  value: ActivityType.pestControl.toString(),
                  child: const Text('مكافحة آفات'),
                ),
                DropdownMenuItem(
                  value: ActivityType.other.toString(),
                  child: const Text('آخر'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  controller.selectedActivityType.value = value;
                }
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller.activityNoteController,
              decoration: const InputDecoration(
                labelText: 'ملاحظات',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  final activityTypeString = controller.selectedActivityType.value;
                  ActivityType activityType;

                  if (activityTypeString == ActivityType.irrigation.toString()) {
                    activityType = ActivityType.irrigation;
                  } else if (activityTypeString == ActivityType.fertilization.toString()) {
                    activityType = ActivityType.fertilization;
                  } else if (activityTypeString == ActivityType.pestControl.toString()) {
                    activityType = ActivityType.pestControl;
                  } else {
                    activityType = ActivityType.other;
                  }

                  controller.addFarmActivity(
                    activityType,
                    controller.activityNoteController.text,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[700],
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('إضافة النشاط'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // قسم حصاد المزرعة
  Widget _buildHarvestSection(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.agriculture, color: Colors.orange),
                SizedBox(width: 8),
                Text(
                  'تسجيل حصاد',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller.newFarmHarvestController,
              decoration: const InputDecoration(
                labelText: 'الكمية المحصودة (كجم)',
                border: OutlineInputBorder(),
                suffixText: 'كجم',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  final harvestText = controller.newFarmHarvestController.text;
                  if (harvestText.isEmpty) {
                    Get.snackbar(
                      'خطأ',
                      'الرجاء إدخال الكمية المحصودة',
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: Colors.red[100],
                      colorText: Colors.red[800],
                    );
                    return;
                  }

                  try {
                    final quantity = double.parse(harvestText);
                    _showHarvestConfirmationDialog(context, quantity);
                  } catch (e) {
                    Get.snackbar(
                      'خطأ',
                      'الرجاء إدخال رقم صحيح',
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: Colors.red[100],
                      colorText: Colors.red[800],
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('تسجيل الحصاد'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // حوار تأكيد الحصاد
  void _showHarvestConfirmationDialog(BuildContext context, double quantity) {
    Get.dialog(
      AlertDialog(
        title: const Text('تأكيد الحصاد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('هل تريد تأكيد حصاد $quantity كجم؟'),
            const SizedBox(height: 8),
            const Text(
              'سيتم إضافة هذا المنتج إلى قائمة منتجاتك المتاحة.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              controller.harvestFarm(farmId, quantity);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
  }

  // الحصول على لون حالة المزرعة
  Color _getStatusColor(String status) {
    switch (status) {
      case 'مثمرة':
        return Colors.green;
      case 'في النمو':
        return Colors.blue;
      case 'مبكرة':
        return Colors.orange;
      case 'جديدة':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  // الحصول على لون النشاط
  Color _getActivityColor(ActivityType type) {
    switch (type) {
      case ActivityType.irrigation:
        return Colors.blue[100]!;
      case ActivityType.fertilization:
        return Colors.brown[100]!;
      case ActivityType.pestControl:
        return Colors.red[100]!;
      case ActivityType.other:
        return Colors.grey[100]!;
      default:
        return Colors.grey[100]!;
    }
  }

  // الحصول على أيقونة النشاط
  Widget _getActivityIcon(ActivityType type) {
    switch (type) {
      case ActivityType.irrigation:
        return Icon(Icons.water_drop, color: Colors.blue[800]);
      case ActivityType.fertilization:
        return Icon(Icons.compost, color: Colors.brown[800]);
      case ActivityType.pestControl:
        return Icon(Icons.bug_report, color: Colors.red[800]);
      case ActivityType.other:
        return Icon(Icons.more_horiz, color: Colors.grey[800]);
      default:
        return Icon(Icons.more_horiz, color: Colors.grey[800]);
    }
  }
}