import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agriculture_application/app/widgets/custom_text_field.dart';
import 'package:agriculture_application/app/routes/app_pages.dart';
import '../controllers/auth_controller.dart';

class SignupView extends StatefulWidget {
  const SignupView({Key? key}) : super(key: key);

  @override
  _SignupViewState createState() => _SignupViewState();
}

class _SignupViewState extends State<SignupView> {
  final AuthController controller = Get.find<AuthController>();

  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchGovernatesWithAreas(); // جلب المحافظات والمناطق عند تحميل الصفحة
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إنشاء حساب جديد'),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Get.back(),
        ),
        elevation: 0,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
            child: Form(
              key: controller.signupFormKey,
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                    child: Icon(Icons.person_add_alt_1_outlined,
                        size: 50,
                        color: Theme.of(context).primaryColor),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'إنشاء حساب جديد',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'املأ البيانات التالية للبدء',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // حقل اسم المستخدم
                  CustomTextField(
                    controller: _usernameController,
                    labelText: 'اسم المستخدم',
                    prefixIcon: Icons.person_outline,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'الرجاء إدخال اسم المستخدم';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // حقل البريد الإلكتروني
                  CustomTextField(
                    controller: _emailController,
                    labelText: 'البريد الإلكتروني',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'الرجاء إدخال البريد الإلكتروني';
                      }
                      if (!GetUtils.isEmail(value)) {
                        return 'صيغة البريد الإلكتروني غير صحيحة';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // حقل رقم الهاتف
                  CustomTextField(
                    controller: _phoneController,
                    labelText: 'رقم الهاتف',
                    prefixIcon: Icons.phone_android_outlined,
                    keyboardType: TextInputType.phone,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'الرجاء إدخال رقم الهاتف';
                      }
                      if (!value.startsWith('77') &&
                          !value.startsWith('73') &&
                          !value.startsWith('71') &&
                          !value.startsWith('70') &&
                          !value.startsWith('78')) {
                        return 'يجب أن يبدأ الرقم بـ 70, 71, 73, 77 أو 78';
                      }
                      if (value.length != 9) {
                        return 'يجب أن يتكون الرقم من 9 أرقام';
                      }
                      if (!GetUtils.isNumericOnly(value)) {
                        return 'الرجاء إدخال أرقام فقط';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // نوع المستخدم
                  Obx(() => DropdownButtonFormField<String>(
                    value: controller.selectedUserType.value,
                    decoration: InputDecoration(
                      labelText: 'نوع المستخدم',
                      prefixIcon: Icon(Icons.category_outlined,
                          color: Theme.of(context).primaryColor),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'farmer',
                        child: Text('مزارع'),
                      ),
                      DropdownMenuItem(
                        value: 'merchant',
                        child: Text('تاجر'),
                      ),

                    ],
                    onChanged: (value) {
                      if (value != null) {
                        controller.selectedUserType.value = value;
                      }
                    },
                    validator: (value) {
                      if (value == null) {
                        return 'الرجاء اختيار نوع المستخدم';
                      }
                      return null;
                    },
                  )),
                  const SizedBox(height: 16),

                  // المحافظة
                  Obx(() {
                    if (controller.isLoadingAreas.value) {
                      return const CircularProgressIndicator();
                    }
                    return DropdownButtonFormField<int>(
                      value: controller.selectedGovernateId.value,
                      decoration: InputDecoration(
                        labelText: 'المحافظة',
                        prefixIcon: Icon(Icons.location_city_outlined),
                        border: OutlineInputBorder(),
                      ),
                      items: controller.governatesWithAreas.map((gov) {
                        return DropdownMenuItem<int>(
                          value: gov['governate_id'] as int,
                          child: Text(gov['governate_name'] as String),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          controller.selectedGovernateId.value = value;
                          // تحديث المنطقة المختارة عند تغيير المحافظة
                          if (controller.areasOfSelectedGovernate.isNotEmpty) {
                            controller.selectedAreaId.value =
                            controller.areasOfSelectedGovernate.first['id'] as int;
                          }
                        }
                      },
                      validator: (value) {
                        if (value == null || value == 0) {
                          return 'الرجاء اختيار المحافظة';
                        }
                        return null;
                      },
                    );
                  }),
                  const SizedBox(height: 16),

                  // المنطقة
                  Obx(() {
                    if (controller.isLoadingAreas.value) {
                      return const SizedBox();
                    }
                    return DropdownButtonFormField<int>(
                      value: controller.selectedAreaId.value,
                      decoration: InputDecoration(
                        labelText: 'المنطقة',
                        prefixIcon: Icon(Icons.location_on_outlined),
                        border: OutlineInputBorder(),
                      ),
                      items: controller.areasOfSelectedGovernate.map((area) {
                        return DropdownMenuItem<int>(
                          value: area['id'] as int,
                          child: Text(area['area_name'] as String),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          controller.selectedAreaId.value = value;
                        }
                      },
                      validator: (value) {
                        if (value == null || value == 0) {
                          return 'الرجاء اختيار المنطقة';
                        }
                        return null;
                      },
                    );
                  }),
                  const SizedBox(height: 16),

                  // كلمة المرور
                  CustomTextField(
                    controller: _passwordController,
                    labelText: 'كلمة المرور',
                    prefixIcon: Icons.lock_outline,
                    isPassword: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'الرجاء إدخال كلمة المرور';
                      }
                      if (value.length < 8) {
                        return 'يجب أن تكون 8 أحرف على الأقل';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // تأكيد كلمة المرور
                  CustomTextField(
                    controller: _confirmPasswordController,
                    labelText: 'تأكيد كلمة المرور',
                    prefixIcon: Icons.lock_outline,
                    isPassword: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'الرجاء تأكيد كلمة المرور';
                      }
                      if (value != _passwordController.text) {
                        return 'كلمة المرور غير متطابقة';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 32),

                  // زر التسجيل
                  Obx(() => ElevatedButton(
                    onPressed: controller.isLoading.value
                        ? null
                        : () async {
                      if (controller.signupFormKey.currentState!.validate()) {
                        await controller.signup(
                          username: _usernameController.text,
                          email: _emailController.text,
                          phoneNumber: _phoneController.text,
                          password: _passwordController.text,
                          confirmPassword: _confirmPasswordController.text,
                          userType: controller.selectedUserType.value,
                          areaId: controller.selectedAreaId.value,
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      backgroundColor: Theme.of(context).primaryColor,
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
                        : const Text(
                      'إنشاء حساب',
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),
                  )),
                  const SizedBox(height: 24),

                  // الشروط والسياسات
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: Colors.grey[600]),
                      children: [
                        const TextSpan(text: 'بالتسجيل، أنت توافق على '),
                        TextSpan(
                          text: 'شروط الاستخدام',
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                            decoration: TextDecoration.underline,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () {
                              Get.snackbar('تنبيه', 'شروط الاستخدام');
                            },
                        ),
                        const TextSpan(text: ' و '),
                        TextSpan(
                          text: 'سياسة الخصوصية',
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                            decoration: TextDecoration.underline,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () {
                              Get.snackbar('تنبيه', 'سياسة الخصوصية');
                            },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // رابط تسجيل الدخول
                  RichText(
                    text: TextSpan(
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: Colors.grey[700]),
                      children: [
                        const TextSpan(text: 'لديك حساب بالفعل؟ '),
                        TextSpan(
                          text: 'تسجيل الدخول',
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () {
                              Get.offNamed(Routes.LOGIN);
                            },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}