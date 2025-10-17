import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agriculture_application/app/widgets/custom_text_field.dart'; // Import custom widget
import '../controllers/auth_controller.dart';
import 'package:agriculture_application/app/routes/app_pages.dart'; // Import routes for navigation

// Convert to StatefulWidget
class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({Key? key}) : super(key: key);

  @override
  _ForgotPasswordViewState createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  // Access the controller
  final AuthController controller = Get.find<AuthController>();

  // Declare local controller
  late TextEditingController _forgotPasswordController;

  @override
  void initState() {
    super.initState();
    // Initialize local controller
    _forgotPasswordController = TextEditingController();
  }

  @override
  void dispose() {
    // Dispose local controller
    _forgotPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('استعادة كلمة المرور'), // Reset Password
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Get.back(),
        ),
        elevation: 0, // Remove app bar shadow
        backgroundColor: Theme.of(context).scaffoldBackgroundColor, // Match background
        foregroundColor: Theme.of(context).textTheme.titleLarge?.color, // Adjust title color
      ),
      body: SafeArea(
        child: Center( // Center the content vertically
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0), // Consistent padding
            child: Form(
              key: controller.forgotPasswordFormKey, // Still use controller's key
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // --- Icon/Image Placeholder ---
                   CircleAvatar(
                    radius: 50,
                    backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                    child: Icon(Icons.lock_reset_outlined, size: 50, color: Theme.of(context).primaryColor), // Changed Icon
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'إعادة تعيين كلمة المرور', // Reset your password
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                   const SizedBox(height: 8),
                   Text(
                    'أدخل بريدك الإلكتروني أو رقم هاتفك المسجل لإرسال رمز التحقق', // Enter your registered email or phone number to send verification code
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[700]),
                  ),
                  const SizedBox(height: 40), // Adjusted spacing

                  // --- Email or Phone Field ---
                  CustomTextField(
                    controller: _forgotPasswordController, // Use local controller
                    labelText: 'البريد الإلكتروني أو رقم الهاتف', // Email or Phone Number
                    prefixIcon: Icons.alternate_email_outlined, // Generic icon
                    keyboardType: TextInputType.text, // Allow both
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'الرجاء إدخال البريد الإلكتروني أو رقم الهاتف'; // Please enter email or phone number
                      }
                      // Basic check: could be improved to differentiate email/phone more strictly if needed
                      // For now, just check it's not empty.
                      return null;
                    },
                  ),
                  const SizedBox(height: 32), // Adjusted spacing

                  // --- Send Code Button ---
                  Obx(
                    () => ElevatedButton(
                      onPressed: controller.isLoading.value
                          ? null // Disable button while loading
                          : () {
                              if (controller.forgotPasswordFormKey.currentState!.validate()) {
                                // Call controller method with value from local controller
                                controller.fakeSendOtp(_forgotPasswordController.text);
                                // Navigation is handled inside fakeSendOtp now
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52), // Match other buttons
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder( // Rounded corners
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        elevation: 2, // Subtle shadow
                        backgroundColor: Theme.of(context).primaryColor, // Explicit color
                        foregroundColor: Colors.white, // Explicit text color
                      ),
                      child: controller.isLoading.value
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : const Text('إرسال رمز التحقق', style: TextStyle(fontSize: 16)), // Send Verification Code
                    ),
                  ),
                  const SizedBox(height: 20), // Bottom padding
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
