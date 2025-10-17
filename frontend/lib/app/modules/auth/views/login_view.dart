import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agriculture_application/app/widgets/custom_text_field.dart'; // Import custom widget
import 'package:agriculture_application/app/routes/app_pages.dart'; // Import routes
import '../controllers/auth_controller.dart';

// Convert to StatefulWidget
class LoginView extends StatefulWidget {
  const LoginView({Key? key}) : super(key: key);

  @override
  _LoginViewState createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  // Access the controller
  final AuthController controller = Get.find<AuthController>();

  // Declare local controllers
  late TextEditingController _loginIdentifierController;
  late TextEditingController _loginPasswordController;

  @override
  void initState() {
    super.initState();
    // Initialize local controllers
    _loginIdentifierController = TextEditingController();
    _loginPasswordController = TextEditingController();
  }

  @override
  void dispose() {
    // Dispose local controllers
    _loginIdentifierController.dispose();
    _loginPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تسجيل الدخول'), // Login
        centerTitle: true,
        elevation: 0, // Remove app bar shadow for a cleaner look
        backgroundColor: Theme.of(context).scaffoldBackgroundColor, // Match background
        foregroundColor: Theme.of(context).textTheme.titleLarge?.color, // Adjust title color if needed
      ),
      body: SafeArea(
        child: Center( // Center the content vertically
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0), // Consistent padding
            child: Form(
              key: controller.loginFormKey, // Still use controller's key
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // --- Logo/Image Placeholder ---
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                    child: Icon(Icons.lock_open_outlined, size: 50, color: Theme.of(context).primaryColor),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'مرحباً بعودتك!', // Welcome back!
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'سجل الدخول للمتابعة', // Login to continue
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[700]),
                  ),
                  const SizedBox(height: 40),

                  // --- Login Method Toggle ---
                  Obx(
                    () => SegmentedButton<bool>(
                      segments: const <ButtonSegment<bool>>[
                        ButtonSegment<bool>(value: false, label: Text('اسم المستخدم'), icon: Icon(Icons.person_outline)), // Username
                        ButtonSegment<bool>(value: true, label: Text('رقم الهاتف'), icon: Icon(Icons.phone_android_outlined)), // Phone Number
                      ],
                      selected: <bool>{controller.loginByPhone.value},
                      onSelectionChanged: (Set<bool> newSelection) {
                        controller.loginByPhone.value = newSelection.first;
                        // Clear the local controller after the frame renders
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                           _loginIdentifierController.clear();
                        });
                      },
                      style: SegmentedButton.styleFrom(
                         selectedBackgroundColor: Theme.of(context).primaryColor.withOpacity(0.2),
                         selectedForegroundColor: Theme.of(context).primaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24), // Adjusted spacing

                  // --- Identifier Field (Username/Email or Phone) ---
                  Obx(
                    () => CustomTextField(
                      controller: _loginIdentifierController, // Use local controller
                      labelText: controller.loginByPhone.value ? 'رقم الهاتف' : 'اسم المستخدم أو الإيميل', // Phone Number or Username/Email
                      prefixIcon: controller.loginByPhone.value ? Icons.phone_android_outlined : Icons.person_outline,
                      keyboardType: controller.loginByPhone.value ? TextInputType.phone : TextInputType.text,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return controller.loginByPhone.value ? 'الرجاء إدخال رقم الهاتف' : 'الرجاء إدخال اسم المستخدم أو الإيميل';
                        }
                        if (controller.loginByPhone.value) {
                           // Phone validation (same as signup)
                           if (!value.startsWith('77') && !value.startsWith('73') && !value.startsWith('71') && !value.startsWith('70') && !value.startsWith('78')) {
                             return 'يجب أن يبدأ الرقم بـ 70, 71, 73, 77 أو 78';
                           }
                           if (value.length != 9) {
                             return 'يجب أن يتكون الرقم من 9 أرقام';
                           }
                           if (!GetUtils.isNumericOnly(value)) {
                             return 'الرجاء إدخال أرقام فقط';
                           }
                        } else {
                          // Basic username/email validation (can be improved)
                          // if (!GetUtils.isEmail(value) && value.length < 3) { // Example check
                          //   return 'اسم مستخدم أو بريد إلكتروني غير صالح';
                          // }
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 16), // Adjusted spacing

                  // --- Password ---
                  CustomTextField(
                    controller: _loginPasswordController, // Use local controller
                    labelText: 'كلمة المرور', // Password
                    prefixIcon: Icons.lock_outline,
                    isPassword: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'الرجاء إدخال كلمة المرور'; // Please enter password
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12), // Adjusted spacing

                  // --- Forgot Password Link ---
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: () {
                        Get.toNamed(Routes.FORGOT_PASSWORD); // Navigate to Forgot Password
                      },
                      child: const Text('نسيت كلمة المرور؟'), // Forgot Password?
                    ),
                  ),
                  const SizedBox(height: 24), // Adjusted spacing

                  // --- Login Button ---
                  Obx(
                    () => ElevatedButton(
                      onPressed: controller.isLoading.value
                          ? null
                          : () async {
                            print('تم الضغط على زر تسجيل الدخول'); // أضف هذا السطر
                            if (controller.loginFormKey.currentState!.validate()) {
                              print('النموذج صالح، سيتم استدعاء الدالة');
                              await controller.login(
                                _loginIdentifierController.text,
                                _loginPasswordController.text,
                              );
                            } else {
                              print('النموذج غير صالح');
                            }
                          },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52), // Slightly taller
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
                              height: 24, // Match button text size better
                              width: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : const Text('تسجيل الدخول', style: TextStyle(fontSize: 16)), // Login
                    ),
                  ),
                  const SizedBox(height: 30), // Adjusted spacing

                  // --- Link to Sign Up ---
                  Center(
                    child: RichText(
                      text: TextSpan(
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey[700]),
                        children: [
                          const TextSpan(text: 'ليس لديك حساب؟ '), // Don't have an account?
                          TextSpan(
                            text: 'إنشاء حساب جديد', // Create New Account
                            style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold),
                            recognizer: TapGestureRecognizer()
                              ..onTap = () {
                                Get.offNamed(Routes.SIGNUP); // Navigate to SignUp
                              },
                          ),
                        ],
                      ),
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
