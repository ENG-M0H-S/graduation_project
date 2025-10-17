import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agriculture_application/app/routes/app_pages.dart';
import 'package:image_picker/image_picker.dart';
import '../../../services/api_service.dart';
import 'market_controller.dart';
import 'notifications_controller.dart';
import 'order_tracking_controller.dart';
import 'package:http_parser/http_parser.dart';

class TraderDashboardController extends GetxController {
  final ApiService _apiService = Get.find<ApiService>();
  final String baseUrl = 'http://192.168.1.105:9999';
  final OrderTrackingController Controller = OrderTrackingController();
  final MarketController MController = MarketController();
  final TraderNotificationsController NController = Get.put(TraderNotificationsController());

  // --- User Data ---
  final RxString userName = "".obs;
  final RxString userImage = "".obs;
  final RxString accountNumber = "".obs;
  final RxString balance = "0.00".obs;
  final RxBool balanceVisible = false.obs;

  // --- Wallet Data ---
  final RxDouble totalDeposit = 0.0.obs;
  final RxDouble totalWithdraw = 0.0.obs;
  final RxDouble currentBalance = 0.0.obs;


  final RxBool showAllTransactions = false.obs;



  // --- Transactions ---
  final RxList<Map<String, dynamic>> transactions = <Map<String, dynamic>>[].obs;
  final RxBool isLoadingTransactions = false.obs;


  final RxString email = ''.obs;
  final RxString phoneNumber = ''.obs;
  final RxString userType = ''.obs;
  final RxString area = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchAccountData();
    fetchTransactions();
    fetchProfileData();
    NController.loadNotifications();
  }
  final RxBool isLoading = false.obs;

  Future<void> fetchAccountData() async {
    try {
      isLoading.value = true;
      final response = await _apiService.get('myaccount/'); // استخدم apiService بدلاً من dio مباشرة
      final data = response.data as Map<String, dynamic>;

      userName.value = data['user_name'] ?? "";
      accountNumber.value = data['account_number'] ?? "";
      balance.value = data['balance'] ?? "0.00";


      // معالجة مسار الصورة بشكل صحيح
      if (data['image'] != null && data['image'].toString().isNotEmpty) {
        userImage.value = _formatImageUrl(data['image'].toString());
      } else {
        userImage.value = '';
      }


    } catch (e) {
      Get.snackbar('خطأ', 'فشل في جلب بيانات الحساب');
      print('Error fetching account data: $e');
    } finally {
      isLoading.value = false;
    }

  }

  Future<void> fetchTransactions() async {
    try {
      isLoadingTransactions.value = true;
      final response = await _apiService.get('transactions/');

      // تحقق من أن البيانات موجودة وتحتوي على الهيكل المتوقع
      if (response.data == null || response.data is! Map<String, dynamic>) {
        throw Exception('استجابة غير صالحة من الخادم');
      }

      final data = response.data as Map<String, dynamic>;

      // تحديث بيانات الملخص بقيم افتراضية إذا كانت غير موجودة
      totalDeposit.value = (data['summary']?['total_deposit'] as num?)?.toDouble() ?? 0.0;
      totalWithdraw.value = (data['summary']?['total_withdraw'] as num?)?.toDouble() ?? 0.0;
      currentBalance.value = (data['summary']?['current_balance'] as num?)?.toDouble() ?? 0.0;

      // تحديث قائمة المعاملات
      transactions.clear();
      if (data['transactions'] is List) {
        for (var transaction in data['transactions']) {
          if (transaction is Map<String, dynamic>) {
            transactions.add({
              'id': transaction['id'],
              'date': _formatDate(transaction['transaction_date']),
              'amount': transaction['amount'],
              'type': transaction['transaction_type'] == 'deposit' ? 'إيداع' : 'سحب',
              'description': transaction['description'] ?? '',
            });
          }
        }
      }

      // (اختياري) إظهار رسالة إذا لم يكن هناك معاملات
      if (transactions.isEmpty) {
        Get.snackbar(
          'معلومات',
          'لا توجد معاملات لعرضها',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.blue[100],
          colorText: Colors.blue[800],
          duration: Duration(seconds: 2),
        );
      }

    } on dio.DioException catch (e) {
      // معالجة أخطاء الاتصال بشكل خاص
      Get.snackbar(
        'خطأ في الاتصال',
        'تعذر الاتصال بالخادم: ${e.message ?? 'سبب غير معروف'}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red[100],
        colorText: Colors.red[800],
      );
    } catch (e) {
      // معالجة الأخطاء العامة
      Get.snackbar(
        'خطأ',
        'حدث خطأ أثناء جلب البيانات: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red[100],
        colorText: Colors.red[800],
      );
    } finally {
      isLoadingTransactions.value = false;
    }
  }

  Future<void> fetchProfileData() async {
    try {
      isLoading.value = true;
      final response = await _apiService.get('profile/');
      final data = response.data as Map<String, dynamic>;

      // تعبئة البيانات في المتغيرات القابلة للملاحظة
      userName.value = data['username'] ?? "";
      email.value = data['email'] ?? "";
      phoneNumber.value = data['phone_number']?.toString() ?? "";
      userType.value = data['user_type'] ?? "";
      area.value = data['area'] ?? "";

      // معالجة رقم الحساب (للتجار فقط)
      if (userType.value == 'merchant') {
        accountNumber.value = data['account_number'] ?? "";
      } else {
        accountNumber.value = "";
      }

      // معالجة مسار الصورة بشكل صحيح
      if (data['image'] != null && data['image'].toString().isNotEmpty) {
        userImage.value = _formatImageUrl(data['image'].toString());
      } else {
        userImage.value = '';
      }

    } catch (e) {
      Get.snackbar('خطأ', 'فشل في جلب بيانات البروفايل');
      print('Error fetching profile data: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // دالة لتحديث البيانات العامة
  Future<void> updateProfileData({
    String? username,
    String? phoneNumber,
  }) async {
    try {
      isLoading.value = true;

      final Map<String, dynamic> data = {};

      // إنشاء كائن user المتداخل إذا كان هناك أي تحديث لبيانات المستخدم
      if (username != null) {
        data['user'] = {};
        if (username != null) data['user']['username'] = username;

      }

      // إضافة الحقول الأخرى
      if (phoneNumber != null) data['phone_number'] = phoneNumber;

      final response = await _apiService.patch('my_profile/', data: data);

      // تحديث البيانات المحلية
      if (username != null) userName.value = username;
      if (phoneNumber != null) this.phoneNumber.value = phoneNumber;

      Get.snackbar('نجاح', 'تم تحديث البيانات بنجاح',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white);
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في تحديث البيانات: ${e.toString()}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white);
      print('Error updating profile: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // دالة لتحديث الصورة
  Future<void> updateProfileImage() async {
    try {
      final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (pickedFile == null) return;

      isLoading.value = true;

      final bytes = await pickedFile.readAsBytes();
      final imageFile = dio.MultipartFile.fromBytes(
        bytes,
        filename: 'profile_image.jpg',
        contentType: MediaType('image', 'jpeg'), // أضف نوع المحتوى
      );

      final response = await _apiService.patch(
        'my_profile/',
        data: {},
        files: {'image': imageFile},
      );

      // تحديث الصورة المحلية
      userImage.value = _formatImageUrl(response.data['image']);

      Get.snackbar('نجاح', 'تم تحديث الصورة بنجاح',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white);
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في تحديث الصورة: ${e.toString()}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white);
      print('Error updating profile image: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // دالة لحذف الصورة
  Future<void> deleteProfileImage() async {
    try {
      isLoading.value = true;

      await _apiService.delete('my_profile/');

      // تحديث الصورة المحلية
      userImage.value = '';

      Get.snackbar('نجاح', 'تم حذف الصورة بنجاح',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white);
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في حذف الصورة',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white);
      print('Error deleting profile image: $e');
    } finally {
      isLoading.value = false;
    }
  }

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

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  void toggleBalanceVisibility() {
    balanceVisible.toggle();
  }

  void toggleShowAllTransactions() {
    showAllTransactions.toggle();
  }

  Future<void> refreshAllData() async {
    try {

      await fetchAccountData();


      await fetchTransactions();

      await Controller.fetchOrders();

      await MController.fetchMarketProducts();

    } catch (e) {
      Get.snackbar('خطأ', 'فشل في تحديث البيانات');
    }
  }

  // --- Tab Navigation ---
  final RxInt selectedIndex = 0.obs;

  // --- Methods ---

  void changeTab(int index) {
    selectedIndex.value = index;
  }

  void showDevelopmentMessage() {
    Get.snackbar(
      'قيد التطوير',
      'هذه الميزة قيد التطوير',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void showNoNotifications() {
    Get.snackbar(
      'الإشعارات',
      'لا توجد إشعارات جديدة',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  // Navigate to Notifications page
  void showNotifications() {
    Get.toNamed(Routes.TRADER_NOTIFICATIONS);
  }

  // Navigate to Order Tracking page
  void goToOrderTracking() {
     Get.toNamed(Routes.TRADER_ORDER_TRACKING);
  }

  // Keep this for features not yet implemented (like Add Order from FAB)
  // void showDevelopmentMessage() { // Removed duplicate definition
  //   Get.snackbar(
  //     'قيد التطوير',
  //     'هذه الميزة قيد التطوير',
  //     snackPosition: SnackPosition.BOTTOM,
  //   );
  // }
}
