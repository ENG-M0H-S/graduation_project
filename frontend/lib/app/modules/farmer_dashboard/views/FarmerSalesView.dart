import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';

import '../controllers/farmer_dashboard_controller.dart';

class FarmerSalesView extends StatelessWidget {
  final FarmerDashboardController controller = Get.find();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تقارير المبيعات'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => controller.fetchFilteredSales(),
          ),
        ],
      ),
      body: Column(
        children: [
          // رأس الفلترة والإحصائيات
          _buildFilterHeader(),

          // قائمة المبيعات
          Expanded(
            child: Obx(() {
              if (controller.isLoadingSales.value) {
                return const Center(child: CircularProgressIndicator());
              }

              if (controller.farmerSales.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.shopping_cart_outlined, size: 60, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      const Text('لا توجد مبيعات في هذه الفترة'),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () => controller.fetchFilteredSales(),
                child: ListView.separated(
                  padding: const EdgeInsets.only(bottom: 20),
                  itemCount: controller.farmerSales.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, index) {
                    return _buildSaleItem(controller.farmerSales[index]);
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // الجزء العلوي من الواجهة
  Widget _buildFilterHeader() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // شريط الفلترة
          SizedBox(
            height: 60,
            child: Obx(() => ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: controller.timeFilters.length,
              itemBuilder: (_, index) {
                final filter = controller.timeFilters[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: controller.selectedTimeFilter.value == filter,
                    onSelected: (_) => controller.applyTimeFilter(filter),
                    selectedColor: Colors.green[100],
                    labelStyle: TextStyle(
                      color: controller.selectedTimeFilter.value == filter
                          ? Colors.green[800]
                          : Colors.grey[600],
                    ),
                  ),
                );
              },
            )),
          ),

          // بطاقة الإحصائيات
          _buildStatsCard(),
        ],
      ),
    );
  }

  Widget _buildStatsCard() {
    return Obx(() => Card(
      margin: const EdgeInsets.all(16),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: IntrinsicHeight(
          child: Row(
            children: [
              _buildStatItem('المبيعات', Icons.shopping_cart, controller.totalSalesCount),
              const VerticalDivider(),
              _buildStatItem('الإيرادات بالريال', Icons.attach_money, controller.totalSalesValue),
              const VerticalDivider(),
              _buildStatItem('العملاء', Icons.people, controller.uniqueCustomersCount),
            ],
          ),
        ),
      ),
    ));
  }

  Widget _buildStatItem(String title, IconData icon, dynamic value) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Colors.green[600], size: 24),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            value is double ? value.toStringAsFixed(2) : value.toString(),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildSaleItem(Map<String, dynamic> sale) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[100]!),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // صورة المنتج
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  sale['product_image'] ?? 'https://via.placeholder.com/60',
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 60,
                    height: 60,
                    color: Colors.grey[200],
                    child: const Icon(Icons.shopping_basket),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // تفاصيل المنتج
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sale['product_name'] ?? 'غير معروف',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.scale, size: 16, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Text(
                          '${sale['quantity']} ${controller.translateUnit(sale['unit'])}',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Icon(Icons.person, size: 16, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Text(
                          sale['customer_name'] ?? 'غير معروف',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // السعر والتاريخ
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${sale['total_price']} ريال',
                    style: TextStyle(
                      color: Colors.green[700],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formatDate(sale['sold_at']),
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }


}

String _formatDate(String dateString) {
  try {
    final date = DateTime.parse(dateString);
    return '${date.day}/${date.month}/${date.year}';
  } catch (e) {
    return dateString;
  }
}