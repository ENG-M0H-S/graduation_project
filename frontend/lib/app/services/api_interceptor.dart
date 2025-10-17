import 'package:dio/dio.dart' as dio;
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../modules/auth/controllers/auth_controller.dart';

class ApiInterceptor extends dio.Interceptor {
  @override
  Future<void> onRequest(
      dio.RequestOptions options,
      dio.RequestInterceptorHandler handler,
      ) async {
    // إذا كان الطلب لا يحتاج إلى مصادقة، تخطي إضافة التوكن
    final requiresAuth = options.extra['requiresAuth'] ?? true;

    if (requiresAuth) {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');

      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    return super.onRequest(options, handler);
  }

  @override
  void onResponse(dio.Response response, dio.ResponseInterceptorHandler handler) {
    // يمكنك معالجة الردود هنا إذا لزم الأمر
    super.onResponse(response, handler);
  }

  @override
  Future<void> onError(
      dio.DioException err,
      dio.ErrorInterceptorHandler handler,
      ) async {
    // معالجة أخطاء 401 (غير مصرح)
    if (err.response?.statusCode == 401) {
      try {
        // محاولة تجديد التوكن باستخدام refresh token
        final newToken = await _refreshToken();
        if (newToken != null) {
          // إعادة الطلب الأصلي بالتوكن الجديد
          final opts = dio.Options(
            method: err.requestOptions.method,
            headers: err.requestOptions.headers,
          );
          opts.headers?['Authorization'] = 'Bearer $newToken';

          final response = await Get.find<dio.Dio>().request(
            err.requestOptions.path,
            options: opts,
            data: err.requestOptions.data,
            queryParameters: err.requestOptions.queryParameters,
          );
          return handler.resolve(response);
        }
      } catch (e) {
        // إذا فشل تجديد التوكن، ننقل المستخدم لشاشة تسجيل الدخول
        Get.find<AuthController>().logout();
        Get.offAllNamed('/login');
      }
    }

    return super.onError(err, handler);
  }

  Future<String?> _refreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    final refreshToken = prefs.getString('refresh_token');

    if (refreshToken == null) return null;

    try {
      final response = await Get.find<dio.Dio>().post(
        'token/refresh/',
        data: {'refresh': refreshToken},
      );

      if (response.statusCode == 200) {
        final newAccessToken = response.data['access'];
        await prefs.setString('access_token', newAccessToken);
        return newAccessToken;
      }
    } catch (e) {
      return null;
    }
    return null;
  }
}