import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/harvest_controller.dart';
import 'package:agriculture_application/app/core/data/mock_data.dart';

class HarvestView extends GetView<HarvestController> {
  const HarvestView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة المحاصيل'),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'المحاصيل المحصودة'),
              Tab(text: 'المحاصيل التالفة'),
            ],
          ),
        ),
        body: Obx(() {
          if (controller.isLoading.value) {
            return Center(child: CircularProgressIndicator());
          }

          return TabBarView(
            children: [
              _buildHarvestedTab(),
              _buildFailedTab(),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildHarvestedTab() {
    return Obx(() {
      if (controller.harvestedCrops.isEmpty) {
        return Center(child: Text('لا توجد محاصيل محصودة'));
      }

      return ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: controller.harvestedCrops.length,
        itemBuilder: (context, index) {
          final crop = controller.harvestedCrops[index];
          return _buildCropCard(crop, Colors.green);
        },
      );
    });
  }

  Widget _buildFailedTab() {
    return Obx(() {
      if (controller.failedCrops.isEmpty) {
        return Center(child: Text('لا توجد محاصيل تالفة'));
      }

      return ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: controller.failedCrops.length,
        itemBuilder: (context, index) {
          final crop = controller.failedCrops[index];
          return _buildCropCard(crop, Colors.red);
        },
      );
    });
  }

  Widget _buildCropCard(Map<String, dynamic> crop, Color statusColor) {
    return Card(
      margin: EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => controller.showCropDetails(crop),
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
                    if (crop['harvest_date'] != null) SizedBox(height: 4),
                    if (crop['harvest_date'] != null)
                      Row(
                        children: [
                          Icon(Icons.agriculture, size: 16, color: Colors.grey),
                          SizedBox(width: 4),
                          Text(
                            'حصد في: ${crop['harvest_date']}',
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
                  color: statusColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  statusColor == Colors.green ? 'محصود' : 'تالف',
                  style: TextStyle(
                    color: statusColor,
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
  // // عرض حوار الحصاد
  // void _showHarvestDialog(BuildContext context) {
  //   showDialog(
  //     context: context,
  //     builder: (context) => AlertDialog(
  //       title: const Text('تسجيل حصاد جديد'),
  //       content: SingleChildScrollView(
  //         child: Container(
  //           width: double.maxFinite,
  //           child: Obx(() {
  //             final farm = controller.selectedFarm.value;
  //             if (farm.isEmpty) {
  //               return const Text('يرجى اختيار مزرعة أولاً');
  //             }
  //
  //             return Column(
  //               mainAxisSize: MainAxisSize.min,
  //               crossAxisAlignment: CrossAxisAlignment.start,
  //               children: [
  //                 ListTile(
  //                   contentPadding: EdgeInsets.zero,
  //                   title: Text(farm['name']),
  //                   subtitle: Text(farm['type']),
  //                   leading: CircleAvatar(
  //                     backgroundColor:
  //                         controller.getFarmStatusColor(farm['status']),
  //                     child: Icon(
  //                       _getFarmIcon(farm['type']),
  //                       color: Colors.white,
  //                     ),
  //                   ),
  //                 ),
  //                 const Divider(),
  //                 const SizedBox(height: 16),
  //
  //                 // اسم المنتج
  //                 TextField(
  //                   controller: TextEditingController(
  //                       text: controller.productName.value),
  //                   decoration: const InputDecoration(
  //                     labelText: 'اسم المنتج',
  //                     border: OutlineInputBorder(),
  //                   ),
  //                   onChanged: (value) => controller.productName.value = value,
  //                 ),
  //                 const SizedBox(height: 16),
  //
  //                 // السعر
  //                 TextField(
  //                   controller: TextEditingController(
  //                       text: controller.price.value.toString()),
  //                   keyboardType:
  //                       const TextInputType.numberWithOptions(decimal: true),
  //                   decoration: const InputDecoration(
  //                     labelText: 'السعر (ريال)',
  //                     border: OutlineInputBorder(),
  //                   ),
  //                   onChanged: (value) {
  //                     try {
  //                       controller.price.value = double.parse(value);
  //                     } catch (_) {}
  //                   },
  //                 ),
  //                 const SizedBox(height: 16),
  //
  //                 // الكمية ووحدة القياس
  //                 Row(
  //                   children: [
  //                     Expanded(
  //                       flex: 2,
  //                       child: TextField(
  //                         controller: controller.quantityController,
  //                         keyboardType: const TextInputType.numberWithOptions(
  //                             decimal: true),
  //                         decoration: const InputDecoration(
  //                           labelText: 'الكمية',
  //                           border: OutlineInputBorder(),
  //                         ),
  //                       ),
  //                     ),
  //                     const SizedBox(width: 12),
  //                     Expanded(
  //                       flex: 1,
  //                       child: DropdownButtonFormField<String>(
  //                         value: controller.selectedUnit.value,
  //                         decoration: const InputDecoration(
  //                           labelText: 'الوحدة',
  //                           border: OutlineInputBorder(),
  //                         ),
  //                         items: controller.units.map((unit) {
  //                           return DropdownMenuItem(
  //                             value: unit,
  //                             child: Text(unit),
  //                           );
  //                         }).toList(),
  //                         onChanged: (value) {
  //                           if (value != null) {
  //                             controller.selectedUnit.value = value;
  //                           }
  //                         },
  //                       ),
  //                     ),
  //                   ],
  //                 ),
  //                 const SizedBox(height: 16),
  //
  //                 // جودة المحصول
  //                 DropdownButtonFormField<String>(
  //                   value: controller.selectedQualityLevel.value,
  //                   decoration: const InputDecoration(
  //                     labelText: 'جودة المحصول',
  //                     border: OutlineInputBorder(),
  //                     contentPadding:
  //                         EdgeInsets.symmetric(horizontal: 12, vertical: 12),
  //                     isDense: true,
  //                   ),
  //                   isExpanded: true,
  //                   items: controller.qualityLevels.map((quality) {
  //                     return DropdownMenuItem(
  //                       value: quality,
  //                       child: Text(quality),
  //                     );
  //                   }).toList(),
  //                   onChanged: (value) {
  //                     if (value != null) {
  //                       controller.selectedQualityLevel.value = value;
  //                     }
  //                   },
  //                 ),
  //                 const SizedBox(height: 16),
  //
  //                 // ملاحظات
  //                 TextField(
  //                   controller: controller.notesController,
  //                   decoration: const InputDecoration(
  //                     labelText: 'ملاحظات',
  //                     border: OutlineInputBorder(),
  //                   ),
  //                   maxLines: 3,
  //                 ),
  //               ],
  //             );
  //           }),
  //         ),
  //       ),
  //       actions: [
  //         TextButton(
  //           child: const Text('إلغاء'),
  //           onPressed: () => Navigator.pop(context),
  //         ),
  //         ElevatedButton(
  //           child: const Text('تسجيل الحصاد'),
  //           onPressed: () async {
  //               Navigator.pop(context);
  //             }
  //
  //         ),
  //       ],
  //     ),
  //   );
  // }

  
}
