import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agriculture_application/app/routes/app_pages.dart'; // Import routes
import '../controllers/auth_controller.dart';
import '../../../core/theme/app_theme.dart'; // Import theme for colors

class OnboardingView extends GetView<AuthController> {
  const OnboardingView({Key? key}) : super(key: key);

  final List<Map<String, String>> onboardingData = const [
    {
      'title': 'مرحباً بك في مزرعتي', // Welcome to MyFarm
      'description': 'تطبيقك الشامل لإدارة وتطوير الزراعة في اليمن.', // Your comprehensive app for managing and developing agriculture in Yemen.
      'icon': 'assets/icons/plant.png' // Placeholder icon path
    },
    {
      'title': 'إدارة سهلة لمحاصيلك', // Easy Management for Your Crops
      'description': 'تابع نمو محاصيلك، سجل ملاحظاتك، واحصل على إرشادات.', // Track crop growth, log notes, and get guidance.
      'icon': 'assets/icons/tractor.png' // Placeholder icon path
    },
    {
      'title': 'تواصل مع المزارعين والتجار', // Connect with Farmers and Traders
      'description': 'اعرض منتجاتك أو ابحث عن احتياجاتك في سوقنا الزراعي.', // Showcase your products or find what you need in our agricultural market.
      'icon': 'assets/icons/wheat.png' // Placeholder icon path
    },
  ];

  @override
  Widget build(BuildContext context) {
    final PageController pageController = PageController();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: PageView.builder(
                controller: pageController,
                itemCount: onboardingData.length,
                onPageChanged: (index) {
                  controller.onboardingPageIndex.value = index;
                },
                itemBuilder: (context, index) => OnboardingSlide(
                  title: onboardingData[index]['title']!,
                  description: onboardingData[index]['description']!,
                  // iconPath: onboardingData[index]['icon']!, // Add icon later
                ),
              ),
            ),
            Expanded(
              flex: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Obx( // Use Obx to react to page index changes
                      () => Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          onboardingData.length,
                          (index) => buildDot(index: index, currentIndex: controller.onboardingPageIndex.value),
                        ),
                      ),
                    ),
                    const Spacer(flex: 2),
                    Obx(() => controller.onboardingPageIndex.value == onboardingData.length - 1
                        ? ElevatedButton(
                            onPressed: () {
                              Get.offNamed(Routes.LOGIN); // Navigate to SignUp and remove onboarding from stack
                            },
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 50), // Full width
                            ),
                            child: const Text('بدء الاستخدام'), // Get Started
                          )
                        : ElevatedButton(
                             onPressed: () {
                                pageController.nextPage(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeIn,
                                );
                              },
                             style: ElevatedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 50), // Full width
                              ),
                             child: const Text('التالي'), // Next
                           )
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  AnimatedContainer buildDot({required int index, required int currentIndex}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(right: 5),
      height: 6,
      width: currentIndex == index ? 20 : 6,
      decoration: BoxDecoration(
        color: currentIndex == index ? AppTheme.primaryColor : const Color(0xFFD8D8D8),
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}

// Simple Widget for the content of each slide
class OnboardingSlide extends StatelessWidget {
  final String title;
  final String description;
  // final String iconPath; // Add icon later

  const OnboardingSlide({
    Key? key,
    required this.title,
    required this.description,
    // required this.iconPath,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          const Spacer(flex: 2),
          // Placeholder for Icon/Image
          Icon(Icons.agriculture, size: 150, color: AppTheme.primaryColor.withOpacity(0.7)),
          // Image.asset(
          //   iconPath,
          //   height: 150, // Adjust size as needed
          //   // Handle image not found error gracefully if needed
          // ),
          const Spacer(),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
          ),
          const SizedBox(height: 15),
          Text(
            description,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppTheme.secondaryColor,
                ),
          ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }
}
