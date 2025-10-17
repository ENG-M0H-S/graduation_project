import 'dart:async';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart'; // Import material for TextEditingController
import 'package:get/get.dart';
import 'package:agriculture_application/app/routes/app_pages.dart';
import '../../../services/api_service.dart'; // Import for Routes
import 'package:dio/dio.dart' as dio;

import '../views/otp_verification_view.dart';
class AuthController extends GetxController {

  final ApiService _apiService = Get.find();
  final RxString userType = ''.obs;
  String? token;
  final RxString accessToken = ''.obs;
  final RxString refreshToken = ''.obs;
  final RxInt userId = 0.obs;

  // قائمة المحافظات مع المناطق التابعة لها
  RxList<Map<String, dynamic>> governatesWithAreas = <Map<String, dynamic>>[].obs;

// معرف المحافظة المختارة
  RxInt selectedGovernateId = 0.obs;

  final RxString otpEmail = ''.obs; // لتخزين البريد المستخدم في الإرسال
  final RxString otpCode = ''.obs; // لتخزين رمز التحقق



  Future<void> login(String identifier, String password) async {
    try {
      // 1. التحقق من الاتصال بالإنترنت
      try {
        final result = await InternetAddress.lookup('google.com');
        if (result.isEmpty || result[0].rawAddress.isEmpty) {
          throw Exception('لا يوجد اتصال بالإنترنت');
        }
      } on SocketException catch (_) {
        Get.snackbar(
          'خطأ',
          'لا يوجد اتصال بالإنترنت',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange[100],
          colorText: Colors.orange[800],
          duration: Duration(seconds: 5),
        );
        return;
      }

      // 2. بدء عملية التحميل
      isLoading.value = true;
      update();

      print('بيانات الإرسال: ${{
        'username': loginByPhone.value ? null : identifier,
        'phone_number': loginByPhone.value ? identifier : null,
        'password': '******'
      }}');

      // 3. إرسال طلب تسجيل الدخول
      final response = await _apiService.post(
        'login/',
        {
          'username': loginByPhone.value ? null : identifier,
          'phone_number': loginByPhone.value ? identifier : null,
          'password': password,
        },
      ).timeout(const Duration(seconds: 10));

      // 4. معالجة الاستجابة
      print('استجابة السيرفر: ${response.data}');

      if (response.statusCode == 200) {
        final accessToken = response.data['access'] as String?;

        if (accessToken == null || accessToken.isEmpty) {
          throw Exception('لم يتم استلال التوكن');
        }

        // الحصول على حالة التحقق من الحساب
        final isVerified = response.data['is_verified'] ?? false;
        final email = response.data['email'] ?? '';

        if (!isVerified) {
          final dio.Dio dioInstance = dio.Dio();
          await dioInstance.post(
            '${_apiService.baseUrl}otp/send/',
            data: {'email': email},
            options: dio.Options(
              headers: {'Content-Type': 'application/json'},
            ),
          );


          Get.to(() => OtpVerificationView(
            email: email,
            isLoginVerification: true, // إضافة معامل لتمييز أنها تحقق تسجيل دخول
          ));

          Get.snackbar(
            'تنبيه',
            'الرجاء التحقق من حسابك عبر الرمز المرسل إلى بريدك الإلكتروني',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.orange[100],
            colorText: Colors.orange[800],
            duration: Duration(seconds: 5),
          );
          return;
        }

        // إذا كان الحساب موثوقاً، نكمل عملية تسجيل الدخول
        await _saveTokens(
          response.data['access'],
          response.data['refresh'],
          response.data['user_type'],
          response.data['user_id'],
        );

        if (response.data.containsKey('user_type')) {
          userType.value = response.data['user_type'];
          redirectUser();
        } else {
          await fetchUserProfile();
        }

        Get.snackbar(
          'نجاح',
          'تم تسجيل الدخول بنجاح',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green[100],
          colorText: Colors.green[800],
          duration: Duration(seconds: 5),
        );
      } else if (response.statusCode == 401) {
        // حالة وجود أخطاء غير متوقعة
        final errorData = response.data as Map<String, dynamic>;
        final errorMessage = errorData['detail'] ?? 'حدث خطأ أثناء تسجيل الدخول';

        Get.snackbar(
          'خطأ',
          errorMessage.toString(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red[100],
          colorText: Colors.red[800],
          duration: Duration(seconds: 5),
        );
      }
    } on DioException catch (e) {
      String errorMessage = 'حدث خطأ أثناء الاتصال بالسيرفر';

      if (e.response != null) {
        if (e.response!.data is Map<String, dynamic>) {
          final errorData = e.response!.data as Map<String, dynamic>;
          errorMessage = errorData['detail'] ?? 'بيانات الدخول غير صحيحة';
        }

        print('تفاصيل الخطأ: ${e.response!.data}');
      }

      Get.snackbar(
        'خطأ',
        errorMessage,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red[100],
        colorText: Colors.red[800],
        duration: Duration(seconds: 5),
      );
    } on TimeoutException catch (_) {
      Get.snackbar(
        'خطأ',
        'انتهت مهلة الاتصال',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red[100],
        colorText: Colors.red[800],
        duration: Duration(seconds: 5),
      );
    } catch (e) {
      print('خطأ غير متوقع: $e');
      Get.snackbar(
        'خطأ',
        'حدث خطأ غير متوقع: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red[100],
        colorText: Colors.red[800],
        duration: Duration(seconds: 5),
      );
    } finally {
      isLoading.value = false;
      update();
    }
  }

  Future<void> _saveTokens(
      String access,
      String refresh,
      String userType,
      int userId,
      ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', access);
    await prefs.setString('refresh_token', refresh);
    await prefs.setString('user_type', userType);
    await prefs.setInt('user_id', userId);

    // تحديث القيم في الكنترولر
    accessToken.value = access;
    refreshToken.value = refresh;
    this.userType.value = userType;
    this.userId.value = userId;
  }

  Future<void> loadTokens() async {
    final prefs = await SharedPreferences.getInstance();
    accessToken.value = prefs.getString('access_token') ?? '';
    refreshToken.value = prefs.getString('refresh_token') ?? '';
    userType.value = prefs.getString('user_type') ?? '';
    userId.value = prefs.getInt('user_id') ?? 0;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    accessToken.value = '';
    refreshToken.value = '';
    userType.value = '';
    userId.value = 0;
  }

  // دالة fetchUserProfile المعدلة
  Future<void> fetchUserProfile() async {
    try {
      final response = await _apiService.get('profile/');

      if (response.statusCode == 200) {
        if (response.data is Map && response.data.containsKey('user_type')) {
          userType.value = response.data['user_type'];
          redirectUser();
        } else {
          throw Exception('نوع المستخدم غير موجود في الاستجابة');
        }
      }
    } catch (e) {
      print('فشل جلب بيانات المستخدم: $e');
      Get.snackbar('خطأ', 'تعذر تحديد نوع المستخدم');
    }
  }

  // دالة redirectUser المعدلة
  void redirectUser() {
    if (userType.value.isEmpty) {
      Get.snackbar('خطأ', 'لم يتم تحديد نوع المستخدم');
      return;
    }

    switch (userType.value.toLowerCase()) {
      case 'farmer':
        Get.offAllNamed(Routes.FARMER_DASHBOARD);
        break;
      case 'merchant':
        Get.offAllNamed(Routes.TRADER_DASHBOARD);
        break;
      default:
        Get.snackbar('خطأ', 'نوع المستخدم غير معروف');
    }
  }


  // حالة التحميل
  final RxBool isLoading = false.obs;
  final RxBool isLoadingAreas = false.obs;

  // بيانات النموذج
  final RxString selectedUserType = 'farmer'.obs;
  final RxInt selectedAreaId = 0.obs;
  final RxList<Map<String, dynamic>> areas = <Map<String, dynamic>>[].obs;

  // جلب المناطق من السيرفر
  Future<void> fetchGovernatesWithAreas() async {
    try {
      isLoadingAreas.value = true;
      final response = await _apiService.get('areas/');

      if (response.statusCode == 200) {
        if (response.data is List) {
          // تخزين البيانات الجديدة
          governatesWithAreas.assignAll(
              (response.data as List).map((gov) => {
                'governate_id': gov['governate_id'] ?? 0,
                'governate_name': gov['governate_name']?.toString() ?? 'غير محدد',
                'areas': (gov['areas'] as List).map((area) => {
                  'id': area['id'] ?? 0,
                  'area_name': area['area_name']?.toString() ?? 'غير محدد'
                }).toList()
              }).toList()
          );

          // تحديد أول محافظة كقيمة افتراضية إذا وجدت
          if (governatesWithAreas.isNotEmpty) {
            selectedGovernateId.value = governatesWithAreas.first['governate_id'] ?? 0;
            // تحديد أول منطقة في المحافظة كقيمة افتراضية
            if ((governatesWithAreas.first['areas'] as List).isNotEmpty) {
              selectedAreaId.value = (governatesWithAreas.first['areas'] as List).first['id'] ?? 0;
            }
          }
        }
      }
    } catch (e) {
      Get.snackbar('خطأ', 'فشل في جلب البيانات');
      print('خطأ في جلب المحافظات والمناطق: $e');
    } finally {
      isLoadingAreas.value = false;
    }
  }

  List<Map<String, dynamic>> get areasOfSelectedGovernate {
    if (governatesWithAreas.isEmpty || selectedGovernateId.value == 0) {
      return [];
    }

    try {
      final selectedGov = governatesWithAreas.firstWhere(
            (gov) => gov['governate_id'] == selectedGovernateId.value,
      );
      return List<Map<String, dynamic>>.from(selectedGov['areas']);
    } catch (e) {
      return [];
    }
  }


  Future<dio.Response> registerUser(Map<String, dynamic> data) async {
    final client = dio.Dio(); // استخدم dio.Dio بدلاً من Dio فقط

    try {
      final response = await client.post(
        '${_apiService.baseUrl}register/',
        data: data,
        options: dio.Options(
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );
      return response;
    } on dio.DioException catch (e) {
      return e.response ?? dio.Response(
        requestOptions: dio.RequestOptions(path: ''),
        statusCode: 500,
        statusMessage: e.message,
      );
    }
  }

  Future<void> signup({
    required String username,
    required String email,
    required String phoneNumber,
    required String password,
    required String confirmPassword,
    required String userType,
    required int areaId,
  }) async {
    try {
      isLoading.value = true;

      final response = await registerUser({
        "username": username,
        "email": email,
        "phone_number": int.tryParse(phoneNumber) ?? 0,
        "area": areaId,
        "user_type": userType,
        "password": password,
        "confirm_password": confirmPassword,
      });
      print({
        "username": username,
        "email": email,
        "phone_number": int.tryParse(phoneNumber) ?? 0,
        "area": areaId,
        "user_type": userType,
        "password": password,
        "confirm_password": confirmPassword,
      });
      print(response.data);
      if (response.statusCode == 201) {
        Get.offAllNamed(Routes.OTP_VERIFICATION, arguments: email);
        Get.snackbar(
          'نجاح',
          'تم إنشاء الحساب بنجاح',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green[100],
          colorText: Colors.green[800],
        );
      } else if (response.statusCode == 400) {
        final errorMessage = _parseSignupError(response.data as Map<String, dynamic>);
        Get.snackbar(
          'خطأ',
          errorMessage,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red[100],
          colorText: Colors.red[800],
          duration: Duration(seconds: 5),
        );
      } else {
        throw Exception('فشل في إنشاء الحساب: ${response.statusCode}');
      }
    } catch (e) {
      Get.snackbar(
        'خطأ',
        'حدث خطأ غير متوقع: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }


  // دالة إرسال رمز التحقق
  Future<void> sendOtp(String email) async {
    try {
      isLoading.value = true;
      final dio.Dio dioInstance = dio.Dio(); // إنشاء عميل Dio جديد بدون مصادقة

      final response = await dioInstance.post(
        '${_apiService.baseUrl}otp/send/',
        data: {'email': email},
        options: dio.Options(
          headers: {'Content-Type': 'application/json'},
        ),
      );

      if (response.statusCode == 200) {
        otpEmail.value = email;
        Get.toNamed(Routes.OTP_VERIFICATION);
        Get.snackbar('نجاح', 'تم إرسال رمز التحقق');
      }
    } on dio.DioException catch (e) {
      final error = e.response?.data?['message'] ?? 'فشل في إرسال الرمز';
      Get.snackbar('خطأ', error);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> verifyOtp(String code) async {
    try {
      isLoading.value = true;
      final dio.Dio dioInstance = dio.Dio();

      final response = await dioInstance.post(
        '${_apiService.baseUrl}otp/verify/',
        data: {'email': otpEmail.value, 'otp': code},
        options: dio.Options(
          headers: {'Content-Type': 'application/json'},
        ),
      );

      if (response.statusCode == 200) {
        final success = response.data['verified'] ?? false;
        if (success) {
          Get.offAllNamed(Routes.LOGIN);
          Get.snackbar(
            'نجاح',
            'تم التحقق من الحساب بنجاح، يمكنك تسجيل الدخول الآن',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green[100],
            colorText: Colors.green[800],
          );
        }
      }
    } on dio.DioException catch (e) {
      final error = e.response?.data?['message'] ?? 'رمز التحقق غير صحيح';
      Get.snackbar('خطأ', error);
    } finally {
      isLoading.value = false;
    }
  }

  String _parseSignupError(Map<String, dynamic> errorData) {
    // معالجة أخطاء التحقق من الصحة من السيرفر
    if (errorData.containsKey('username')) {
      if (errorData['username'] is List) {
        return errorData['username'][0]; // رسالة الخطأ الأولى
      }
      return 'اسم المستخدم موجود مسبقاً';
    } else if (errorData.containsKey('email')) {
      if (errorData['email'] is List) {
        return errorData['email'][0]; // رسالة الخطأ الأولى
      }
      return 'البريد الإلكتروني موجود مسبقاً أو غير صالح';
    } else if (errorData.containsKey('phone_number')) {
      if (errorData['phone_number'] is List) {
        return errorData['phone_number'][0]; // رسالة الخطأ الأولى
      }
      return 'رقم الهاتف موجود مسبقاً';
    } else if (errorData.containsKey('password')) {
      if (errorData['password'] is List) {
        return errorData['password'][0]; // رسالة الخطأ الأولى
      }
      return 'كلمة المرور غير صالحة';
    } else if (errorData.containsKey('confirm_password')) {
      if (errorData['confirm_password'] is List) {
        return errorData['confirm_password'][0]; // رسالة الخطأ الأولى
      }
      return 'كلمة المرور غير متطابقة';
    } else if (errorData.containsKey('non_field_errors')) {
      if (errorData['non_field_errors'] is List) {
        return errorData['non_field_errors'][0];
      }
      return errorData['non_field_errors'].toString();
    } else if (errorData.containsKey('message')) {
      return errorData['message'].toString();
    } else if (errorData.containsKey('error')) {
      return errorData['error'].toString();
    }

    return 'بيانات التسجيل غير صالحة';
  }
  // --- Mock Data / Fake State ---

  // --- Onboarding State ---
  final RxInt onboardingPageIndex = 0.obs;

  // --- SignUp State ---
  final GlobalKey<FormState> signupFormKey = GlobalKey<FormState>();
  // Controllers will be managed by the SignUpView's state
  final RxString selectedRegion = 'تعز'.obs; // Default to Taiz
  final List<String> userTypes = ['مزارع', 'تاجر']; // Farmer, Trader
  final List<String> regions = ['تعز', 'صنعاء', 'حضرموت', 'إب', 'عدن', 'ذمار', 'مأرب', 'أخرى']; // Taiz, Sana'a, Hadhramaut, Ibb, Aden, Dhamar, Marib, Other

  // --- Login State ---
  final GlobalKey<FormState> loginFormKey = GlobalKey<FormState>();
  // Controllers will be managed by the LoginView's state
  final RxBool loginByPhone = false.obs; // Toggle between username/phone login

  // --- Forgot Password State ---
   final GlobalKey<FormState> forgotPasswordFormKey = GlobalKey<FormState>();
   // Controller will be managed by the ForgotPasswordView's state
   final GlobalKey<FormState> otpFormKey = GlobalKey<FormState>();
   // Controller will be managed by the OtpVerificationView's state
   final GlobalKey<FormState> resetPasswordFormKey = GlobalKey<FormState>();
   // Controllers will be managed by the ResetPasswordView's state


  @override
  void onInit() {
    super.onInit();
    // Initialization logic if needed
  }

  @override
  void onReady() {
    super.onReady();
    // Called after the widget is rendered on screen
  }

  void onClose() {
    // No TextEditingControllers to dispose here anymore
    super.onClose();
  }

  // --- Mock Functions (Simulating API calls) ---

  // Updated to accept values from the view and navigate to the dashboard
  void fakeLogin(String identifier, String password) {
    // Form validation happens in the view before calling this
    isLoading.value = true;

    // Mock delay to simulate API call
    Future.delayed(const Duration(seconds: 1), () {
      isLoading.value = false;

      // For testing purposes, direct to dashboard based on mock user type
      // In a real app, this would be determined by the user's role from the backend

      // Assume this is a farmer login (hardcoded for this mock)
      Get.offAllNamed(Routes.FARMER_DASHBOARD);

      // Show success message
      Get.snackbar('تسجيل الدخول', 'تم تسجيل الدخول بنجاح',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green[100],
        colorText: Colors.green[800],
      );
    });
  }

   // Updated to accept values from the view and navigate to the dashboard
   void fakeSignup(String username, String email, String phone, String password) async {
    // Form validation should happen in the view before calling this
    isLoading.value = true;
    print('Signup attempt: User=$username, Email=$email, Phone=$phone, Type=${selectedUserType.value}, Region=${selectedRegion.value}'); // Log mock data
    await Future.delayed(const Duration(seconds: 2)); // Simulate network delay
    isLoading.value = false;

    // Show success message
    Get.snackbar(
      'إنشاء حساب',
      'تم إنشاء الحساب بنجاح',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green[100],
      colorText: Colors.green[800],
    );

    // Navigate to the appropriate dashboard based on user type
    if (selectedUserType.value == 'مزارع') {
      Get.offAllNamed(Routes.FARMER_DASHBOARD);
    } else {
      Get.offAllNamed(Routes.TRADER_DASHBOARD);
    }
  }

  // Updated to accept value from the view
  void fakeSendOtp(String emailOrPhone) async {
    // Form validation should happen in the view before calling this
     isLoading.value = true;
     print('Send OTP attempt for: $emailOrPhone'); // Log mock data
    await Future.delayed(const Duration(seconds: 1)); // Simulate network delay
    isLoading.value = false;
    Get.snackbar('رمز التحقق', 'تم إرسال الرمز بنجاح (وهمي)'); // Mock success message
    // TODO: Navigate to OTP screen
    Get.toNamed(Routes.OTP_VERIFICATION); // Example navigation
  }

   // Updated to accept value from the view
   void fakeVerifyOtp(String otp) async {
    // Form validation should happen in the view before calling this
     isLoading.value = true;
     print('Verify OTP attempt: $otp'); // Log mock data
    await Future.delayed(const Duration(seconds: 1)); // Simulate network delay
    isLoading.value = false;
    Get.snackbar('رمز التحقق', 'تم التحقق من الرمز بنجاح (وهمي)'); // Mock success message
    // TODO: Navigate to Reset Password screen
    Get.toNamed(Routes.RESET_PASSWORD); // Example navigation
  }

   // Updated to accept values from the view
   void fakeResetPassword(String newPassword, String confirmPassword) async {
    // Form validation should happen in the view before calling this
     isLoading.value = true;
     print('Reset Password attempt'); // Log mock data
    await Future.delayed(const Duration(seconds: 2)); // Simulate network delay
    isLoading.value = false;
    // TODO: Add mock success/error logic here (e.g., check if passwords match)
    Get.snackbar('إعادة تعيين كلمة المرور', 'تم تغيير كلمة المرور بنجاح (وهمي)'); // Mock success message
    // Navigate back to Login screen
    Future.delayed(const Duration(milliseconds: 500), () {
      Get.offAllNamed(Routes.LOGIN);
    });
  }

  // Add other methods for state management and logic
}
