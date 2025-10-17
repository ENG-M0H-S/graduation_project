import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_interceptor.dart';
import 'package:http_parser/http_parser.dart';

class ApiService {
  final Dio dio;
  final baseUrl = 'http://192.168.1.105:9999/api/';

  ApiService()
      : dio = Dio(
    BaseOptions(
      baseUrl: 'http://192.168.1.105:9999/api/',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  ) {
    dio.interceptors.add(ApiInterceptor());
    _loadInitialToken();
  }
  Future<void> _loadInitialToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    if (token != null) {
      dio.options.headers['Authorization'] = 'Bearer $token';
    }
  }

  Future<Response> post(String path, dynamic data) async {
    return await dio.post(path, data: data);
  }


  Future<Response> get(String path, {bool requiresAuth = true}) async {
    return await dio.get(
      path,
      options: Options(
        extra: {'requiresAuth': requiresAuth},
      ),
    );
  }

// دالة PATCH لدعم تحديث البيانات
  Future<Response> patch(
      String path, {
        dynamic data,
        Map<String, dynamic>? files,
        bool requiresAuth = true,
      }) async {
    if (files == null || files.isEmpty) {
      // طلب PATCH عادي بدون ملفات
      return await dio.patch(
        path,
        data: data,
        options: Options(
          extra: {'requiresAuth': requiresAuth},
        ),
      );
    } else {
      // طلب PATCH مع ملفات (multipart/form-data)
      final formData = FormData.fromMap({
        ...data ?? {},
        ...await _prepareFiles(files),
      });

      return await dio.patch(
        path,
        data: formData,
        options: Options(
          contentType: 'multipart/form-data',
          extra: {'requiresAuth': requiresAuth},
        ),
      );
    }
  }

  // دالة DELETE
  Future<Response> delete(
      String path, {
        dynamic data,
        bool requiresAuth = true,
      }) async {
    return await dio.delete(
      path,
      data: data,
      options: Options(
        extra: {'requiresAuth': requiresAuth},
      ),
    );
  }


  Future<Response> postMultipart(String endpoint, FormData formData, {bool requiresAuth = true}) async {
    return await dio.post(
      endpoint,
      data: formData,
      options: Options(
        contentType: 'multipart/form-data',
        extra: {'requiresAuth': requiresAuth},
      ),
    );
  }

  Future<Map<String, MultipartFile>> _prepareFiles(
      Map<String, dynamic> files,
      ) async {
    final Map<String, MultipartFile> preparedFiles = {};

    for (final entry in files.entries) {
      if (entry.value is MultipartFile) {
        preparedFiles[entry.key] = entry.value;
      } else if (entry.value is List<int>) {
        preparedFiles[entry.key] = MultipartFile.fromBytes(
          entry.value,
          filename: '${entry.key}.jpg',
          contentType: MediaType('image', 'jpeg'),
        );
      } else if (entry.value is String) {
        preparedFiles[entry.key] = await MultipartFile.fromFile(
          entry.value,
          filename: '${entry.key}.jpg',
          contentType: MediaType('image', 'jpeg'),
        );
      }
    }

    return preparedFiles;
  }


}