import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/models/Product_models.dart';
import '../controllers/market_controller.dart';

class MarketView extends GetView<MarketController> {
  MarketView({Key? key}) : super(key: key);
  final MarketController Controller = Get.put(MarketController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: RefreshIndicator(
            onRefresh: () async {
          await controller.fetchMarketProducts();
          },

          child: SingleChildScrollView( // تغيير من Column إلى SingleChildScrollView
            physics: const AlwaysScrollableScrollPhysics(), // تمكين التمرير دائمًا
            child: Column(
              children: [
                // Header و SearchBar و Filters
                _buildTopSection(),

                // قائمة المنتجات
                _buildProductsSection(),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: _buildCartFAB(),
    );
  }

  Widget _buildTopSection() {
    return Column(
      children: [
        _buildHeader(),
        _buildSearchBar(),
        _buildFilters(),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'سوق المنتجات الزراعية',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.blue[800],
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'اكتشف منتجات زراعية طازجة من المزارعين مباشرة',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    final MarketController ProductController = Get.put(MarketController());
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: TextFormField(
        onChanged: (value) {
          ProductController.searchQuery.value = value;
          ProductController.fetchMarketProducts();
        },
        decoration: InputDecoration(
          hintText: 'ابحث عن منتج، مزارع، أو منطقة',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: Obx(() => ProductController.searchQuery.isNotEmpty
              ? IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              ProductController.searchQuery.value = '';
              ProductController.fetchMarketProducts();
            },
          )
              : const SizedBox.shrink(), // استبدلنا null بـ SizedBox.shrink()
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Column(
      children: [
        // Product Type Filter
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'تصفية حسب النوع',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Obx(() => Row(
                  children: [
                    ...controller.categories.map((category) {
                      final typeName = _getProductTypeName(category['name']);
                      return _filterChip(
                        typeName,
                        controller.getProductTypeIcon(typeName),
                        category['id'],
                      );
                    }).toList(),
                  ],
                )),
              ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // Region Filter
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'تصفية حسب المنطقة',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Obx(() {
                  if (controller.regions.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return Row(
                    children: [
                      ...controller.regions.map((region) =>
                          _regionChip(region['name'], region['id'])
                      ).toList(),
                    ],
                  );
                }),
              ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // Sort Options
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ترتيب حسب',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Obx(() => DropdownButton<String>(
                value: controller.sortBy.value,
                onChanged: (value) {
                  controller.sortBy.value = value!;
                  controller.applySorting();
                },
                items: [
                  'الأحدث',
                  'الأقدم',
                  'السعر: من الأقل للأعلى',
                  'السعر: من الأعلى للأقل',
                ].map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
              )),
            ],
          ),
        ),
      ],
    );
  }

  Widget _filterChip(String label, IconData icon, String id) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: Obx(() {
        final isSelected = controller.selectedCategory.value['id'] == id;
        return ChoiceChip(
          label: Text(label),
          selected: isSelected,
          avatar: Icon(
            icon,
            size: 18,
            color: isSelected ? Colors.white : Colors.grey,
          ),
          onSelected: (selected) {
            controller.selectedCategory.value = {'id': id, 'name': label};
            controller.fetchMarketProducts();
          },
          selectedColor: Colors.blue[700],
          labelStyle: TextStyle(
            color: isSelected ? Colors.white : Colors.black,
          ),
        );
      }),
    );
  }

  Widget _regionChip(String label, String id) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: Obx(() {
        final isSelected = controller.selectedRegion.value['id'] == id;
        return ChoiceChip(
          label: Text(label),
          selected: isSelected,
          onSelected: (selected) {
            controller.selectedRegion.value = {'id': id, 'name': label};
            controller.fetchMarketProducts();
          },
          selectedColor: Colors.green[700],
          labelStyle: TextStyle(
            color: isSelected ? Colors.white : Colors.black,
          ),
        );
      }),
    );
  }

  Widget _buildProductsSection() {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      if (controller.filteredProducts.isEmpty) {
        return Container(
          height: 200, // ارتفاع ثابت عند عدم وجود منتجات
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'لا توجد منتجات تطابق البحث',
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
            ),
          ),
        );
      }

      return GridView.builder(
        shrinkWrap: true, // مهم ليعمل داخل SingleChildScrollView
        physics: const NeverScrollableScrollPhysics(), // تعطيل التمرير الداخلي
        padding: const EdgeInsets.all(16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: MediaQuery.of(Get.context!).size.width > 600 ? 2 : 1,
          childAspectRatio: 1.4, // تعديل النسبة لزيادة الارتفاع
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        itemCount: controller.filteredProducts.length,
        itemBuilder: (context, index) => _buildProductCard(index),
      );
    });
  }

  Widget _buildProductCard(int index) {
    final product = controller.filteredProducts[index];
    final dateFormat = DateFormat('yyyy-MM-dd');
    final expiryDate = dateFormat.parse(product.expiryDate);
    final daysToExpiry = expiryDate.difference(DateTime.now()).inDays;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showProductDetailsDialog(product),
        child: Container(
          height: 220, // تحديد ارتفاع ثابت للكارت
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // صورة واسم المنتج
              _buildProductImageRow(product),
              const SizedBox(height: 8),

              // معلومات المنتج
              Expanded(
                child: SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // معلومات المنتج الأساسية
                      _buildProductBasicInfo(product),
                      const SizedBox(height: 8),

                      // رقائق المعلومات (Chips)
                      _buildProductInfoChips(product, daysToExpiry),
                    ],
                  ),
                ),
              ),

              // زر الإضافة للسلة
              _buildAddToCartButton(product),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductImageRow(Product product) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // صورة المنتج
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: Colors.grey[200],
            image: product.imageUrl.isNotEmpty
                ? DecorationImage(
              image: NetworkImage(product.imageUrl),
              fit: BoxFit.cover,
            )
                : null,
          ),
          child: product.imageUrl.isEmpty
              ? Icon(Icons.image, color: Colors.grey[400])
              : null,
        ),
        const SizedBox(width: 12),

        // اسم المنتج والمزارع والسعر
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2, // زيادة عدد الأسطر المسموح بها
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                'المزارع: ${product.farmerName}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProductBasicInfo(Product product) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${product.price} ريال/${product.unit}',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.blue[700],
          ),
        ),

      ],
    );
  }

  Widget _buildProductInfoChips(Product product, int daysToExpiry) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        // نوع المنتج
        _buildInfoChip(
          label: _getProductTypeName(product.category),
          icon: Controller.getProductTypeIcon(_getProductTypeName(product.category)),
          color: Controller.getProductTypeColor(_getProductTypeName(product.category)),
        ),

        // المنطقة
        _buildInfoChip(
          label: product.region,
          icon: Icons.location_on,
          color: Colors.green,
        ),

        // الكمية المتاحة
        _buildInfoChip(
          label: '${product.quantity} ${product.unit}',
          icon: Icons.scale,
          color: Colors.orange,
        ),

        // حالة الصلاحية
        if (daysToExpiry <= 7) // عرض حالة الصلاحية فقط إذا كانت أقل من أسبوع
          _buildInfoChip(
            label: daysToExpiry > 0
                ? 'صلاحية: $daysToExpiry يوم'
                : 'منتهي الصلاحية',
            icon: Icons.calendar_today,
            color: daysToExpiry > 3 ? Colors.orange : Colors.red,
          ),
      ],
    );
  }

  Widget _buildInfoChip({
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return Chip(
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      label: Text(
        label,
        style: TextStyle(fontSize: 11, color: color),
      ),
      avatar: Icon(icon, size: 16, color: color),
      backgroundColor: color.withOpacity(0.1),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  String _getProductTypeName(String categoryName) {
    switch (categoryName) {
      case 'fruite':
        return 'فواكه';
      case 'vegetable':
        return 'خضروات';
      case 'grain':
        return 'حبوب';
      case 'herbs':
        return 'اعشاب';
      default:
        return categoryName;
    }
  }

  void _showProductDetailsDialog(Product product) {
    final dateFormat = DateFormat('yyyy-MM-dd');
    final expiryDate = dateFormat.parse(product.expiryDate);
    final daysToExpiry = expiryDate.difference(DateTime.now()).inDays;
    final MarketController ProductController = Get.put(MarketController());

    showDialog(
      context: Get.context!, // استخدام Get.context بدلاً من context الممرر
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // العنوان والصورة
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // صورة المنتج
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.grey[200],
                      image: product.imageUrl != null
                          ? DecorationImage(
                        image: NetworkImage(product.imageUrl!),
                        fit: BoxFit.cover,
                      )
                          : null,
                    ),
                    child: product.imageUrl == null
                        ? Icon(Icons.image, color: Colors.grey[400])
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'المزارع: ${product.farmerName}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${product.price} ريال/${product.unit}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // معلومات المنتج
              _buildDetailItem('النوع',
                  _getProductTypeName(product.category),
                  ProductController.getProductTypeIcon(_getProductTypeName(product.category)),
                  ProductController.getProductTypeColor(_getProductTypeName(product.category))),

              _buildDetailItem('المنطقة', product.region,
                  Icons.location_on, Colors.green),

              _buildDetailItem('الكمية المتاحة', '${product.quantity} ${product.unit}',
                  Icons.scale, Colors.blue),

              _buildDetailItem('حالة الصلاحية',
                  daysToExpiry > 0 ? 'صلاحية: $daysToExpiry يوم' : 'منتهي الصلاحية',
                  Icons.calendar_today,
                  daysToExpiry > 7 ? Colors.green : daysToExpiry > 0 ? Colors.orange : Colors.red),


              _buildDetailItem('تاريخ الانتهاء', product.expiryDate,
                  Icons.event_busy, Colors.red),

              const SizedBox(height: 24),

              // أزرار الحوار
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('إغلاق'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _showAddToCartDialog(product);
                      },
                      child: const Text('إضافة إلى السلة'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[700],
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailItem(String title, String value, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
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
                    fontSize: 14,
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


  Widget _buildAddToCartButton(Product product) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        icon: const Icon(Icons.add_shopping_cart, size: 18),
        label: const Text('إضافة إلى السلة'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue[700],
          padding: const EdgeInsets.symmetric(vertical: 12),
          minimumSize: const Size(0, 40),
        ),
        onPressed: () => _showAddToCartDialog(product),
      ),
    );
  }



  void _showAddToCartDialog(Product product) {
    final quantityController = TextEditingController(text: '1');

    showDialog(
      context: Get.context!,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('إضافة إلى السلة',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Text('المنتج: ${product.name}'),
              const SizedBox(height: 8),
              Text('السعر: ${product.price} ريال/${product.unit}'),
              const SizedBox(height: 16),
              TextField(
                controller: quantityController,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'الكمية (${product.unit})',
                  border: const OutlineInputBorder(),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  hintText: 'أدخل الكمية المطلوبة',
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('إلغاء'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final input = quantityController.text.trim();
                        final quantity = Controller.safeParseDouble(input);
                        final availableQuantity = Controller.safeParseDouble(product.quantity);

                        if (quantity <= 0) {
                          Get.snackbar('خطأ', 'يجب أن تكون الكمية أكبر من صفر');
                          return;
                        }

                        if (quantity > availableQuantity) {
                          Get.snackbar('خطأ', 'الكمية المطلوبة أكبر من المتاح ($availableQuantity ${product.unit})');
                          return;
                        }

                        Navigator.pop(context);
                        controller.addToCart(product, quantity);
                      },
                      child: const Text('إضافة'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[700],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCartFAB() {
    return Obx(() => controller.cart.isNotEmpty
        ? FloatingActionButton.extended(
      onPressed: _showCart,
      label: Row(
        children: [
          const Icon(Icons.shopping_cart),
          const SizedBox(width: 8),
          Text('عربة التسوق (${controller.cart.length})'),
        ],
      ),
    )
        : const SizedBox.shrink());
  }

  void _showCart() {
    showModalBottomSheet(
      context: Get.context!,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'عربة التسوق',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue[800],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const Divider(),
                Obx(() {
                  if (controller.cart.isEmpty) {
                    return const Expanded(
                      child: Center(
                        child: Text(
                          'العربة فارغة، قم بإضافة منتجات',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    );
                  }

                  return Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      itemCount: controller.cart.length,
                      itemBuilder: (context, index) {
                        final item = controller.cart[index];
                        final product = item['product'] as Product;
                        final quantity = item['quantity'] as double;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.blue.withOpacity(0.2),
                              child: const Icon(Icons.shopping_cart, color: Colors.blue),
                            ),
                            title: Text(product.name),
                            subtitle: Text('${product.price} ريال × $quantity ${product.unit}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${(product.price * quantity).toStringAsFixed(2)} ريال',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  onPressed: () => controller.removeFromCart(index),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                }),
                const Divider(),
                Obx(() => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'المجموع',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${controller.cartTotal.toStringAsFixed(2)} ريال',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[800],
                        ),
                      ),
                    ],
                  ),
                )),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => controller.clearCart(),
                        child: const Text('مسح السلة'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          controller.checkout();
                        },
                        child: const Text('إتمام الشراء'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue[700],
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
