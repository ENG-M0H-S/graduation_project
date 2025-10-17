import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../services/api_service.dart';
import 'package:dio/dio.dart' as dio;

class SoilClassifierController extends GetxController {
  final ApiService _apiService = Get.find<ApiService>();
  var soilResult = Rxn<Map<String, dynamic>>();

  @override
  void onInit() {
    super.onInit();
  }

  Future<void> classifySoil(XFile imageFile) async {
    try {
      soilResult.value = null;

      final fileName = imageFile.name;
      final fileBytes = await imageFile.readAsBytes();

      final formData = dio.FormData.fromMap({
        'image': await dio.MultipartFile.fromBytes(fileBytes, filename: fileName),
      });


      final response = await _apiService.postMultipart(
        'classify-soil/',
        formData,
        requiresAuth: true,
      );

      final responseData = response.data as Map<String, dynamic>;

      if (response.statusCode == 200) {
        final predictedClass = responseData['predicted_class'];
        final confidence = responseData['confidence'];

        soilResult.value = responseData;
        Get.snackbar(
          'نتيجة التصنيف',
          'النوع: $predictedClass\nالدقة: ${(confidence * 100).toStringAsFixed(2)}%',
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: Duration(seconds: 5),
        );

        // يمكنك تخزين النتائج في متغيرات كنترولر لعرضها لاحقاً بالصفحة
        // e.g. soilResult.value = responseData;
      } else {
        Get.snackbar(
          'خطأ',
          'فشل التصنيف: ${responseData['message'] ?? 'يرجى المحاولة لاحقاً'}',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } on dio.DioError catch (e) {
      if (e.response?.statusCode == 401) {
        Get.snackbar(
          'انتهت الجلسة',
          'يرجى تسجيل الدخول مرة أخرى',
          backgroundColor: Colors.red,
          colorText: Colors.white,
          duration: Duration(seconds: 5),
        );
      } else {
        Get.snackbar(
          'خطأ',
          'حدث خطأ أثناء تصنيف التربة: ${e.message}',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.snackbar(
        'خطأ غير متوقع',
        'حدث خطأ غير متوقع: ${e.toString()}',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      print('Error classifying soil: $e');
    }
  }


}
