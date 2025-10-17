import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/weather_controller.dart';

class WeatherView extends GetView<WeatherController> {
  const WeatherView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(screenHeight * 0.07),
        child: AppBar(
          backgroundColor: Colors.cyan[700],
          elevation: 0,
          titleSpacing: 0,
          title: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              'حالة الطقس',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Get.back(),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              onPressed: () {
                controller.fetchUserLocationWeather();
                controller.fetchAllGovernatesWeather();
              },
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          // منحنى الخلفية العلوية
          Container(
            height: screenHeight * 0.15,
            decoration: BoxDecoration(
              color: Colors.cyan[700],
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
                  return const Center(child: CircularProgressIndicator());
                }

                if (controller.errorMessage.value.isNotEmpty) {
                  return Center(
                    child: Text(
                      controller.errorMessage.value,
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    await controller.fetchUserLocationWeather();
                    await controller.fetchAllGovernatesWeather();
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      children: [
                        // بطاقة الطقس للمستخدم
                        if (controller.userWeatherData.isNotEmpty)
                          _buildUserWeatherCard(context),

                        const SizedBox(height: 20),

                        // عنوان المحافظات الأخرى
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8.0),
                          child: Row(
                            children: [
                              Icon(Icons.location_city, color: Colors.cyan),
                              SizedBox(width: 8),
                              Text(
                                'حالة الطقس في المحافظات',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.cyan,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        // قائمة المحافظات
                        ...controller.allGovernatesWeather.map((govWeather) =>
                            _buildGovernateWeatherCard(govWeather, context)),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserWeatherCard(BuildContext context) {
    return Card(
      elevation: 5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3A7BD5), Color(0xFF00D2FF)],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // العنوان والوقت
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    children: [
                      const Icon(Icons.location_pin, color: Colors.white, size: 20),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          '${controller.userArea} - ${controller.userGovernate}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    DateFormat('h:mm a').format(DateTime.now()),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            // معلومات الطقس الرئيسية
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // درجة الحرارة والحالة
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${controller.userTemperature}°',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                      ),
                      Text(
                        controller.userWeatherCondition,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                // الأيقونة
                if (controller.userWeatherIcon.isNotEmpty)
                  Image.network(
                    'https:${controller.userWeatherIcon}',
                    width: 100,
                    height: 100,
                    fit: BoxFit.contain,
                  ),
              ],
            ),

            const SizedBox(height: 20),

            // تفاصيل الطقس
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildWeatherDetailItem(
                    icon: Icons.water_drop,
                    value: '${controller.userWeatherData['weather']?['humidity'] ?? 0}%',
                    label: 'الرطوبة',
                  ),
                  const SizedBox(width: 12),
                  _buildWeatherDetailItem(
                    icon: Icons.air,
                    value: '${controller.userWeatherData['weather']?['wind_kph'] ?? 0} كم/س',
                    label: 'الرياح',
                  ),
                  const SizedBox(width: 12),
                  _buildWeatherDetailItem(
                    icon: Icons.access_time,
                    value: DateFormat('h:mm a').format(
                        DateTime.parse(controller.userWeatherData['weather']?['localtime'] ?? DateTime.now().toString())
                    ),
                    label: 'التحديث',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherDetailItem({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      constraints: const BoxConstraints(minWidth: 80),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 24),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  

  Widget _buildGovernateWeatherCard(Map<String, dynamic> weatherData, BuildContext context) {
    final isDay = weatherData['weather']?['icon']?.toString().contains('day') ?? true;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // الأيقونة
            if (weatherData['weather']?['icon'] != null)
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: isDay ? Colors.blue[50] : Colors.indigo[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Image.network(
                  'https:${weatherData['weather']?['icon']}',
                  fit: BoxFit.cover,
                ),
              ),

            const SizedBox(width: 12),

            // اسم المحافظة والحالة
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    weatherData['governate'] ?? '',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    weatherData['weather']?['condition'] ?? '',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),

            // درجة الحرارة
            Text(
              '${weatherData['weather']?['temperature_c']?.toStringAsFixed(1) ?? '0'}°',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.cyan,
              ),
            ),

            const SizedBox(width: 8),

            // المزيد من التفاصيل
            IconButton(
              icon: Icon(Icons.chevron_left, color: Colors.grey[400]),
              onPressed: () {
                _showWeatherDetails(weatherData, context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showWeatherDetails(Map<String, dynamic> weatherData, BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.5,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),

            const SizedBox(height: 15),

            Text(
              'تفاصيل الطقس في ${weatherData['governate']}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            if (weatherData['weather']?['icon'] != null)
              Center(
                child: Image.network(
                  'https:${weatherData['weather']?['icon']}',
                  width: 100,
                  height: 100,
                  fit: BoxFit.contain,
                ),
              ),

            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildDetailItem(
                  icon: Icons.thermostat,
                  value: '${weatherData['weather']?['temperature_c'] ?? 0}°C',
                  label: 'درجة الحرارة',
                ),
                _buildDetailItem(
                  icon: Icons.water_drop,
                  value: '${weatherData['weather']?['humidity'] ?? 0}%',
                  label: 'الرطوبة',
                ),
                _buildDetailItem(
                  icon: Icons.air,
                  value: '${weatherData['weather']?['wind_kph'] ?? 0} كم/س',
                  label: 'سرعة الرياح',
                ),
              ],
            ),

            const SizedBox(height: 20),

            if (weatherData['weather']?['localtime'] != null)
              Center(
                child: Text(
                  'آخر تحديث: ${DateFormat('yyyy-MM-dd hh:mm a').format(DateTime.parse(weatherData['weather']?['localtime']))}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailItem({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Column(
      children: [
        Icon(icon, color: Colors.cyan, size: 30),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}