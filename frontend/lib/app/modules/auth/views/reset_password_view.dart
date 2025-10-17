import 'package:flutter/material.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agriculture_application/app/routes/app_pages.dart'; // Import routes
import 'package:agriculture_application/app/widgets/custom_text_field.dart'; // Import custom widget
import '../controllers/auth_controller.dart'; // Import the controller

// Convert to StatefulWidget
class ResetPasswordView extends StatefulWidget {
  const ResetPasswordView({Key? key}) : super(key: key);

  @override
  _ResetPasswordViewState createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends State<ResetPasswordView> {
  // Access the controller
  final AuthController controller = Get.find<AuthController>();

  // Declare local controllers
  late TextEditingController _newPasswordController;
  late TextEditingController _confirmPasswordController;

  @override
  void initState() {
    super.initState();
    // Initialize local controllers
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
  }

  @override
  void dispose() {
    // Dispose local controllers
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إعادة تعيين كلمة المرور'), // Reset Password
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Get.back(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Form(
            key: controller.resetPasswordFormKey, // Still use controller's key
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // --- Icon/Image Placeholder ---
                Icon(Icons.lock_reset, size: 80, color: Theme.of(context).primaryColor),
                const SizedBox(height: 20),
                Text(
                  'إعادة تعيين كلمة المرور', // Reset Password
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  'أدخل كلمة المرور الجديدة', // Enter new password
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
                ),
                const SizedBox(height: 40),

                // --- New Password Field ---
                CustomTextField(
                  controller: _newPasswordController, // Use local controller
                  labelText: 'كلمة المرور الجديدة', // New Password
                  prefixIcon: Icons.lock_outline,
                  isPassword: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'الرجاء إدخال كلمة المرور الجديدة'; // Please enter new password
                    }
                    if (value.length < 6) {
                      return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل'; // Password must be at least 6 characters
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 15),

                // --- Confirm Password Field ---
                CustomTextField(
                  controller: _confirmPasswordController, // Use local controller
                  labelText: 'تأكيد كلمة المرور', // Confirm Password
                  prefixIcon: Icons.lock_outline,
                  isPassword: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'الرجاء تأكيد كلمة المرور'; // Please confirm password
                    }
                    // Compare with local controller's value
                    if (value != _newPasswordController.text) {
                      return 'كلمة المرور غير متطابقة'; // Passwords do not match
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 30),

                // --- Reset Button ---
                Obx(
                  () => ElevatedButton(
                    onPressed: controller.isLoading.value
                        ? null // Disable button while loading
                        : () {
                            if (controller.resetPasswordFormKey.currentState!.validate()) {
                              // Call controller method with values from local controllers
                              controller.fakeResetPassword(
                                _newPasswordController.text,
                                _confirmPasswordController.text,
                              );
                              // Navigation is handled inside fakeResetPassword now
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    child: controller.isLoading.value
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.0,
                            ),
                          )
                        : const Text('تغيير كلمة المرور'), // Change Password
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
