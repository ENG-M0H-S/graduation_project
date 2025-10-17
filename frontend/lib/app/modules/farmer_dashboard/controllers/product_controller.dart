import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agriculture_application/app/core/data/mock_data.dart';
import 'package:intl/intl.dart';

import '../../../services/api_service.dart';

class ProductController extends GetxController {

  final ApiService _apiService = Get.find<ApiService>();
  final String baseUrl = 'http://192.168.1.105:9999';

  // متغيرات لتحميل البيانات
  var isLoading = true.obs;
  var farmerId = 0.obs;
  var farmerName = ''.obs;
  var productsCount = 0.obs;
  var availableProductsCount = 0.obs;

  // تصنيف المنتجات حسب الفئة
  var allProducts = <Map<String, dynamic>>[].obs;
  var fruits = <Map<String, dynamic>>[].obs;
  var vegetables = <Map<String, dynamic>>[].obs;
  var grains = <Map<String, dynamic>>[].obs;
  var herbs = <Map<String, dynamic>>[].obs;

  // خيارات الفلترة
  final filterOptions = ['الكل', 'فواكه', 'خضار', 'حبوب', 'أعشاب'].obs;
  final filterType = 'الكل'.obs;

  // متغيرات القائمة والفلاتر
  RxList<dynamic> allOrders = <dynamic>[].obs;
  RxList<dynamic> filteredOrders = <dynamic>[].obs;
  RxString currentFilter = 'الكل'.obs;
  RxString errorMessage = ''.obs;

  // خيارات الفلترة
  final List<String> orderfilterOptions = [
    'الكل',
    'قيد التنفيذ',
    'مكتمل',
    'ملغى'
  ];

  // خيارات الوحدات مع الترجمة
  final Map<String, String> unitTranslations = {
    'kg': 'كيلو',
    'box': 'سلة',
    'bundle': 'ربطة',
    'cup': 'قدح',
    'bag': 'كيس',
  };

// دالة تحويل الوحدة
  String translateUnit(String unit) {
    return unitTranslations[unit.toLowerCase()] ?? unit;
  }

  var reportType = '';
  var reportDetails = '';


  // Example: List to hold orders being tracked (replace with actual data model)

  final count = 0.obs;

  @override
  void onInit() {
    super.onInit();
    fetchFarmerProducts();
    fetchOrders();
  }

  // دالة الحصول على المنتجات المفلترة
  List<Map<String, dynamic>> getFilteredProducts() {
    switch (filterType.value) {
      case 'فواكه':
        return fruits.toList();
      case 'خضار':
        return vegetables.toList();
      case 'حبوب':
        return grains.toList();
      case 'أعشاب':
        return herbs.toList();
      default:
        return allProducts.toList();
    }
  }

  // دالة تعيين الفلتر
  void setFilter(String category) {
    filterType.value = category;
  }

  // دالة للحصول على أيقونة الفئة
  IconData getFilterIcon(String category) {
    switch (category) {
      case 'فواكه':
        return Icons.apple;
      case 'خضار':
        return Icons.eco;
      case 'حبوب':
        return Icons.grain;
      case 'أعشاب':
        return Icons.grass;
      default:
        return Icons.all_inbox;
    }
  }

  // دالة للحصول على أيقونة نوع المنتج
  IconData getProductTypeIcon(int? categoryId) {
    switch (categoryId) {
      case 1: // فواكه
        return Icons.apple;
      case 2: // خضار
        return Icons.eco;
      case 3: // حبوب
        return Icons.grain;
      case 4: // أعشاب
        return Icons.grass;
      default:
        return Icons.category;
    }
  }

  // دالة للحصول على لون نوع المنتج
  Color getProductTypeColor(int? categoryId) {
    switch (categoryId) {
      case 1: // فواكه
        return Colors.red;
      case 2: // خضار
        return Colors.green;
      case 3: // حبوب
        return Colors.amber;
      case 4: // أعشاب
        return Colors.lightGreen;
      default:
        return Colors.grey;
    }
  }

  // دالة لجلب وتصنيف المنتجات
  Future<void> fetchFarmerProducts() async {
    try {
      isLoading.value = true;

      // جلب البيانات من API
      final response = await _apiService.get('farmer/products/');
      final data = response.data as Map<String, dynamic>;

      // تحديث بيانات المزارع
      farmerId.value = data['farmer_id'] ?? 0;
      farmerName.value = data['farmer_name'] ?? '';
      productsCount.value = data['count'] ?? 0;
      availableProductsCount.value = data['available_products'] ?? 0;

      // تصنيف المنتجات حسب الفئة
      final List<dynamic> products = data['products'] ?? [];

      // تصفية وتصنيف المنتجات
      final List<Map<String, dynamic>> allProductsList = [];
      final List<Map<String, dynamic>> fruitsList = [];
      final List<Map<String, dynamic>> vegetablesList = [];
      final List<Map<String, dynamic>> grainsList = [];
      final List<Map<String, dynamic>> herbsList = [];

      for (var product in products) {
        if (product is Map<String, dynamic>) {
          // معالجة عنوان الصورة إذا لزم الأمر
          if (product['image'] != null) {
            product['image'] = _formatImageUrl(product['image']);
          }

          // إضافة المنتج للقائمة العامة
          allProductsList.add(product);

          // تصنيف المنتج حسب الفئة
          final categoryId = product['category_id'] ?? 0;
          switch (categoryId) {
            case 1: // فواكه
              fruitsList.add(product);
              break;
            case 2: // خضار
              vegetablesList.add(product);
              break;
            case 3: // حبوب
              grainsList.add(product);
              break;
            case 4: // أعشاب
              herbsList.add(product);
              break;
            default:
              allProductsList.add(product);
          }
        }
      }

      // تحديث القوائم المرصودة
      allProducts.assignAll(allProductsList);
      fruits.assignAll(fruitsList);
      vegetables.assignAll(vegetablesList);
      grains.assignAll(grainsList);
      herbs.assignAll(herbsList);

    } catch (e) {
      Get.snackbar('خطأ', 'فشل في جلب بيانات المنتجات');
      print('Error fetching farmer products: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // دالة مساعدة لمعالجة عنوان الصورة
  String _formatImageUrl(String imagePath) {
    if (imagePath.startsWith('http')) {
      return imagePath;
    }

    // إزالة أي شرطة مائلة زائدة في البداية
    final cleanedPath = imagePath.startsWith('/')
        ? imagePath.substring(1)
        : imagePath;

    final fullUrl = '$baseUrl/$cleanedPath';
    print('Formatted Image URL: $fullUrl'); // أضف هذا السطر للتصحيح
    return fullUrl;
  }



  // دالة جلب الطلبات من API للمزارع
  Future<void> fetchOrders() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final response = await _apiService.get('orders/');
      final data = response.data as List<dynamic>;

      allOrders.assignAll(data);
      _sortOrdersByDate();
      applyFilter(currentFilter.value);

    } catch (e) {
      errorMessage.value = 'فشل في جلب الطلبات: ${e.toString()}';
      Get.snackbar('خطأ', errorMessage.value);
    } finally {
      isLoading.value = false;
    }
  }

  void applyFilter(String filterType) {
    currentFilter.value = filterType;

    if (filterType == 'الكل') {
      filteredOrders.assignAll(allOrders);
      return;
    }

    // تحويل الفلتر المختار إلى القيمة المقابلة في API
    String statusValue;
    switch (filterType) {
      case 'قيد التنفيذ':
        statusValue = 'pending';
        break;
      case 'مكتمل':
        statusValue = 'completed';
        break;
      case 'ملغى':
        statusValue = 'canceled';
        break;
      default:
        statusValue = '';
    }

    filteredOrders.assignAll(
        allOrders.where((order) => order['status'] == statusValue).toList()
    );
  }



// دالة لعرض تفاصيل الطلب للمزارع
  void showOrderDetails(Map<String, dynamic> order) {
    final status = order['status_display'] ?? 'غير معروف';
    final statusColor = _getStatusColor(status);
    final orderId = order['id'].toString();

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'تفاصيل الطلب #$orderId',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Get.back(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Order Summary
              _buildDetailItemDialog('تاريخ الطلب:', _formatDate(order['order_date'])),
              _buildDetailItemDialog('حالة الطلب:', status, valueColor: statusColor),
              _buildDetailItemDialog('المجموع:', '${order['total_price']} ريال'),
              _buildDetailItemDialog('اسم العميل:', order['customer_name'] ?? 'غير معروف'),

              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),

              // Products Section
              const Text(
                'المنتجات',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(height: 8),

              // Products Table Header
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(
                        'المنتج',
                        style: TextStyle(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'الكمية',
                        style: TextStyle(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'السعر',
                        style: TextStyle(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Products List
              ...order['products'].map<Widget>((product) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[200]!),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      // Product Image and Name
                      Expanded(
                        flex: 2,
                        child: Row(
                          children: [
                            Expanded(
                              child: Center(
                                child: Text(
                                  product['product_name'] ?? 'غير معروف',
                                  style: const TextStyle(fontWeight: FontWeight.w500),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Quantity
                      Expanded(
                        child: Text(
                          '${product['quantity']} ${translateUnit(product['unit'])}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),

                      // Price
                      Expanded(
                        child: Text(
                          '${product['unit_price']} ريال',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),

              // زر الإبلاغ فقط للمزارع
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),
              Center(
                child: _buildDialogActionButton(
                  Icons.report_problem_outlined,
                  'الإبلاغ عن مشكلة',
                  Colors.orange,
                  onPressed: () {
                    Get.back(); // إغلاق الدايلوج الحالي
                    showReportDialog(orderId); // استدعاء مودال الإبلاغ
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(String? dateTimeString) {
    if (dateTimeString == null) return 'N/A';
    try {
      final dateTime = DateTime.parse(dateTimeString);
      // Use a format that includes date and time
      return DateFormat('yyyy/MM/dd hh:mm a').format(dateTime);
    } catch (e) {
      // Fallback if parsing fails
      return dateTimeString;
    }
  }

  Widget _buildDetailItemDialog(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                color: valueColor ?? Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDialogActionButton(IconData icon, String text, Color color, {VoidCallback? onPressed}) {
    return ElevatedButton.icon(
      icon: Icon(icon, color: Colors.white),
      label: Text(text, style: const TextStyle(color: Colors.white)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      onPressed: onPressed,
    );
  }

  // دالة لعرض مودل الابلاغ
  void showReportDialog(String orderId) {
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        insetPadding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with Title
                Row(
                  children: [
                    const Icon(Icons.report_problem, color: Colors.orange, size: 24),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'الإبلاغ عن مشكلة - #$orderId',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Get.back(),
                    ),
                  ],
                ),
                const Divider(height: 24, thickness: 1),

                // Form Content
                Form(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Problem Type Dropdown
                      const Text(
                        'نوع المشكلة',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          hint: const Text('اختر نوع المشكلة'),
                          value: reportType.isEmpty ? null : reportType,
                          items: const [
                            DropdownMenuItem(
                              value: 'Quality',
                              child: Text('مشكلة في الجودة'),
                            ),
                            DropdownMenuItem(
                              value: 'Quantity',
                              child: Text('مشكلة في الكمية'),
                            ),
                            DropdownMenuItem(
                              value: 'Financial',
                              child: Text('مشكلة مالية'),
                            ),
                            DropdownMenuItem(
                              value: 'other',
                              child: Text('أخرى'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              reportType = value;
                            }
                          },
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Problem Details
                      const Text(
                        'تفاصيل المشكلة',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: 'وصف المشكلة...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                          contentPadding: const EdgeInsets.all(12),
                        ),
                        onChanged: (value) => reportDetails = value,
                        validator: (value) => value!.isEmpty ? 'أدخل التفاصيل' : null,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () => Get.back(),
                        child: const Text('إلغاء'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () {
                          if (reportType.isEmpty || reportDetails.isEmpty) {
                            Get.snackbar(
                              'تنبيه',
                              'يرجى تعبئة جميع الحقول',
                              snackPosition: SnackPosition.BOTTOM,
                              backgroundColor: Colors.orange.shade100,
                              colorText: Colors.orange.shade800,
                            );
                            return;
                          }
                          submitOrderReport(orderId);
                        },
                        child: const Text(
                          'إرسال البلاغ',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      barrierDismissible: true,
    );
  }

  void _sortOrdersByDate() {
    allOrders.sort((a, b) =>
        DateTime.parse(b['order_date']).compareTo(DateTime.parse(a['order_date']))
    );
  }

  Future<void> submitOrderReport(String orderId) async {
    try {
      // إظهار تحميل
      Get.dialog(
        const Center(child: CircularProgressIndicator()),
        barrierDismissible: false,
      );

      final response = await _apiService.dio.post(
        'orders/$orderId/report/',
        data: {
          'report_type': reportType,
          'details': reportDetails,
        },
      );

      if (response.statusCode == 201) {
        Get.back(); // إغلاق dialog التحميل
        Get.back(); // إغلاق مودال الإبلاغ
        Get.snackbar(
          '✅ تم الإرسال',
          response.data['message'] ?? 'تم إرسال البلاغ بنجاح',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green[100],
          colorText: Colors.green[800],
          duration: const Duration(seconds: 3),
        );
      } else {
        throw Exception('فشل في إرسال البلاغ: ${response.statusCode}');
      }
    } on DioException catch (e) {
      Get.back(); // إغلاق مؤشر التحميل في حالة الخطأ

      if (e.response?.statusCode == 400) {
        Get.snackbar(
          '❌ خطأ',
          e.response?.data['error'] ?? 'بيانات غير صالحة',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red[100],
          colorText: Colors.red[800],
        );
      } else if (e.response?.statusCode == 403) {
        Get.snackbar(
          '❌ صلاحية مرفوضة',
          e.response?.data['error'] ?? 'ليس لديك صلاحية للإبلاغ عن هذا الطلب',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange[100],
          colorText: Colors.orange[800],
        );
      } else {
        Get.snackbar(
          '❌ خطأ',
          'حدث خطأ أثناء إرسال البلاغ: ${e.message}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.back();
      Get.snackbar(
        '❌ خطأ غير متوقع',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'قيد التنفيذ': return Colors.orange;
      case 'مكتمل': return Colors.green;
      case 'ملغي': return Colors.red;
      default: return Colors.grey;
    }
  }




} 