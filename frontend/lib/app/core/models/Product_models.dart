class Product {
  final String id;
  final String name;
  final String imageUrl;
  final double price; // تغيير من dynamic إلى double
  final String unit;
  final double quantity; // تغيير من dynamic إلى double
  final String farmerName;
  final String region;
  final String category;
  final String categoryId;
  final String regionId;
  final DateTime createdAt;
  final String expiryDate;
  final String expiryStatus;

  Product({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.price, // الآن نوعه double
    required this.unit,
    required this.quantity, // الآن نوعه double
    required this.farmerName,
    required this.region,
    required this.category,
    required this.categoryId,
    required this.regionId,
    required this.createdAt,
    required this.expiryDate,
    required this.expiryStatus,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id']?.toString() ?? '0',
      name: json['name']?.toString() ?? 'غير معروف',
      imageUrl: json['image']?.toString() ?? '',
      price: _parseDouble(json['unit_price']), // تحويل مباشر إلى double
      unit: json['unit']?.toString() ?? 'كجم',
      quantity: _parseDouble(json['quantity']), // تحويل مباشر إلى double
      farmerName: json['farmer_name']?.toString() ?? 'غير معروف',
      region: json['farmer_area']?.toString() ?? 'غير محدد',
      category: json['category_name']?.toString() ?? 'غير مصنف',
      regionId: json['farmer_area_id']?.toString() ?? json['farmer_area']?.toString() ?? '0',
      categoryId: json['category_id']?.toString() ?? json['category_name']?.toString() ?? '0',
      createdAt: _parseDateTime(json['created_at'] ?? DateTime.now().toString()),
      expiryDate: json['expiration_date']?.toString() ?? '0000-00-00',
      expiryStatus: json['expiration_status']?.toString() ?? 'غير محدد',
    );
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) {
      return double.tryParse(value) ?? 0.0;
    }
    return 0.0;
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }
}