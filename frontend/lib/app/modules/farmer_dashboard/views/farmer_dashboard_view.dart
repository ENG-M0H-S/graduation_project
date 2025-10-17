import 'package:agriculture_application/app/modules/farmer_dashboard/views/soil_classification_view.dart';
import 'package:agriculture_application/app/modules/farmer_dashboard/views/weather_view.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/farmer_dashboard_controller.dart';
import '../controllers/product_controller.dart';
import '../controllers/soil_classifier_controller.dart';
import '../controllers/weather_controller.dart';
import 'FarmerSalesView.dart';
import 'Farmer_order_view.dart';
import 'notifications_view.dart';
import 'harvest_view.dart';
import '../controllers/notification_controller.dart';

class FarmerDashboardView extends GetView<FarmerDashboardController> {
  FarmerDashboardView({Key? key}) : super(key: key);

  final GlobalKey _transactionsKey = GlobalKey();
  final NotificationController NController = Get.put(NotificationController());
  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(screenHeight * 0.07),
        child: AppBar(
          backgroundColor: Colors.green[700],
          elevation: 0,
          titleSpacing: 0,
          title: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Obx(() => Row(
              children: [
                if (controller.userImage.value.isNotEmpty)
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle, // لجعلها دائرية
                    ),
                    child: ClipOval(
                      child: Image.network(
                        controller.userImage.value,
                        headers: {
                          'Authorization': 'Bearer ${Get.find<AuthController>().accessToken}'
                        },
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Icon(Icons.person),
                      ),
                    ),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'مرحباً بالمزراع ${controller.userName.value}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            )),
          ),
          actions: [
            IconButton(
              icon:
                  const Icon(Icons.sunny_snowing, color: Colors.white),
              onPressed: () {
                if (!Get.isRegistered<WeatherController>()) {
                  Get.put(WeatherController());
                }
                Get.to(() => const WeatherView());
              },
            ),
            Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined, color: Colors.white),
                  onPressed: () {
                    if (!Get.isRegistered<NotificationController>()) {
                      Get.put(NotificationController());
                    }
                    Get.to(() => const NotificationsView());
                  },
                ),
                Obx(() {
                  final unreadCount = NController.getUnreadCount();
                  return unreadCount > 0
                      ? Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.orangeAccent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        unreadCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                      : const SizedBox.shrink();
                }),
              ],
            )
          ],
        ),
      ),
      body: Stack(
        children: [
          // منحنى الخلفية العلوية
          Container(
            height: screenHeight * 0.15,
            decoration: BoxDecoration(
              color: Colors.green[700],
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
          ),

          // محتوى الصفحة
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Obx(() {
                if (controller.isLoading.value) {
                  return Center(child: CircularProgressIndicator());
                }
                return IndexedStack(
                  index: controller.selectedIndex.value,
                  children: [
                    _buildHomeTab(screenHeight, screenWidth),
                    _buildFarmsTab(),
                    _buildProductsTab(),
                    _buildProfileTab(),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
      extendBody: true,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(30.0),
            topRight: Radius.circular(30.0),
          ),
          child: Obx(() => BottomNavigationBar(
                currentIndex: controller.selectedIndex.value,
                onTap: controller.changeTab,
                selectedItemColor: Colors.green[700],
                unselectedItemColor: Colors.grey,
                showUnselectedLabels: true,
                backgroundColor: Colors.white,
                elevation: 25,
                type: BottomNavigationBarType.fixed,
                selectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 10,
                ),
                items: [
                  _buildNavItem(
                    label: 'الرئيسية',
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home,
                    index: 0,
                  ),
                  _buildNavItem(
                    label: 'المزروعات',
                    icon: Icons.eco_outlined,
                    activeIcon: Icons.eco,
                    index: 1,
                  ),
                  _buildNavItem(
                    label: 'المنتجات',
                    icon: Icons.spa_outlined,
                    activeIcon: Icons.spa,
                    index: 2,
                  ),
                  _buildNavItem(
                    label: 'الملف الشخصي',
                    icon: Icons.person_outline,
                    activeIcon: Icons.person,
                    index: 3,
                  ),
                ],
              )),
        ),
      ),
      floatingActionButton: Container(
        height: 65,
        width: 65,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.green[700],
          boxShadow: [
            BoxShadow(
              color: Colors.green.withOpacity(0.3),
              spreadRadius: 2,
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: FloatingActionButton(
          backgroundColor: Colors.green[700],
          elevation: 0,
          onPressed: () {
            _showOperationsMenu(context);
          },
          child: const Icon(Icons.add, size: 35),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  BottomNavigationBarItem _buildNavItem({
    required String label,
    required IconData icon,
    required IconData activeIcon,
    required int index,
  }) {
    final isSelected = controller.selectedIndex.value == index;
    return BottomNavigationBarItem(
      icon: Column(
        children: [
          Icon(isSelected ? activeIcon : icon),
          const SizedBox(height: 2),
        ],
      ),
      label: label,
    );
  }

  void _showOperationsMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'العمليات',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
          _buildOperationItem(
            context: context,
            title: 'فحص تصنيف التربة',
            icon: Icons.search,
            color: Colors.teal,
            onTap: () => _showImageSourceDialog(context),
          ),


            const SizedBox(height: 20),
            _buildOperationItem(
              context: context,
              title: 'إضافة مزرعة جديدة',
              icon: Icons.add_circle,
              color: Colors.green[700]!,
              onTap: () {
                Navigator.pop(context);
                controller.showNewFarmDialog();
              },
            ),
            _buildOperationItem(
              context: context,
              title: 'مبيعات المزارع',
              icon: Icons.shopping_cart,
              color: Colors.blue[700]!,
              onTap: () {
                Navigator.pop(context);
                Get.to(() => FarmerSalesView());
              },
            ),
            _buildOperationItem(
              context: context,
              title: 'الطلبات', // تغيير النص من الإشعارات إلى الطلبات
              icon: Icons.shopping_bag, // تغيير الأيقونة من الجرس إلى أيقونة الطلبات
              color: Colors.blue, // يمكنك تغيير اللون إذا أردت
              onTap: () {
                Navigator.pop(context);
                if (!Get.isRegistered<ProductController>()) { // تغيير الكنترولر
                  Get.put(ProductController()); // استخدام كنترولر الطلبات بدلاً من الإشعارات
                }
                Get.to(() => const FarmerOrdersView()); // التوجيه إلى صفحة طلبات المزارع
              },
            ),
            _buildOperationItem(
              context: context,
              title: 'إدارة الحصاد',
              icon: Icons.agriculture,
              color: Colors.brown[600]!,
              onTap: () {
                Navigator.pop(context);
                Get.to(() => const HarvestView());
              },
            ),
          ],
        ),
      ),
    );
  }


  void _showImageSourceDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('اختر مصدر الصورة'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.camera_alt),
              title: Text('الكاميرا'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera, context);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_library),
              title: Text('المعرض'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery, context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source, BuildContext context) async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: source);

    if (image != null) {
      final controller = Get.find<SoilClassifierController>();
      await controller.classifySoil(image);

      // الانتقال إلى صفحة النتائج
      Get.to(() => SoilClassificationPage(imagePath: image.path));
    }
  }

  Widget _buildOperationItem({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: Colors.grey.shade200),
        ),
        tileColor: Colors.white,
      ),
    );
  }

  // دالة افتراضية لتحديث البيانات
  Future<void> _refreshData() async {
    await controller.fetchCropsData();
    await controller.fetchProfileData();

  }
  Widget _buildHomeTab(double screenHeight, double screenWidth) {
    return RefreshIndicator(
      onRefresh: () async{
        await NController.loadNotifications();
        await controller.fetchAccountData();
        await controller.fetchTransactions();
        await controller.calculateFarmsStatistics();

      },

    child: SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // بطاقة الرصيد المحدثة
            _buildWalletCard(screenHeight, screenWidth),

            const SizedBox(height: 30),
            // عنوان الإحصائيات
            const Text(
              'إحصائيات سريعة',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 15),

            // إحصائيات المزارع
            _buildStatisticsSection(),

            const SizedBox(height: 30),

            // المعاملات المالية
            _buildTransactionsSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildWalletCard(double screenHeight, double screenWidth) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF2E7D32),
            const Color(0xFF2E7D32),
            const Color(0xFF2E7D32),
          ],
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'رصيد المحفظة',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Obx(() => Row(
                    children: [
                      Text(
                        controller.balanceVisible.value
                            ? '${controller.balance.value} ريال'
                            : '••••••',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          controller.balanceVisible.value
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: Colors.white,
                        ),
                        onPressed: controller.toggleBalanceVisibility,
                      ),
                    ],
                  )),
                  Obx(() => Text(
                    'رقم الحساب: ${controller.accountNumber.value}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  )),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.account_balance_wallet,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),
          const Divider(color: Colors.white24, thickness: 1),
          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildWalletStat(
                title: 'الإيداعات',
                value: '${controller.totalDeposit.value} ريال',
                icon: Icons.arrow_downward,
                color: Colors.green[200]!,
              ),
              Container(height: 40, width: 1, color: Colors.white24),
              _buildWalletStat(
                title: 'السحوبات',
                value: '${controller.totalWithdraw.value} ريال',
                icon: Icons.arrow_upward,
                color: Colors.red[200]!,
              ),
            ],
          ),
          const SizedBox(height: 15),
          Center(
            child: TextButton.icon(
              onPressed: () {
                controller.toggleShowAllTransactions();
                Scrollable.ensureVisible(
                  _transactionsKey.currentContext!,
                  duration: Duration(milliseconds: 500),
                  curve: Curves.easeInOut,
                );
              },
              icon: const Icon(Icons.history, color: Colors.white),
              label: Obx(() => Text(
                controller.showAllTransactions.value
                    ? 'إخفاء السجل'
                    : 'عرض السجل',
                style: const TextStyle(color: Colors.white),
              )),
              style: TextButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletStat({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(color: Colors.white60, fontSize: 14),
            ),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ],
    );
  }
  // -- صفحة عرض المحاصيل الزراعية --
  // Widget _buildFarmsTab() {
  //   return Stack(
  //     children: [
  //       Column(
  //         crossAxisAlignment: CrossAxisAlignment.start,
  //         children: [
  //           const Text(
  //             'مزارعك وحقولك',
  //             style: TextStyle(
  //               fontSize: 22,
  //               fontWeight: FontWeight.bold,
  //               color: Color(0xFF333333),
  //             ),
  //           ),
  //           const SizedBox(height: 20),
  //           Expanded(
  //             child: Center(
  //               child: Column(
  //                 mainAxisAlignment: MainAxisAlignment.center,
  //                 children: [
  //                   Container(
  //                     padding: const EdgeInsets.all(20),
  //                     decoration: BoxDecoration(
  //                       color: Colors.green[50],
  //                       shape: BoxShape.circle,
  //                     ),
  //                     child: Icon(
  //                       Icons.eco,
  //                       size: 80,
  //                       color: Colors.green[400],
  //                     ),
  //                   ),
  //                   const SizedBox(height: 20),
  //                   const Text(
  //                     'ابدأ بإضافة مزرعة',
  //                     style: TextStyle(
  //                       fontSize: 20,
  //                       fontWeight: FontWeight.bold,
  //                     ),
  //                   ),
  //                   const SizedBox(height: 10),
  //                   Text(
  //                     'اضغط على زر + في الأسفل لإضافة مزرعة جديدة',
  //                     style: TextStyle(
  //                       fontSize: 16,
  //                       color: Colors.grey[600],
  //                     ),
  //                     textAlign: TextAlign.center,
  //                   ),
  //                 ],
  //               ),
  //             ),
  //           ),
  //         ],
  //       ),
  //     ],
  //   );
  // }

  Widget _buildFarmsTab() {
    final controller = Get.find<FarmerDashboardController>();

    return Obx(() {
      if (controller.isLoadingCrops.value) {
        return const Center(child: CircularProgressIndicator());
      }
      return RefreshIndicator(
          onRefresh: () async {
            await controller.fetchCropsData();
          },
          child: controller.growingCrops.isEmpty
              ? _buildEmptyFarmsState()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'المحاصيل النامية',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF333333),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount: controller.growingCrops.length,
                        itemBuilder: (context, index) {
                          final crop = controller.growingCrops[index];
                          return _buildGrowingCropCard(crop);
                        },
                      ),
                    ),
                  ],
          ),
      );
    });
  }

  Widget _buildGrowingCropCard(Map<String, dynamic> crop) {
    return Card(
      margin: EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Get.find<FarmerDashboardController>().showGrowingCropDetails(crop),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              // صورة المحصول
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: crop['plant']['image'] != null
                    ? Image.network(
                  crop['plant']['image'],
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _buildPlaceholderImage(),
                )
                    : _buildPlaceholderImage(),
              ),
              SizedBox(width: 16),
              // معلومات المحصول
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      crop['crop_name'] ?? 'بدون اسم',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      crop['plant']['plant_name'] ?? 'بدون اسم نبات',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                        SizedBox(width: 4),
                        Text(
                          'زرع في: ${crop['planting_date']}',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                    SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.water_drop, size: 16, color: Colors.blue),
                        SizedBox(width: 4),
                        Text(
                          'الري التالي: ${crop['next_watering_date']}',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // حالة المحصول
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'ينمو',
                  style: TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _buildPlaceholderImage() {
    return Container(
      width: 80,
      height: 80,
      color: Colors.grey[200],
      child: Icon(Icons.photo, size: 40, color: Colors.grey[400]),
    );
  }



  Widget _buildEmptyFarmsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.green[50],
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.eco,
              size: 80,
              color: Colors.green[400],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'لا يوجد محاصيل نامية حالياً',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'اضغط على زر + في الأسفل لإضافة مزرعة جديدة',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }








  Widget _buildStatisticsSection() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                title: 'إجمالي المزارع',
                value: controller.totalFarms.value.toString(),
                icon: Icons.agriculture,
                color: Colors.green[700]!,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: _buildStatCard(
                title: 'المحاصيل النامية',
                value: controller.growingFarms.value.toString(),
                icon: Icons.eco,
                color: Colors.green[500]!,
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                title: 'المحاصيل التالفة',
                value: controller.failedFarms.value.toString(),
                icon: Icons.warning_amber_rounded, // تغيير الأيقونة لتتناسب مع المحتوى
                color: Colors.red[600]!, // تغيير اللون إلى الأحمر للإشارة للخطر
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: _buildStatCard(
                title: 'عمليات الحصاد',
                value: controller.harvestedFarms.value.toString(),
                icon: Icons.inventory_2,
                color: Colors.orange[700]!,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }
  )
  {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionsSection() {
    return Column(
      key: _transactionsKey, // إضافة المفتاح هنا
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'المعاملات المالية',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
        const SizedBox(height: 15),
        Obx(() {
          if (controller.isLoadingTransactions.value) {
            return const Center(child: CircularProgressIndicator());
          }

          if (controller.transactions.isEmpty) {
            return const Center(child: Text('لا توجد معاملات مالية'));
          }

          return Column(
            children: [
              _buildTransactionsList(
                itemCount: controller.showAllTransactions.value
                    ? controller.transactions.length
                    : 3,
              ),
              if (!controller.showAllTransactions.value &&
                  controller.transactions.length > 3)
                TextButton(
                  onPressed: () {
                    controller.toggleShowAllTransactions();
                  },
                  child: const Text('عرض المزيد'),
                ),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildTransactionsList({required int itemCount}) {
    return AnimatedSize(
      duration: Duration(milliseconds: 300),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 10,
              spreadRadius: 5,
            ),
          ],
        ),
        child: ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: itemCount,
          itemBuilder: (context, index) {
            if (index >= controller.transactions.length) {
              return SizedBox(); // أو أي widget بديل
            }
            final transaction = controller.transactions[index];
            final isDeposit = transaction['type'] == 'إيداع';

            return Column(
              children: [
                ListTile(
                  title: Text(
                    transaction['type'],
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isDeposit ? Colors.green[700] : Colors.red[700],
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (transaction['description'] != null)
                        Text(transaction['description']),
                      Text(
                        transaction['date'],
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  trailing: Text(
                    '${isDeposit ? '+' : '-'} ${transaction['amount']} ريال',
                    style: TextStyle(
                      color: isDeposit ? Colors.green[600] : Colors.red[600],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: (isDeposit ? Colors.green[600] : Colors.red[600])!
                          .withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isDeposit ? Icons.arrow_downward : Icons.arrow_upward,
                      color: isDeposit ? Colors.green[600] : Colors.red[600],
                      size: 20,
                    ),
                  ),
                ),
                if (index < itemCount - 1) Divider(height: 1), // إضافة Divider يدويًا
              ],
            );
          },
        ),
      ),
    );
  }


  //المنتجات الخاصة بالمزارع
  Widget _buildProductsTab() {
    final controller = Get.find<FarmerDashboardController>();

    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      final displayedProducts = controller.getFilteredProducts();

      return Column(
        children: [
          // شريط الفلترة (يظهر دائماً)
          _buildFilterBar(controller),

          const SizedBox(height: 16),

          // إحصاءات المنتجات (تظهر دائماً)
          _buildProductsStats(controller),

          const SizedBox(height: 16),

          // قائمة المنتجات أو الرسالة
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => controller.fetchFarmerProducts(),
              child: displayedProducts.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.inventory_2, size: 60, color: Colors.grey[400]),
                    const SizedBox(height: 20),
                    Text(
                      controller.filterType.value == 'الكل'
                          ? 'لا توجد منتجات متاحة حالياً'
                          : 'لا توجد منتجات في هذه الفئة',
                      style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                    ),
                  ],
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: displayedProducts.length,
                itemBuilder: (context, index) {
                  return _buildProductCard(displayedProducts[index], controller);
                },
              ),
            ),
          ),
        ],
      );
    });
  }

// شريط الفلترة
  Widget _buildFilterBar(FarmerDashboardController controller) {
    return SizedBox(
      height: 60,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: controller.filterOptions.length,
        itemBuilder: (context, index) {
          final option = controller.filterOptions[index];
          return Obx(() {
            final isSelected = controller.filterType.value == option;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FilterChip(
                label: Text(option),
                selected: isSelected,
                onSelected: (_) => controller.setFilter(option),
                selectedColor: Colors.green[100],
                checkmarkColor: Colors.green,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.green : Colors.grey[700],
                  fontWeight: FontWeight.bold,
                ),
                avatar: Icon(
                  controller.getFilterIcon(option),
                  color: isSelected ? Colors.green : Colors.grey,
                ),
              ),
            );
          });
        },
      ),
    );
  }

// إحصاءات المنتجات
  Widget _buildProductsStats(FarmerDashboardController controller) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem(
              Icons.inventory,
              'المنتجات',
              controller.productsCount.value.toString(),
              Colors.blue,
            ),
            _buildStatItem(
              Icons.check_circle,
              'متاحة',
              controller.availableProductsCount.value.toString(),
              Colors.green,
            ),
            _buildStatItem(
              Icons.person,
              'المزارع',
              controller.farmerName.value,
              Colors.orange,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String title, String value, Color color) {
    return Column(
      children: [
        Icon(icon, size: 30, color: color),
        const SizedBox(height: 8),
        Text(title, style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

// كرت المنتج
  Widget _buildProductCard(Map<String, dynamic> product, FarmerDashboardController controller) {
    final harvestDate = product['created_at'] != null
        ? DateTime.tryParse(product['created_at']) ?? DateTime.now()
        : DateTime.now();

    final expiryDate = product['expiration_date'] != null
        ? DateTime.tryParse(product['expiration_date']) ?? DateTime.now().add(const Duration(days: 30))
        : DateTime.now().add(const Duration(days: 30));

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // صورة المنتج واسمه (باستخدام ConstrainedBox لمنع التجاوز)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 100),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // صورة المنتج (ثابتة ولكن مع حدود آمنة)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 100,
                      height: 100,
                      color: Colors.grey[200],
                      child: Image.network(
                        product['image'] ?? 'https://via.placeholder.com/100',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, size: 40),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  // معلومات المنتج الأساسية (مع Expanded و Flexible)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              controller.getProductTypeIcon(product['category_id']),
                              color: controller.getProductTypeColor(product['category_id']),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                product['name'] ?? 'غير معروف',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        // الكمية والسعر (مع Wrap بدلاً من Row إذا احتاج الأمر)
                        Wrap(
                          spacing: 16,
                          children: [
                            _buildInfoItem(
                              Icons.scale,
                              '${product['quantity']} ${product['unit']}',
                              Colors.blueGrey,
                            ),
                            _buildInfoItem(
                              Icons.attach_money,
                              '${product['unit_price']} ريال',
                              Colors.green,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // تاريخ الحصاد والانتهاء (باستخدام Wrap للمرونة)
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _buildDateInfo(
                  'تاريخ الحصاد',
                  _formatDate(harvestDate),
                  Icons.date_range,
                  Colors.blue,
                ),
                _buildDateInfo(
                  'تاريخ الانتهاء',
                  _formatDate(expiryDate),
                  Icons.event_busy,
                  Colors.red,
                ),
              ],
            ),

            const SizedBox(height: 12),

            // زر البيع المباشر (ثابت ولكن بأمان)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.shopping_cart),
                label: const Text('البيع المباشر'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () {
                  controller.showSaleDialog(product);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String text, Color color, {bool isSmallScreen = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: isSmallScreen ? 16 : 18, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: isSmallScreen ? 12 : 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateInfo(String title, String date, IconData icon, Color color, {bool isSmallScreen = false}) {
    return Container(
      constraints: BoxConstraints(minWidth: isSmallScreen ? 120 : 140),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: isSmallScreen ? 10 : 12,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(icon, size: isSmallScreen ? 14 : 16, color: color),
              const SizedBox(width: 4),
              Text(
                date,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: isSmallScreen ? 12 : 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(dynamic dateInput) {
    try {
      DateTime date;

      if (dateInput is DateTime) {
        date = dateInput;
      } else if (dateInput is String) {
        date = DateTime.parse(dateInput);
      } else {
        return 'تاريخ غير معروف';
      }

      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return 'تاريخ غير صالح';
    }
  }

  Widget _buildProfileTab() {
    return Obx(() {
      if (controller.isLoading.value) {
        return Center(child: CircularProgressIndicator());
      }

      return RefreshIndicator(
          onRefresh: () async{

            await controller.fetchProfileData();
          },

          child:  SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // بطاقة المعلومات الشخصية
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.1),
                        blurRadius: 10,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // صورة البروفايل مع زر التعديل
                      Stack(
                        children: [
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.blue[50],
                              image: controller.userImage.value.isNotEmpty
                                  ? DecorationImage(
                                image: NetworkImage(controller.userImage.value),
                                fit: BoxFit.cover,
                              )
                                  : null,
                            ),
                            child: controller.userImage.value.isEmpty
                                ? Icon(
                              Icons.person,
                              size: 60,
                              color: Colors.teal[400],
                            )
                                : null,
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: PopupMenuButton<String>(
                              icon: Container(
                                padding: EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.teal,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                                child: Icon(
                                  Icons.camera_alt,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              onSelected: (value) {
                                if (value == 'update') {
                                  controller.updateProfileImage();
                                } else if (value == 'delete') {
                                  Get.defaultDialog(
                                    title: 'حذف الصورة',
                                    middleText: 'هل أنت متأكد من حذف صورتك الشخصية؟',
                                    textConfirm: 'نعم',
                                    textCancel: 'لا',
                                    confirmTextColor: Colors.white,
                                    onConfirm: () {
                                      Get.back();
                                      controller.deleteProfileImage();
                                    },
                                  );
                                }
                              },
                              itemBuilder: (BuildContext context) => [
                                const PopupMenuItem(
                                  value: 'update',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit, color: Colors.teal),
                                      SizedBox(width: 10),
                                      Text('تغيير الصورة'),
                                    ],
                                  ),
                                ),
                                if (controller.userImage.value.isNotEmpty)
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(Icons.delete, color: Colors.red),
                                        SizedBox(width: 10),
                                        Text('حذف الصورة'),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),


                      // معلومات المستخدم
                      _buildProfileInfoItem(
                        icon: Icons.person,
                        label: 'الاسم',
                        value: controller.userName.value.isNotEmpty
                            ? controller.userName.value
                            : 'غير محدد',
                      ),
                      _buildProfileInfoItem(
                        icon: Icons.email,
                        label: 'البريد الإلكتروني',
                        value: controller.email.value.isNotEmpty
                            ? controller.email.value
                            : 'غير محدد',
                      ),
                      _buildProfileInfoItem(
                        icon: Icons.phone,
                        label: 'رقم الهاتف',
                        value: controller.phoneNumber.value.isNotEmpty
                            ? controller.phoneNumber.value
                            : 'غير محدد',
                      ),
                      _buildProfileInfoItem(
                        icon: Icons.location_on,
                        label: 'المنطقة',
                        value: controller.area.value.isNotEmpty
                            ? controller.area.value
                            : 'غير محدد',
                      ),
                      if (controller.userType.value == 'farmer')
                        _buildProfileInfoItem(
                          icon: Icons.account_balance,
                          label: 'رقم الحساب',
                          value: controller.accountNumber.value.isNotEmpty
                              ? controller.accountNumber.value
                              : 'غير محدد',
                        ),
                    ],
                  ),
                ),

                SizedBox(height: 20),

                // أزرار الإجراءات
                Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => _showEditProfileDialog(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        minimumSize: Size(double.infinity, 50),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.edit, color: Colors.white),
                          SizedBox(width: 10),
                          Text(
                            'تعديل البيانات',
                            style: TextStyle(color: Colors.white, fontSize: 16),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 10),

                    OutlinedButton(
                      onPressed: () async {
                        Get.offAllNamed('/login');
                      },
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        minimumSize: Size(double.infinity, 50),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.logout, color: Colors.red),
                          SizedBox(width: 10),
                          Text(
                            'تسجيل الخروج',
                            style: TextStyle(color: Colors.red, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
    });
  }

// دالة مساعدة لعناصر معلومات البروفايل )
  Widget _buildProfileInfoItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: Colors.teal, size: 24),
          SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  // دالة لعرض نافذة تعديل البيانات
  void _showEditProfileDialog() {

    final usernameController = TextEditingController(text: controller.userName.value);
    final phoneController = TextEditingController(text: controller.phoneNumber.value);


    Get.dialog(
      AlertDialog(
        title: Text('تعديل البيانات الشخصية'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: usernameController,
                decoration: InputDecoration(
                  labelText: 'اسم المستخدم',
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 15),
              TextField(
                controller: phoneController,
                decoration: InputDecoration(
                  labelText: 'رقم الهاتف',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('إلغاء'),
          ),
          ElevatedButton(

            onPressed: () async {
              Get.back();

              await controller.updateProfileData(
                username: usernameController.text,
                phoneNumber: phoneController.text,

              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),

            ),
            child: Text('حفظ التغييرات'),
          ),
        ],
      ),
    );
  }
}
