import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../services/api_service.dart';

class OrderTrackingController extends GetxController {
  final ApiService _apiService = Get.find<ApiService>();
  final String baseUrl = 'http://192.168.1.105:9999';

  // متغيرات القائمة والفلاتر
  RxList<dynamic> allOrders = <dynamic>[].obs;
  RxList<dynamic> filteredOrders = <dynamic>[].obs;
  RxString currentFilter = 'الكل'.obs;
  RxBool isLoading = false.obs;
  RxString errorMessage = ''.obs;

  // خيارات الفلترة
  final List<String> filterOptions = [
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
  // إضافة دوال حساب الإحصائيات
  int get totalOrders => allOrders.length;
  int get completedOrders => allOrders.where((o) => o['status'] == 'completed').length;
  int get pendingOrders => allOrders.where((o) => o['status'] == 'pending').length;
  int get canceledOrders => allOrders.where((o) => o['status'] == 'canceled').length;

  var reportType = '';
  var reportDetails = '';


  // Example: List to hold orders being tracked (replace with actual data model)

  final count = 0.obs;
  @override
  void onInit() {
    super.onInit();
    fetchOrders();
  }

  // جلب آخر 3 طلبات (للعرض في الصفحة الرئيسية)
  List<Map<String, dynamic>> get recentOrders {
    return allOrders.take(3).map((order) {
      return {
        'id': order['id'],
        'date': _formatDate(order['order_date']),
        'products': order['products'].length,
        'total': order['total_price'],
        'status': order['status'],
        'full_data': order, // حفظ بيانات الطلب الكاملة
      };
    }).toList();
  }

  // دالة جلب الطلبات من API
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

  // دالة لعرض تفاصيل الطلب
  void showOrderDetails(Map<String, dynamic> order) {
    final status = order['status_display'] ?? 'غير معروف';
    final statusColor = _getStatusColor(status);
    final isPending = status == 'قيد التنفيذ';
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
                    Expanded(
                      child: Text(
                        'رقم المزارع',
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

                      // Farmer
                      Expanded(
                        child: Text(
                          product['farmer_phone']?.toString() ?? 'غير متوفر',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),

              // Action Buttons (only for pending orders)
              if (isPending) ...[
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildDialogActionButton(
                      Icons.check_circle_outline,
                      'تأكيد',
                      Colors.green,
                      onPressed: () {
                        Get.back();
                        showConfirmationDialog(orderId, true);
                      },
                    ),
                    _buildDialogActionButton(
                      Icons.cancel_outlined,
                      'إلغاء',
                      Colors.red,
                      onPressed: () {
                        Get.back();
                        showConfirmationDialog(orderId, false);
                      },
                    ),
                    _buildDialogActionButton(
                      Icons.report_problem_outlined,
                      'مشكلة',
                      Colors.orange,
                      onPressed: () {
                        Get.back(); // إغلاق الدايلوج الحالي إذا كان مفتوحاً
                        showReportDialog(orderId); // استدعاء مودال الإبلاغ
                      },
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // دالة لتأكيد استلام الطلب
  Future<void> confirmOrder(String orderId) async {
    try {
      final response = await _apiService.post('orders/confirm/', {'order_id': orderId});

      if (response.statusCode == 200) {
        Get.back();
        Get.snackbar(
          '✅ تم بنجاح',
          'تم تأكيد استلام الطلب #$orderId وتحديث الحسابات بنجاح',
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
        await fetchOrders();
      } else {
        final errorMsg = response.data['message'] ?? 'فشل في تأكيد الطلب';
        throw _mapErrorMessages(errorMsg);
      }
    } catch (e) {
      Get.back();
      Get.snackbar(
        '❌ خطأ في التأكيد',
        e.toString(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    }
  }

  // دالة لإلغاء الطلب
  Future<void> cancelOrder(String orderId) async {
    try {
      // إظهار تحميل
      Get.dialog(
        const Center(child: CircularProgressIndicator()),
        barrierDismissible: false,
      );

      final response = await _apiService.dio.post(
        'orders/cancel/',
        data: {'order_id': orderId},
      );

      if (response.statusCode == 200) {
        Get.back(); // إغلاق dialog التحميل
        Get.snackbar(
          '✅ تم الإلغاء',
          response.data['message'] ?? 'تم إلغاء الطلب #$orderId بنجاح',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green[100],
          colorText: Colors.green[800],
          duration: const Duration(seconds: 3),
        );
        await fetchOrders(); // تحديث قائمة الطلبات
      } else if (response.statusCode == 400) {
        // حالة وجود أخطاء في التحقق من الصحة
        final errorData = response.data as Map<String, dynamic>;
        final errorMessage = errorData['message'] ?? 'حدث خطأ أثناء إلغاء الطلب';

        Get.snackbar(
          '❌ خطأ',
          errorMessage.toString(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red[100],
          colorText: Colors.red[800],
          duration: const Duration(seconds: 5),
        );
      } else {
        throw Exception('فشل في إلغاء الطلب: ${response.statusCode}');
      }
    } on DioException catch (e) {
      Get.back(); // إغلاق مؤشر التحميل في حالة الخطأ

      if (e.response?.statusCode == 400) {
        // حالة وجود أخطاء في التحقق من الصحة عبر DioException
        final errorData = e.response?.data as Map<String, dynamic>;
        final errorMessage = errorData['message'] ?? 'حدث خطأ أثناء إلغاء الطلب';

        Get.snackbar(
          '❌ خطأ',
          errorMessage.toString(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red[100],
          colorText: Colors.red[800],
          duration: const Duration(seconds: 5),
        );
      } 
    } catch (e) {
      Get.back(); // إغلاق مؤشر التحميل في حالة الخطأ
      Get.snackbar(
        '❌ خطأ',
        'حدث خطأ غير متوقع أثناء إلغاء الطلب: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  // دالة لعرض تأكيد الإجراء
  void showConfirmationDialog(String orderId, bool isConfirm) {
    final title = isConfirm
        ? 'تأكيد استلام الطلب #$orderId'
        : 'تأكيد إلغاء الطلب #$orderId';

    final content = isConfirm
        ? 'بعد التأكيد، سيتم:\n'
        '1. إضافة المنتجات لمخزونك\n'
        '2. تحويل المبلغ للمزارع\n'
        '3. تغيير حالة الطلب إلى "مكتمل"'
        : 'بعد الإلغاء، سيتم:\n'
        '1. إعادة المنتجات للمزارع\n'
        '2. استرجاع المبلغ لحسابك\n'
        '3. تغيير حالة الطلب إلى "ملغي"\n\n'
        'ملاحظة: لا يمكن الإلغاء بعد 8 ساعات من الطلب';

    Get.dialog(
      AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            child: const Text('تراجع', style: TextStyle(color: Colors.grey)),
            onPressed: () => Get.back(),
          ),
          TextButton(
            child: Text(
              isConfirm ? 'تأكيد الاستلام' : 'تأكيد الإلغاء',
              style: TextStyle(color: isConfirm ? Colors.green : Colors.red),
            ),
            onPressed: () async {
              Get.back();
              final confirm = await Get.dialog(
                AlertDialog(
                  title: Text('${isConfirm ? 'تأكيد' : 'إلغاء'} نهائي؟'),
                  content: Text('هل أنت متأكد من أنك تريد ${isConfirm ? 'تأكيد' : 'إلغاء'} هذا الطلب؟'),
                  actions: [
                    TextButton(
                      child: const Text('لا'),
                      onPressed: () => Get.back(result: false),
                    ),
                    TextButton(
                      child: const Text('نعم', style: TextStyle(color: Colors.red)),
                      onPressed: () => Get.back(result: true),
                    ),
                  ],
                ),
              );

              if (confirm == true) {
                if (isConfirm) {
                  await confirmOrder(orderId);
                } else {
                  await cancelOrder(orderId);
                }
              }
            },
          ),
        ],
      ),
      barrierDismissible: false,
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

// Helper Widget for Detail Items in Dialog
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

// Helper Widget for Action Buttons in Dialog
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

  // دالة ترتيب الطلبات حسب التاريخ (الأحدث أولاً)
  void _sortOrdersByDate() {
    allOrders.sort((a, b) =>
        DateTime.parse(b['order_date']).compareTo(DateTime.parse(a['order_date']))
    );
  }

  // دالة تطبيق الفلتر المحدد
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

  Color _getStatusColor(String status) {
    switch (status) {
      case 'قيد التنفيذ': return Colors.orange;
      case 'مكتمل': return Colors.green;
      case 'ملغي': return Colors.red;
      default: return Colors.grey;
    }
  }

  String _mapErrorMessages(String error) {
    const errorMessages = {
      'Order not found': 'الطلب غير موجود أو قد تم إلغاؤه مسبقاً',
      'Cannot cancel after 8 hours': 'لا يمكن الإلغاء بعد مرور 8 ساعات على الطلب',
      'Order already completed': 'لا يمكن تعديل طلب مكتمل',
      'Insufficient balance': 'رصيد غير كافي لإتمام العملية',
      'User account not found': 'حساب المستخدم غير موجود',
    };

    return errorMessages[error] ?? error;
  }

  @override
  void onReady() {
    super.onReady();
  }

  @override
  void onClose() {
    super.onClose();
  }

  void increment() => count.value++;

  // Method to refresh order statuses

}
