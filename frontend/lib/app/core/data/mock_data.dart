// نماذج البيانات الوهمية لاستخدامها في التطبيق

// أنواع الأنشطة الزراعية
enum ActivityType { irrigation, fertilization, pestControl, other }

// أنواع المهام المجدولة
enum ScheduleType { irrigation, fertilization, harvest, other }

// أنواع المنتجات
enum ProductType { dates, wheat, vegetables, fruits, fodder, olives, other }

// حالة المنتج
enum ProductStatus { available, sold, reserved }

// نشاط زراعي
class FarmActivity {
  final String id;
  final String farmId;
  final ActivityType type;
  final DateTime date;
  final String notes;
  
  FarmActivity({
    required this.id,
    required this.farmId,
    required this.type,
    required this.date,
    this.notes = '',
  });
}

// مهمة مجدولة
class FarmSchedule {
  final String id;
  final String farmId;
  final ScheduleType type;
  final DateTime scheduledDate;
  final bool completed;
  
  FarmSchedule({
    required this.id,
    required this.farmId,
    required this.type,
    required this.scheduledDate,
    this.completed = false,
  });
}

// منتج


// بيانات وهمية للمزارعين
class MockData {
  // أنشطة المزرعة الوهمية
  static List<FarmActivity> getFarmActivities(String farmId) {
    return [
      FarmActivity(
        id: '1',
        farmId: farmId,
        type: ActivityType.irrigation,
        date: DateTime.now().subtract(const Duration(days: 5)),
        notes: 'تم ري المزرعة بكمية كافية',
      ),
      FarmActivity(
        id: '2',
        farmId: farmId,
        type: ActivityType.fertilization,
        date: DateTime.now().subtract(const Duration(days: 10)),
        notes: 'تم استخدام السماد العضوي',
      ),
      FarmActivity(
        id: '3',
        farmId: farmId,
        type: ActivityType.pestControl,
        date: DateTime.now().subtract(const Duration(days: 15)),
        notes: 'تم مكافحة الآفات بنجاح',
      ),
    ];
  }

  // المهام المجدولة للمزرعة
  static List<FarmSchedule> getFarmSchedules(String farmId) {
    return [
      FarmSchedule(
        id: '1',
        farmId: farmId,
        type: ScheduleType.irrigation,
        scheduledDate: DateTime.now().add(const Duration(days: 2)),
      ),
      FarmSchedule(
        id: '2',
        farmId: farmId,
        type: ScheduleType.fertilization,
        scheduledDate: DateTime.now().add(const Duration(days: 5)),
      ),
      FarmSchedule(
        id: '3',
        farmId: farmId,
        type: ScheduleType.harvest,
        scheduledDate: DateTime.now().add(const Duration(days: 25)),
      ),
    ];
  }





}