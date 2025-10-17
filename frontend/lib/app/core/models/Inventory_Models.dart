class MerchantInventoryItem {
  final int id;
  final int plantId;
  final String plantName;
  final String categoryName;
  final String? imageUrl;
  final double quantity;
  final String unit;
  final double unitPrice;
  final DateTime createdAt;
  final DateTime? expirationDate;
  final bool isActive;

  MerchantInventoryItem({
    required this.id,
    required this.plantId,
    required this.plantName,
    required this.categoryName,
    this.imageUrl,
    required this.quantity,
    required this.unit,
    required this.unitPrice,
    required this.createdAt,
    this.expirationDate,
    required this.isActive,
  });

  factory MerchantInventoryItem.fromJson(Map<String, dynamic> json) {
    return MerchantInventoryItem(
      id: json['id'] as int? ?? 0, // معالجة القيم الفارغة
      plantId: json['plant'] as int? ?? 0,
      plantName: json['plant_name'] as String? ?? 'غير معروف',
      categoryName: json['category_name'] as String? ?? 'غير معروف',
      imageUrl: json['image_url'] as String?,
      quantity: double.tryParse(json['quantity']?.toString() ?? '0') ?? 0,
      unit: json['unit'] as String? ?? 'غير معروف',
      unitPrice: double.tryParse(json['unit_price']?.toString() ?? '0') ?? 0,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
      expirationDate: json['expiration_date'] != null
          ? DateTime.tryParse(json['expiration_date'] as String)
          : null,
      isActive: json['is_active'] as bool? ?? false,
    );
  }
}

class InventoryCategory {
  final int id;
  final String nameAr;
  final String nameEn;
  final List<MerchantInventoryItem> items;

  InventoryCategory({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.items,
  });

  factory InventoryCategory.fromJson(Map<String, dynamic> json) {
    return InventoryCategory(
      id: json['category_id'] as int? ?? 0, // تعديل هنا لاستخدام category_id بدلاً من id
      nameAr: json['name_ar'] as String? ?? 'غير معروف',
      nameEn: json['name_en'] as String? ?? 'غير معروف',
      items: (json['inventory'] as List? ?? [])
          .map((item) => MerchantInventoryItem.fromJson(item))
          .toList(),
    );
  }
}