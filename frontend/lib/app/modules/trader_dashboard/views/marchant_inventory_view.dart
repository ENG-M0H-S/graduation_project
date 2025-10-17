import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import '../../../core/models/Inventory_Models.dart';
import '../controllers/merchant_Inventory_controller.dart';

class MerchantInventoryScreen extends StatelessWidget {
  final MerchantInventoryController controller = Get.put(MerchantInventoryController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المخزون الخاص بي'),
        backgroundColor: Colors.blue[800],
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => controller.fetchMerchantInventory(),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.hasError.value) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 60, color: Colors.red),
                const SizedBox(height: 20),
                const Text('حدث خطأ في جلب البيانات', style: TextStyle(fontSize: 18)),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => controller.fetchMerchantInventory(),
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          );
        }

        return _buildInventoryTab();
      }),
    );
  }

  Widget _buildInventoryTab() {
    return Column(
      children: [
        // شريط الفلترة المعدل
        _buildFilterBar(),

        const SizedBox(height: 16),

        // إحصاءات المخزون
        _buildInventoryStats(),

        const SizedBox(height: 16),

        // قائمة المنتجات
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => controller.fetchMerchantInventory(),
            child: Obx(() {
              final displayedItems = controller.getFilteredItems();

              if (displayedItems.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inventory, size: 60, color: Colors.grey[400]),
                      const SizedBox(height: 20),
                      Text(
                        controller.filterType.value == 'الكل'
                            ? 'لا توجد منتجات متاحة في المخزون'
                            : 'لا توجد منتجات متاحة في هذه الفئة',
                        style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: displayedItems.length,
                itemBuilder: (context, index) {
                  return _buildInventoryCard(displayedItems[index]);
                },
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterBar() {
    return Obx(() {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: controller.filterOptions.map((option) {
            final isSelected = controller.filterType.value == option;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: ChoiceChip(
                label: Text(option),
                selected: isSelected,
                onSelected: (_) => controller.setFilter(option),
                selectedColor: Colors.blue[100],
                labelStyle: TextStyle(
                  color: isSelected ? Colors.blue : Colors.grey[700],
                ),
                avatar: Icon(
                  controller.getCategoryIcon(option), // نستخدم الاسم العربي مباشرة
                  color: isSelected
                      ? controller.getCategoryColor(option) // نستخدم الاسم العربي مباشرة
                      : Colors.grey,
                ),
              ),
            );
          }).toList(),
        ),
      );
    });
  }

  Widget _buildInventoryStats() {
    return Obx(() {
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
                'إجمالي المنتجات',
                controller.totalItems.value.toString(),
                Colors.blue,
              ),
              _buildStatItem(
                Icons.check_circle,
                'متاحة',
                controller.availableItems.value.toString(),
                Colors.green,
              ),
              _buildStatItem(
                Icons.monetization_on,
                'القيمة الإجمالية',
                _calculateTotalValue().toStringAsFixed(2),
                Colors.purple,
              ),
            ],
          ),
        ),
      );
    });
  }

  double _calculateTotalValue() {
    double total = 0;
    for (var cat in controller.categories) {
      for (var item in cat.items) {
        if (controller.isItemAvailable(item)) {
          total += item.quantity * item.unitPrice;
        }
      }
    }
    return total;
  }

  Widget _buildInventoryCard(MerchantInventoryItem item) {
    final controller = Get.find<MerchantInventoryController>();

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // صورة المنتج
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 100,
                    height: 100,
                    color: Colors.grey[200],
                    child: item.imageUrl != null
                        ? Image.network(
                      item.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported),
                    )
                        : const Icon(Icons.image, size: 40),
                  ),
                ),

                const SizedBox(width: 12),

                // معلومات المنتج
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            controller.getCategoryIcon(item.categoryName),
                            color: controller.getCategoryColor(item.categoryName),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            item.plantName,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // الكمية والسعر
                      Row(
                        children: [
                          _buildInfoItem(
                            Icons.scale,
                            '${item.quantity} ${item.unit}',
                            Colors.blueGrey,
                          ),
                          const SizedBox(width: 16),
                          _buildInfoItem(
                            Icons.attach_money,
                            '${item.unitPrice} ريال',
                            Colors.green,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // تاريخ الإضافة والانتهاء
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildDateInfo(
                  'تاريخ الإضافة',
                  _formatDate(item.createdAt),
                  Icons.date_range,
                  Colors.blue,
                ),
                _buildDateInfo(
                  'تاريخ الانتهاء',
                  item.expirationDate != null
                      ? _formatDate(item.expirationDate!)
                      : 'غير محدد',
                  Icons.event_busy,
                  Colors.red,
                ),
              ],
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


}