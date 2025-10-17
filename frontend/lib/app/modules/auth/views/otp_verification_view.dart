import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agriculture_application/app/routes/app_pages.dart';
import 'package:agriculture_application/app/widgets/custom_text_field.dart';
import '../controllers/auth_controller.dart';

class OtpVerificationView extends StatefulWidget {
  final String email; // إضافة معامل للإيميل
  final bool isLoginVerification;

  const OtpVerificationView({
    Key? key,
    required this.email,
    this.isLoginVerification = false, // قيمة افتراضية
  }) : super(key: key);

  @override
  _OtpVerificationViewState createState() => _OtpVerificationViewState();
}

class _OtpVerificationViewState extends State<OtpVerificationView> {
  final AuthController controller = Get.find<AuthController>();
  final TextEditingController _otpController = TextEditingController();
  final RxInt _countdown = 60.obs;
  final RxBool _canResend = false.obs;

  @override
  void initState() {
    super.initState();
    _startCountdown();
    controller.otpEmail.value = widget.email;
  }

  void _startCountdown() {
    _canResend.value = false;
    _countdown.value = 60;
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      _countdown.value--;
      if (_countdown.value <= 0) {
        _canResend.value = true;
        return false;
      }
      return true;
    });
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التحقق من الرمز'),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Get.back(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView( // أضف هذا Widget
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              const SizedBox(height: 40),
              Icon(Icons.verified_user, size: 80, color: Theme.of(context).primaryColor),
              const SizedBox(height: 20),
              Text(
                'أدخل رمز التحقق',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 10),
              Obx(() => Text(
                'تم الإرسال إلى ${controller.otpEmail.value}',
                style: TextStyle(color: Colors.grey[600]),
              )),
              const SizedBox(height: 40),
              CustomTextField(
                controller: _otpController,
                labelText: 'رمز التحقق',
                keyboardType: TextInputType.number,
                prefixIcon: Icons.lock_outline,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'الرجاء إدخال الرمز';
                  if (value.length != 6) return 'يجب أن يكون الرمز 6 أرقام';
                  return null;
                },
              ),
              const SizedBox(height: 30),
              Obx(() => SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: controller.isLoading.value
                      ? null
                      : () async {
                    if (_otpController.text.length == 6) {
                      await controller.verifyOtp(_otpController.text);
                    } else {
                      Get.snackbar('خطأ', 'الرجاء إدخال رمز صحيح');
                    }
                  },
                  child: controller.isLoading.value
                      ? const CircularProgressIndicator()
                      : const Text('تحقق'),
                ),
              )),
              const SizedBox(height: 20),
              Obx(() => TextButton(
                onPressed: _canResend.value
                    ? () {
                  controller.sendOtp(controller.otpEmail.value);
                  _startCountdown();
                }
                    : null,
                child: Text(_canResend.value
                    ? 'إعادة إرسال الرمز'
                    : 'إعادة الإرسال متاحة بعد ${_countdown.value} ثانية'),
              )),
            ],
          ),
        ),
      ),
    );
  }
}
