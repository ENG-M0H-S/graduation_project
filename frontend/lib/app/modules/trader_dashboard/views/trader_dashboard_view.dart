import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../farmer_dashboard/controllers/weather_controller.dart';
import '../../farmer_dashboard/views/weather_view.dart';
import '../controllers/notifications_controller.dart';
import '../controllers/order_tracking_controller.dart';
import '../controllers/trader_dashboard_controller.dart';
import 'marchant_inventory_view.dart';
import 'market_view.dart';
import 'notifications_view.dart';
import 'order_tracking_view.dart';

class TraderDashboardView extends GetView<TraderDashboardController> {
  TraderDashboardView({Key? key}) : super(key: key);
  final OrderTrackingController orderController = Get.put(OrderTrackingController());
  final TraderNotificationsController NController = Get.put(TraderNotificationsController());

  GlobalKey _transactionsKey = GlobalKey();
  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(screenHeight * 0.07),
        child: AppBar(
          backgroundColor: Colors.blue[700],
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
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: Image.network(
                            controller.userImage.value,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Icon(Icons.person, color: Colors.blue[700]),
                          ),
                        ),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'مرحبا أخي التاجر ${controller.userName.value}',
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
                    if (!Get.isRegistered<TraderNotificationsController>()) {
                      Get.put(TraderNotificationsController());
                    }
                    Get.to(() => const TraderNotificationsView());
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
              color: Colors.blue[700],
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
              child: Obx(() => IndexedStack(
                    index: controller.selectedIndex.value,
                    children: [
                      _buildHomeTab(screenHeight, screenWidth),
                      MarketView(),
                      _buildWalletTab(screenHeight, screenWidth),
                      _buildProfileTab(),
                    ],
                  )),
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
                selectedItemColor: Colors.blue[700],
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
                    label: 'السوق',
                    icon: Icons.shopping_basket_outlined,
                    activeIcon: Icons.shopping_basket,
                    index: 1,
                  ),
                  _buildNavItem(
                    label: 'المحفظة',
                    icon: Icons.account_balance_wallet_outlined,
                    activeIcon: Icons.account_balance_wallet,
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
      floatingActionButton: Material(
        type: MaterialType.transparency,
        child: Container(
          height: 65,
          width: 65,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.blue[700],
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withOpacity(0.3),
                spreadRadius: 2,
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: FloatingActionButton(
            backgroundColor: Colors.transparent,
            elevation: 0,
            onPressed: () {
              _showOperationsMenu(context);
            },
            child: const Icon(Icons.add, size: 35),
          ),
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
              title: 'مخزوني',
              icon: Icons.inventory,
              color: Colors.green,
              onTap: () {
                Navigator.pop(context);
                Get.to(() => MerchantInventoryScreen());
              },
            ),
            _buildOperationItem(
              context: context,
              title: 'تتبع الطلبات',
              icon: Icons.local_shipping,
              color: Colors.purple[600]!,
              onTap: () {
                Navigator.pop(context); // Close the bottom sheet first
                Get.to(() => OrderTrackingView()); // Ensure this calls the navigation method
              },
            ),
          ],
        ),
      ),
    );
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

  Widget _buildHomeTab(double screenHeight, double screenWidth) {
    return RefreshIndicator(
      onRefresh: () async {
        // استدعاء دوال التحديث لكل البيانات
        await controller.refreshAllData();
        await orderController.fetchOrders();
        await NController.loadNotifications();
      },
      child: SingleChildScrollView(
        physics: AlwaysScrollableScrollPhysics(),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // بطاقة الرصيد المحدثة
          _buildWalletCard(screenHeight, screenWidth),

          const SizedBox(height: 30),
          // عنوان الطلبات
          const Text(
            'الطلبات الأخيرة',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 15),

          // بطاقات الطلبات الأخيرة
          _buildRecentOrdersSection(),

          const SizedBox(height: 30),

          // قسم الإحصائيات
          _buildStatisticsSection(),
        ],
      ),
     ),
   );
  }

  Widget _buildRecentOrdersSection() {
    final OrderTrackingController orderController = Get.find<OrderTrackingController>();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [/*...*/],
      ),
      child: Obx(() {
        if (orderController.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        final orders = orderController.recentOrders;

        if (orders.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                Icon(Icons.shopping_cart_outlined, size: 60, color: Colors.blue[300]),
                const SizedBox(height: 10),
                const Text(
                  'لا توجد طلبات حديثة',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                Text(
                  'ستظهر طلباتك الأخيرة هنا',
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
                TextButton(
                  child: const Text('تحديث البيانات'),
                  onPressed: () => orderController.fetchOrders(),
                ),
              ],
            ),
          );
        }

        return Column(
          children: [
            ...orders.map((order) => _buildOrderTile(order, orderController)).toList(),
            if (orderController.allOrders.length > 3)
              TextButton(
                child: const Text('عرض جميع الطلبات'),
                onPressed: () => Get.to(() => OrderTrackingView()),
              ),
          ],
        );
      }),
    );
  }

  Widget _buildOrderTile(Map<String, dynamic> order, OrderTrackingController controller) {
    return ListTile(
      title: Text('طلب #${order['id']} - ${order['products']} منتجات',
          style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text('${order['date']} ',
          style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      trailing: Text('${order['total']} ريال',
          style: TextStyle(color: Colors.blue[700], fontWeight: FontWeight.bold)),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _getStatusColor(order['status']).withOpacity(0.2),
          shape: BoxShape.circle,
        ),
        child: Icon(
          _getStatusIcon(order['status']),
          color: _getStatusColor(order['status']),
          size: 20,
        ),
      ),
      onTap: () => controller.showOrderDetails(order['full_data']),
    );
  }


  Widget _buildStatisticsSection() {
    return GetX<OrderTrackingController>(
      builder: (controller) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'إحصائيات الطلبات',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    title: 'إجمالي الطلبات',
                    value: controller.totalOrders.toString(),
                    icon: Icons.shopping_cart,
                    color: Colors.blue[700]!,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: _buildStatCard(
                    title: 'المكتملة',
                    value: controller.completedOrders.toString(),
                    icon: Icons.check_circle,
                    color: Colors.green[700]!,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    title: 'قيد التنفيذ',
                    value: controller.pendingOrders.toString(),
                    icon: Icons.hourglass_bottom,
                    color: Colors.orange[700]!,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: _buildStatCard(
                    title: 'الملغاة',
                    value: controller.canceledOrders.toString(),
                    icon: Icons.cancel,
                    color: Colors.red[700]!,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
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

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'pending':
        return Icons.pending;
      case 'completed':
        return Icons.check_circle;
      case 'canceled':
        return Icons.cancel;
      default:
        return Icons.help_outline;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.amber;
      case 'completed':
        return Colors.green;
      case 'canceled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget _buildWalletTab(double screenHeight, double screenWidth) {
    return RefreshIndicator(
      onRefresh: () async {
        await controller.refreshAllData();
      },

      child: SingleChildScrollView(
      physics: AlwaysScrollableScrollPhysics(),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // بطاقة الرصيد المحدثة
          _buildWalletCard(screenHeight, screenWidth),

          const SizedBox(height: 30),

          // قسم المعاملات المالية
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
            Colors.blue[800]!,
            Colors.blue[700]!,
            Colors.blue[600]!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.3),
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
                // الانتقال إلى تبويب المحفظة (index 2)
                controller.changeTab(2);
              },
              icon: const Icon(Icons.history, color: Colors.white),
              label: const Text(
                'عرض السجل',
                style: TextStyle(color: Colors.white),
              ),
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
                            color: Colors.blue[400],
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
                                color: Colors.blue,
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
                                    Icon(Icons.edit, color: Colors.blue),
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
                    if (controller.userType.value == 'merchant')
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
                      backgroundColor: Colors.blue,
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

// دالة مساعدة لعناصر معلومات البروفايل (تبقى كما هي)
  Widget _buildProfileInfoItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue, size: 24),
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
              backgroundColor: Colors.blue,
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
