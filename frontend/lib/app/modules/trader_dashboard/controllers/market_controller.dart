import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/models/Inventory_Models.dart';
import '../../../core/models/Product_models.dart';
import '../../../services/api_service.dart';
import 'package:dio/dio.dart';

class MarketController extends GetxController {

  final ApiService _apiService = Get.find<ApiService>();

  // متغيرات الحالة
  var isLoading = false.obs;
  var products = <Product>[].obs;
  var filteredProducts = <Product>[].obs;

  var searchQuery = ''.obs;
  var sortBy = 'الأحدث'.obs;

  final cart = <Map<String, dynamic>>[].obs;
  // قوائم الفلترة المعدلة
  var categories = <Map<String, dynamic>>[
    {'id': 'all', 'name': 'الكل'},
    {'id': '1', 'name': 'فواكه'},
    {'id': '2', 'name': 'خضروات'},
    {'id': '3', 'name': 'حبوب'},
    {'id': '4', 'name': 'اعشاب'}
  ].obs;

  var regions = <Map<String, dynamic>>[{'id': 'all', 'name': 'الكل'}].obs;

  // تحديد العناصر المختارة
  var selectedCategory = Rx<Map<String, dynamic>>({'id': 'all', 'name': 'الكل'});
  var selectedRegion = Rx<Map<String, dynamic>>({'id': 'all', 'name': 'الكل'});



  @override
  void onInit() {
    super.onInit();
    fetchMarketProducts();

  }

  Future<void> fetchMarketProducts() async {
    try {
      isLoading(true);
      final response = await _apiService.dio.get(
        'market/products/',
        queryParameters: {
          'category': selectedCategory.value['id'] == 'all'
              ? null
              : selectedCategory.value['id'],
          'area': selectedRegion.value['id'] == 'all'
              ? null
              : selectedRegion.value['id'],
          'search': searchQuery.value.isEmpty ? null : searchQuery.value,
        }..removeWhere((k, v) => v == null),
      );

      if (response.statusCode == 200) {
        if (response.data != null &&
            response.data['products'] is List &&
            response.data['filter_options'] is Map) {

          final productsList = response.data['products'] as List;
          products.assignAll(
            productsList.map((json) => Product.fromJson(json))
                .where((product) => !_isProductExpired(product))
                .toList(),
          );

          // تحديث خيارات الفلترة للمناطق
          final filterOptions = response.data['filter_options'] as Map;
          regions.assignAll(
            [{'id': 'all', 'name': 'الكل'}] +
                (filterOptions['areas'] as List? ?? [])
                    .map((area) => {
                  'id': area['id']?.toString() ?? '',
                  'name': area['area_name']?.toString() ?? ''
                })
                    .where((area) => area['id']!.isNotEmpty && area['name']!.isNotEmpty)
                    .toList(),
          );

          // تطبيق الفرز فقط (بدون تصفية إضافية)
          applySorting();
        } else {
          throw Exception('Invalid response format');
        }
      } else {
        throw Exception('Failed to load products: ${response.statusCode}');
      }
    } on DioException catch (e) {
      _handleDioError(e);
    } catch (e) {
      print('General error: $e');
      Get.snackbar(
        'خطأ',
        'حدث خطأ غير متوقع',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading(false);
    }
  }

  bool _isProductExpired(Product product) {
    final expiryDate = DateFormat('yyyy-MM-dd').parse(product.expiryDate);
    return expiryDate.isBefore(DateTime.now());
  }

  void applySorting() {
    var result = List<Product>.from(products);

    // البحث
    if (searchQuery.isNotEmpty) {
      result = result.where((product) =>
      product.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
          product.farmerName.toLowerCase().contains(searchQuery.toLowerCase()))
          .toList();
    }


    // الترتيب
    switch (sortBy.value) {
      case 'الأحدث':
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case 'الأقدم':
        result.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case 'السعر: من الأقل للأعلى':
        result.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'السعر: من الأعلى للأقل':
        result.sort((a, b) => b.price.compareTo(a.price));
        break;
    }

    filteredProducts.assignAll(result);
  }

  Future<void> confirmOrder() async {
    try {
      if (cart.isEmpty) {
        Get.snackbar(
          'خطأ',
          'سلة التسوق فارغة',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange[100],
          colorText: Colors.orange[800],
        );
        return;
      }

      // تحضير بيانات الطلب حسب شكل الـ endpoint
      final orderData = {
        'cart_items': cart.map((item) {
          final product = item['product'] as Product;
          return {
            'product_id': int.tryParse(product.id) ?? 0,
            'quantity': item['quantity'].toString(),
            'unit_price': product.price.toString(),
          };
        }).toList(),
      };

      final response = await _apiService.dio.post(
        'orders/confirm_order/',
        data: orderData,
      );

      if (response.statusCode == 201) {
        Get.snackbar(
          'نجاح',
          'تم تأكيد الطلب بنجاح',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green[100],
          colorText: Colors.green[800],
        );
      } else if (response.statusCode == 400) {
        // حالة وجود أخطاء في التحقق من الصحة
        final errorData = response.data as Map<String, dynamic>;
        final errorMessage = errorData['message'] ?? 'حدث خطأ أثناء تأكيد الطلب';

        Get.snackbar(
          'خطأ',
          errorMessage.toString(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red[100],
          colorText: Colors.red[800],
          duration: Duration(seconds: 5),
        );
      } else {
        throw Exception('Failed to confirm order: ${response.statusCode}');
      }
    } on DioException catch (e) {
      Get.back(); // إغلاق مؤشر التحميل في حالة الخطأ

      if (e.response?.statusCode == 400) {
        // حالة وجود أخطاء في التحقق من الصحة عبر DioException
        final errorData = e.response?.data as Map<String, dynamic>;
        final errorMessage = errorData['message'] ?? 'حدث خطأ أثناء تأكيد الطلب';

        Get.snackbar(
          'خطأ',
          errorMessage.toString(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red[100],
          colorText: Colors.red[800],
          duration: Duration(seconds: 5),
        );
      } else {
        _handleDioError(e);
      }
    } catch (e) {
      Get.back(); // إغلاق مؤشر التحميل في حالة الخطأ
      Get.snackbar(
        'خطأ',
        'حدث خطأ أثناء تأكيد الطلب: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  void addToCart(Product product, double quantity) {
    final existingIndex = cart.indexWhere((item) =>
    (item['product'] as Product).id == product.id);

    if (existingIndex >= 0) {
      cart[existingIndex]['quantity'] += quantity;
      cart.refresh();
    } else {
      cart.add({
        'product': product,
        'quantity': quantity,
      });
    }

    Get.snackbar(
      'تمت الإضافة',
      'تمت إضافة المنتج إلى السلة بنجاح',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green[100],
      colorText: Colors.green[800],
    );
  }

  double safeParseDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  void removeFromCart(int index) {
    cart.removeAt(index);
    Get.snackbar(
      'تم الحذف',
      'تمت إزالة المنتج من السلة',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.orange[100],
      colorText: Colors.orange[800],
    );
  }

  void updateCartItemQuantity(int index, double newQuantity) {
    if (newQuantity > 0) {
      cart[index]['quantity'] = newQuantity;
      cart.refresh();
    } else {
      removeFromCart(index);
    }
  }

  void clearCart() {
    cart.clear();
    Get.snackbar(
      'تم التنظيف',
      'تم تفريغ السلة بنجاح',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.blue[100],
      colorText: Colors.blue[800],
    );
  }

  double get cartTotal {
    return cart.fold(0, (sum, item) {
      final product = item['product'] as Product;
      final quantity = item['quantity'] as double;
      return sum + (product.price * quantity);
    });
  }

  void checkout() {
    confirmOrder();
    cart.clear();

  }


  void _handleDioError(DioException e) {
    String errorMessage = 'حدث خطأ في الاتصال';

    if (e.response != null) {
      errorMessage = e.response?.data['message'] ?? 'خطأ في الخادم';
      print('Error Response Data: ${e.response?.data}');
      print('Error Status Code: ${e.response?.statusCode}');
    } else {
      print('Error Message: ${e.message}');
      print('Error Type: ${e.type}');
    }

    Get.snackbar(
      'خطأ',
      errorMessage,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red,
      colorText: Colors.white,
    );
  }

  Color getProductTypeColor(String type) {
    const colors = {
      'خضروات': Colors.green,
      'فواكه': Colors.red,
      'حبوب': Colors.amber,
      'اعشاب': Colors.lightGreen,
    };
    return colors[type] ?? Colors.blue;
  }

  IconData getProductTypeIcon(String type) {
    const icons = {

      'خضروات': Icons.eco,
      'فواكه': Icons.apple,
      'حبوب': Icons.grass,
      'اعشاب': Icons.local_florist,
    };
    return icons[type] ?? Icons.shopping_basket;
  }

}
