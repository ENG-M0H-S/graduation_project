import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../farmer_dashboard/controllers/farmer_dashboard_controller.dart';
import '../controllers/order_tracking_controller.dart';



class OrderTrackingView extends GetView<OrderTrackingController> {
  const OrderTrackingView({Key? key}) : super(key: key);

  String _formatDateTime(String? dateTimeString) {
    if (dateTimeString == null) return 'N/A';
    try {
      final dateTime = DateTime.parse(dateTimeString);
      return DateFormat('yyyy/MM/dd hh:mm a').format(dateTime);
    } catch (e) {
      return dateTimeString;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_bag, color: Colors.white),
            SizedBox(width: 8),
            Text('طلباتي'),
          ],
        ),
        centerTitle: true,
        backgroundColor: Colors.blue,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: controller.fetchOrders,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await controller.fetchOrders();
        },
        child: Column(
          children: [
          // Filter chips section
          _buildFilterChips(),
          const SizedBox(height: 8),
          // Orders list
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }

              if (controller.errorMessage.value.isNotEmpty) {
                return Center(
                  child: Text(
                    controller.errorMessage.value,
                    style: const TextStyle(color: Colors.red),
                  ),
                );
              }

              if (controller.filteredOrders.isEmpty) {
                return _buildEmptyState();
              }

              return ListView.builder(
                padding: const EdgeInsets.all(8.0),
                itemCount: controller.filteredOrders.length,
                itemBuilder: (context, index) {
                  final order = controller.filteredOrders[index];
                  return _buildOrderCard(context, order);
                },
              );
            }),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return Container(
      color: Colors.blue[50],
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Obx(() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('الكل'),
              selected: controller.currentFilter.value == 'الكل',
              onSelected: (_) => controller.applyFilter('الكل'),
              selectedColor: Colors.blue[100],
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('قيد التنفيذ'),
              selected: controller.currentFilter.value == 'قيد التنفيذ',
              onSelected: (_) => controller.applyFilter('قيد التنفيذ'),
              selectedColor: Colors.blue[100],
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('مكتمل'),
              selected: controller.currentFilter.value == 'مكتمل',
              onSelected: (_) => controller.applyFilter('مكتمل'),
              selectedColor: Colors.blue[100],
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('ملغى'),
              selected: controller.currentFilter.value == 'ملغى',
              onSelected: (_) => controller.applyFilter('ملغى'),
              selectedColor: Colors.blue[100],
            ),
            const SizedBox(width: 8),
          ],
        ),
      )),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.shopping_bag_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 20),
          Text(
            'لا توجد طلبات لعرضها',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40.0),
            child: Text(
              'سيتم عرض طلباتك هنا بمجرد قيامك بعمل طلب جديد',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, Map<String, dynamic> order) {
    final status = order['status_display'] ?? 'غير معروف';
    final statusColor = _getStatusColor(status);
    final isPending = status == 'قيد التنفيذ';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'طلب #${order['id'] ?? 'N/A'}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: statusColor.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Text(
                status,
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Text(
              'تاريخ الطلب: ${_formatDateTime(order['order_date'])}',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 4),
            Text(
              'المجموع: ${order['total_price']}ريال',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        children: [
          const Divider(height: 1, thickness: 1),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Order Summary Section
                _buildSectionTitle('معلومات الطلب'),
                _buildDetailItem('رقم الطلب:', '${order['id'] ?? 'N/A'}'),
                _buildDetailItem('تاريخ الطلب:', _formatDateTime(order['order_date'])),
                _buildDetailItem('حالة الطلب:', status, valueColor: statusColor),
                _buildDetailItem('المجموع:', '${order['total_price']} ريال'),

                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),

                // Products Section
                _buildSectionTitle('المنتجات'),
                _buildProductsTableHeader(),
                const SizedBox(height: 8),

                ...order['products'].map<Widget>((product) {
                  return _buildProductItem(product);
                }).toList(),

                // Action Buttons (only for pending orders)
                if (isPending) ...[
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  _buildActionButtons(context, order['id'].toString()),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

// Helper Widget for Section Titles
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.blue,
        ),
      ),
    );
  }

// Helper Widget for Detail Items
  Widget _buildDetailItem(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                color: valueColor ?? Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

// Helper Widget for Products Table Header
  Widget _buildProductsTableHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              'المنتج',
              style: TextStyle(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: Text(
              'الكمية',
              style: TextStyle(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: Text(
              'السعر',
              style: TextStyle(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: Text(
              'رقم المزارع',
              style: TextStyle(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

// Helper Widget for Product Items
  Widget _buildProductItem(Map<String, dynamic> product) {
    final ordercontroller = Get.find<OrderTrackingController>();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[200]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          // Product Name
          Expanded(
            flex: 2,
            child: Text(
              product['product_name'] ?? 'غير معروف',
              style: const TextStyle(fontWeight: FontWeight.w500),
              textAlign: TextAlign.center,
            ),
          ),

          // Quantity
          Expanded(
            child: Text(
              '${product['quantity']} ${ordercontroller.translateUnit(product['unit'])}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13),
            ),
          ),

          // Price
          Expanded(
            child: Text(
              '${product['unit_price']} ريال',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13),
            ),
          ),

          // Farmer
          Expanded(
            child: Text(
              product['farmer_phone']?.toString() ?? 'غير متوفر',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

// Helper Widget for Action Buttons
  Widget _buildActionButtons(BuildContext context, String orderId) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildActionButton(
          context,
          Icons.check_circle_outline,
          'تأكيد',
          Colors.green,
          onPressed: () => controller.showConfirmationDialog(orderId, true),
        ),
        _buildActionButton(
          context,
          Icons.cancel_outlined,
          'إلغاء',
          Colors.red,
          onPressed: () => controller.showConfirmationDialog(orderId, false),
        ),
        _buildActionButton(
          context,
          Icons.report_problem_outlined,
          'مشكلة',
          Colors.orange,
          onPressed: () {
            Get.back(); // إغلاق الدايلوج الحالي إذا كان مفتوحاً
            controller.showReportDialog(orderId); // استدعاء مودال الإبلاغ
          },
        ),
      ],
    );
  }

  Widget _buildActionButton(
      BuildContext context,
      IconData icon,
      String label,
      Color color, {
        required VoidCallback onPressed,
      }) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'قيد التنفيذ': return Colors.orange;
      case 'مكتمل': return Colors.green;
      case 'ملغي': return Colors.red;
      default: return Colors.grey;
    }
  }
}