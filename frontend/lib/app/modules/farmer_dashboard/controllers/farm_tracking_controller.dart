import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agriculture_application/app/core/data/mock_data.dart';

class FarmTrackingController extends GetxController {
  // الحقول المختارة
  final RxString selectedFarm = ''.obs;
  
  // بيانات وهمية
  final RxList<Map<String, dynamic>> farms = <Map<String, dynamic>>[].obs;
  final RxList<FarmActivity> activities = <FarmActivity>[].obs;
  final RxList<FarmSchedule> schedules = <FarmSchedule>[].obs;
  
  // متحكمات النماذج
  final activityNoteController = TextEditingController();
  final newFarmHarvestController = TextEditingController();
  final RxString selectedActivityType = ActivityType.irrigation.toString().obs;
  
  @override
  void onInit() {
    super.onInit();
    // تهيئة البيانات
    loadFarms();
  }
  
  @override
  void onClose() {
    activityNoteController.dispose();
    newFarmHarvestController.dispose();
    super.onClose();
  }
  
  // تحميل المزارع
  void loadFarms() {
    // هنا تُستخدم البيانات الوهمية
    farms.assignAll([
      {
        "id": "1",
        "name": "مزرعة النخيل",
        "type": "تمور",
        "date": "15/03/2023",
        "status": "مثمرة",
        "progress": 0.65, // نسبة التقدم في دورة النمو
      },
      {
        "id": "2",
        "name": "حقل القمح",
        "type": "قمح",
        "date": "01/02/2023",
        "status": "في النمو",
        "progress": 0.45,
      },
      {
        "id": "3",
        "name": "حديقة الخضروات",
        "type": "خضروات",
        "date": "10/04/2023",
        "status": "مبكرة",
        "progress": 0.25,
      },
    ]);
  }
  
  // تحديد المزرعة المختارة وتحميل بياناتها
  void selectFarm(String farmId) {
    selectedFarm.value = farmId;
    loadFarmActivities(farmId);
    loadFarmSchedules(farmId);
  }
  
  // تحميل أنشطة المزرعة
  void loadFarmActivities(String farmId) {
    activities.assignAll(MockData.getFarmActivities(farmId));
  }
  
  // تحميل مهام المزرعة المجدولة
  void loadFarmSchedules(String farmId) {
    schedules.assignAll(MockData.getFarmSchedules(farmId));
  }
  
  // إضافة نشاط جديد للمزرعة
  void addFarmActivity(ActivityType type, String note) {
    if (selectedFarm.isEmpty) return;
    
    final newActivity = FarmActivity(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      farmId: selectedFarm.value,
      type: type,
      date: DateTime.now(),
      notes: note,
    );
    
    activities.insert(0, newActivity);
    activityNoteController.clear();
    
    // إظهار رسالة نجاح
    Get.snackbar(
      'نجاح',
      'تمت إضافة النشاط بنجاح',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green[100],
      colorText: Colors.green[800],
    );
  }
  
  // تحويل المزرعة إلى منتج بعد الحصاد
  void harvestFarm(String farmId, double quantity) {
    if (farmId.isEmpty) return;
    
    // هنا سيتم إنشاء منتج جديد وإضافته إلى قائمة المنتجات
    // في التطبيق الحقيقي، سيتم إرسال هذه البيانات إلى الخادم
    
    Get.snackbar(
      'نجاح',
      'تم تسجيل الحصاد وإضافة المنتج بنجاح',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green[100],
      colorText: Colors.green[800],
    );
    
    // إعادة تعيين الحقول
    newFarmHarvestController.clear();
  }
  
  // الحصول على المزرعة حسب المعرف
  Map<String, dynamic>? getFarmById(String farmId) {
    try {
      return farms.firstWhere((farm) => farm['id'] == farmId);
    } catch (e) {
      return null;
    }
  }
  
  // الحصول على أيام الري المتبقية
  int getRemainingIrrigationDays() {
    try {
      final irrigationSchedule = schedules.firstWhere(
        (schedule) => schedule.type == ScheduleType.irrigation && !schedule.completed
      );
      return irrigationSchedule.scheduledDate.difference(DateTime.now()).inDays;
    } catch (e) {
      return 7; // قيمة افتراضية
    }
  }
  
  // الحصول على أيام التسميد المتبقية
  int getRemainingFertilizationDays() {
    try {
      final fertilizationSchedule = schedules.firstWhere(
        (schedule) => schedule.type == ScheduleType.fertilization && !schedule.completed
      );
      return fertilizationSchedule.scheduledDate.difference(DateTime.now()).inDays;
    } catch (e) {
      return 14; // قيمة افتراضية
    }
  }
  
  // الحصول على تاريخ الحصاد المتوقع
  DateTime getExpectedHarvestDate() {
    try {
      final harvestSchedule = schedules.firstWhere(
        (schedule) => schedule.type == ScheduleType.harvest && !schedule.completed
      );
      return harvestSchedule.scheduledDate;
    } catch (e) {
      // قيمة افتراضية: بعد شهر من الآن
      return DateTime.now().add(const Duration(days: 30));
    }
  }
  
  // تحويل نوع النشاط إلى نص مقروء
  String getActivityTypeText(ActivityType type) {
    switch (type) {
      case ActivityType.irrigation:
        return 'ري';
      case ActivityType.fertilization:
        return 'تسميد';
      case ActivityType.pestControl:
        return 'مكافحة آفات';
      case ActivityType.other:
        return 'آخر';
      default:
        return 'غير معروف';
    }
  }
  
  // تحويل نوع المهمة إلى نص مقروء
  String getScheduleTypeText(ScheduleType type) {
    switch (type) {
      case ScheduleType.irrigation:
        return 'ري';
      case ScheduleType.fertilization:
        return 'تسميد';
      case ScheduleType.harvest:
        return 'حصاد';
      case ScheduleType.other:
        return 'آخر';
      default:
        return 'غير معروف';
    }
  }
} 