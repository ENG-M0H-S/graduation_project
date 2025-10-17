class PlantModel {
  final int id;
  final String plantName;

  PlantModel({
    required this.id,
    required this.plantName,
  });

  factory PlantModel.fromJson(Map<String, dynamic> json) {
    return PlantModel(
      id: json['id'] ?? 0,
      plantName: json['plant_name'] ?? '',
    );
  }
}