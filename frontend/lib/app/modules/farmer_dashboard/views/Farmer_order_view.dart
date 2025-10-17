import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controllers/product_controller.dart';

class FarmerOrdersView extends GetView<ProductController> {
  const FarmerOrdersView({Key? key}) : super(key: key);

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
            Text('طلبات المزارع'),
          ],
        ),
        centerTitle: true,
        backgroundColor: Colors.green,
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
      color: Colors.green[50],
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
              selectedColor: Colors.green[100],
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('قيد التنفيذ'),
              selected: controller.currentFilter.value == 'قيد التنفيذ',
              onSelected: (_) => controller.applyFilter('قيد التنفيذ'),
              selectedColor: Colors.green[100],
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('مكتمل'),
              selected: controller.currentFilter.value == 'مكتمل',
              onSelected: (_) => controller.applyFilter('مكتمل'),
              selectedColor: Colors.green[100],
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('ملغى'),
              selected: controller.currentFilter.value == 'ملغى',
              onSelected: (_) => controller.applyFilter('ملغى'),
              selectedColor: Colors.green[100],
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
              'سيتم عرض الطلبات التي تحتوي على منتجاتك هنا',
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
    final isPending = status == 'قيد التنفيذ'; // تحديد إذا كانت الحالة "قيد التنفيذ"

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
              'المجموع: ${order['total_price']} ريال',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'العميل: ${order['customer_name'] ?? 'غير معروف'}',
              style: const TextStyle(color: Colors.grey),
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
                _buildDetailItem('اسم العميل:', order['customer_name'] ?? 'غير معروف'),

                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),

                // Products Section
                _buildSectionTitle('منتجاتي في الطلب'),
                if (order['products'] != null && order['products'].isNotEmpty) ...[
                  _buildProductsTableHeader(),
                  const SizedBox(height: 8),
                  ...order['products'].map<Widget>((product) {
                    return _buildProductItem(product);
                  }).toList(),
                ] else ...[
                  const Text('لا توجد منتجات في هذا الطلب',
                      style: TextStyle(color: Colors.grey)),
                ],

                // Report Button (only for pending orders)
                if (isPending) ...[
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  _buildReportButton(context, order['id'].toString()),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.green,
        ),
      ),
    );
  }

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
        ],
      ),
    );
  }

  Widget _buildProductItem(Map<String, dynamic> product) {
    final controller = Get.find<ProductController>();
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
              '${product['quantity']} ${controller.translateUnit(product['unit'])}',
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
        ],
      ),
    );
  }

  Widget _buildReportButton(BuildContext context, String orderId) {
    return Center(
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: Colors.orange,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        onPressed: () {
          controller.showReportDialog(orderId);
        },
        icon: const Icon(Icons.report_problem_outlined, size: 20),
        label: const Text('الإبلاغ عن مشكلة'),
      ),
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