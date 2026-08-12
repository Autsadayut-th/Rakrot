import 'package:hive/hive.dart';

part 'car_model.g.dart';

@HiveType(typeId: 0)
class CarModel {
  @HiveField(0)
  final String? id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final String plate;

  @HiveField(3)
  final String year;

  @HiveField(4)
  final String? imagePath;

  CarModel({
    this.id,
    required this.name,
    required this.plate,
    required this.year,
    this.imagePath,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'plate': plate,
      'year': year,
      'imagePath': imagePath,
    };
  }

  factory CarModel.fromMap(Map<String, dynamic> map) {
    return CarModel(
      id: map['id'],
      name: map['name'] ?? '',
      plate: map['plate'] ?? '',
      year: map['year'] ?? '',
      imagePath: map['imagePath'],
    );
  }
}
