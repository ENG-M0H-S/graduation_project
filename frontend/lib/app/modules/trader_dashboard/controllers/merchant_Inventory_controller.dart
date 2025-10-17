import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/models/Inventory_Models.dart';
import '../../../services/api_service.dart';

class MerchantInventoryController extends GetxController {
  final ApiService _apiService = Get.find<ApiService>();


  var isLoading = false.obs;
  var hasError = false.obs;

  final RxList<InventoryCategory> categories = <InventoryCategory>[].obs;
  final RxInt totalItems = 0.obs;
  final RxInt availableItems = 0.obs;
  final RxString filterType = 'الكل'.obs;
  final RxList<String> filterOptions = ['الكل', 'الفواكه', 'الخضروات', 'الحبوب', 'الأعشاب'].obs;
  final RxString searchQuery = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchMerchantInventory();
  }

  Future<void> fetchMerchantInventory() async {
    try {
      isLoading(true);
      hasError(false);
      final response = await _apiService.dio.get('merchant/inventory/');

      if (response.statusCode == 200 && response.data['success'] == true) {
        final data = response.data['data'];
        final loadedCategories = (data['categories'] as List? ?? [])
            .map((cat) => InventoryCategory.fromJson(cat))
            .where((cat) => cat.items.isNotEmpty) // تجاهل الأصناف الفارغة
            .toList();

        categories.assignAll(loadedCategories);
        _calculateStatistics();
      } else {
        hasError(true);
        Get.snackbar('خطأ', 'فشل في جلب البيانات من السيرفر');
      }
    } catch (e) {
      hasError(true);
      Get.snackbar('خطأ', 'حدث خطأ أثناء جلب البيانات: ${e.toString()}');
    } finally {
      isLoading(false);
    }
  }

  void _calculateStatistics() {
    int total = 0;
    int available = 0;

    for (var cat in categories) {
      total += cat.items.length;
      available += cat.items.where(isItemAvailable).length;
    }

    totalItems.value = total;
    availableItems.value = available;
  }

  bool isItemAvailable(MerchantInventoryItem item) {
    if (!item.isActive) return false;

    if (item.expirationDate != null) {
      return !item.expirationDate!.isBefore(DateTime.now());
    }

    return true;
  }

  List<MerchantInventoryItem> getFilteredItems() {
    List<MerchantInventoryItem> allItems = [];

    for (var cat in categories) {
      allItems.addAll(cat.items.where(isItemAvailable));
    }

    // تطبيق فلترة البحث
    if (searchQuery.isNotEmpty) {
      allItems = allItems.where((item) =>
          item.plantName.toLowerCase().contains(searchQuery.toLowerCase())).toList();
    }

    // تطبيق فلترة التصنيف
    if (filterType.value != 'الكل') {
      final categoryMap = {
        'الفواكه': 'fruite',
        'الخضروات': 'vegetable',
        'الحبوب': 'grain',
        'الأعشاب': 'herbs'
      };

      final categoryName = categoryMap[filterType.value];
      if (categoryName != null) {
        allItems = allItems.where((item) => item.categoryName == categoryName).toList();
      }
    }

    return allItems;
  }



  void setFilter(String type) {
    filterType.value = type;
  }

  IconData getCategoryIcon(String categoryName) {
    switch (categoryName) {
      case 'fruite':
      case 'الفواكه':
        return Icons.apple;
      case 'vegetable':
      case 'الخضروات':
        return Icons.eco;
      case 'grain':
      case 'الحبوب':
        return Icons.grain;
      case 'herbs':
      case 'الأعشاب':
        return Icons.grass;
      default: // للكل أو أي حالة أخرى
        return Icons.category;
    }
  }

  Color getCategoryColor(String categoryName) {
    switch (categoryName) {
      case 'fruite':
      case 'الفواكه':
        return Colors.red;
      case 'vegetable':
      case 'الخضروات':
        return Colors.green;
      case 'grain':
      case 'الحبوب':
        return Colors.amber;
      case 'herbs':
      case 'الأعشاب':
        return Colors.lightGreen;
      default: // للكل أو أي حالة أخرى
        return Colors.blue;
    }
  }

  String getCategoryNameAr(String categoryName) {
    switch (categoryName) {
      case 'fruite': return 'الفواكه';
      case 'vegetable': return 'الخضروات';
      case 'grain': return 'الحبوب';
      case 'herbs': return 'الأعشاب';
      default: return categoryName;
    }
  }
}