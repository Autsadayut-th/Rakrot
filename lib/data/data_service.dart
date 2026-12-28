import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/car_model.dart';

class DataService {
  // ----------------- Singleton -----------------
  DataService._internal();
  static final DataService _instance = DataService._internal();
  factory DataService() => _instance;
  // -------------------------------------------------

  static const String carsBoxName = 'cars';
  static const String servicesBoxName = 'services';
  static const String fuelLogsBoxName = 'fuelLogs';
  static const String remindersBoxName = 'reminders';

  late Box<CarModel> carsBox;
  late Box<Map> servicesBox;
  late Box<Map> fuelLogsBox;
  late Box<Map> remindersBox;

  bool _isInitialized = false;
  Future<void>? _initFuture;

  // =====================================================
  // INIT (มี Lock ป้องกันเรียกซ้ำ)
  // =====================================================
  Future<void> init() {
    if (_initFuture != null) return _initFuture!;

    _initFuture = _initInternal();
    return _initFuture!;
  }

  Future<void> _initInternal() async {
    if (_isInitialized) return;

    try {
      carsBox = await Hive.openBox<CarModel>(carsBoxName);
      servicesBox = await Hive.openBox<Map>(servicesBoxName);
      fuelLogsBox = await Hive.openBox<Map>(fuelLogsBoxName);
      remindersBox = await Hive.openBox<Map>(remindersBoxName);

      _isInitialized = true;
      if (kDebugMode) {
        print('DataService: Initialized');
      }
    } catch (e) {
      if (kDebugMode) {
        print('DataService init error: $e');
      }
      rethrow;
    }
  }

  void _ensureInitialized() {
    if (!_isInitialized) {
      throw Exception('DataService ยังไม่ init! ต้องเรียก init() ก่อน');
    }
  }

  // =====================================================
  // GET DATA (ปลอดภัยขึ้นด้วย whereType)
  // =====================================================
  Future<List<Map<String, dynamic>>> getServices() async {
    _ensureInitialized();
    return servicesBox.values
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getFuelLogs() async {
    _ensureInitialized();
    return fuelLogsBox.values
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getReminders() async {
    _ensureInitialized();
    return remindersBox.values
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getCars() async {
    _ensureInitialized();
    return carsBox.values
        .map((car) => car.toMap())
        .toList();
  }

  // =====================================================
  // SAVE / UPDATE / DELETE
  // =====================================================

  // ---------------- Car ----------------
  Future<void> saveCar(Map<String, dynamic> carMap) async {
    _ensureInitialized();
    final car = CarModel.fromMap(carMap);
    await carsBox.add(car);
  }

  Future<void> updateCar(int index, Map<String, dynamic> carMap) async {
    _ensureInitialized();
    final key = carsBox.keyAt(index);
    final car = CarModel.fromMap(carMap);
    await carsBox.put(key, car);
  }

  Future<List<int>> deleteCar(int index, {String? plate}) async {
    _ensureInitialized();
    final key = carsBox.keys.firstWhere(
      (k) => plate != null && carsBox.get(k)?.plate == plate,
      orElse: () => index < carsBox.length ? carsBox.keyAt(index) : null,
    );

    final String? targetPlate = (plate != null && plate.trim().isNotEmpty)
        ? plate.trim()
        : (key != null ? carsBox.get(key)?.plate.trim() : null);

    if (key != null) {
      await carsBox.delete(key);
    }

    final deletedReminderIds = <int>[];
    if (targetPlate != null && targetPlate.isNotEmpty) {
      bool matchesCar(Map? item) {
        if (item == null) return false;
        final itemPlate = item['carPlate']?.toString().trim();
        final itemIdentifier = item['carIdentifier']?.toString().trim();
        return itemPlate == targetPlate || itemIdentifier == targetPlate;
      }

      final serviceKeys = servicesBox.keys
          .where((k) => matchesCar(servicesBox.get(k)))
          .toList();
      if (serviceKeys.isNotEmpty) {
        await servicesBox.deleteAll(serviceKeys);
      }

      final fuelKeys = fuelLogsBox.keys
          .where((k) => matchesCar(fuelLogsBox.get(k)))
          .toList();
      if (fuelKeys.isNotEmpty) {
        await fuelLogsBox.deleteAll(fuelKeys);
      }

      final reminderKeys = remindersBox.keys
          .where((k) => matchesCar(remindersBox.get(k)))
          .toList();
      for (final rk in reminderKeys) {
        final id = remindersBox.get(rk)?['id'];
        if (id is int) {
          deletedReminderIds.add(id);
        }
      }
      if (reminderKeys.isNotEmpty) {
        await remindersBox.deleteAll(reminderKeys);
      }
    }

    return deletedReminderIds;
  }

  /// ล้างข้อมูลทั้งหมดในฐานข้อมูล (ใช้ก่อน Restore)
  Future<void> clearAllData() async {
    _ensureInitialized();
    await Future.wait([
      carsBox.clear(),
      servicesBox.clear(),
      fuelLogsBox.clear(),
      remindersBox.clear(),
    ]);
  }

  // ---------------- Services ----------------
  Future<void> saveService(Map<String, dynamic> service) async {
    _ensureInitialized();
    await servicesBox.add(service);
  }

  Future<void> updateService(int index, Map<String, dynamic> service) async {
    _ensureInitialized();
    final key = servicesBox.keyAt(index);
    await servicesBox.put(key, service);
  }

  Future<void> deleteService(int index, {dynamic id}) async {
    _ensureInitialized();
    final key = servicesBox.keys.firstWhere(
      (k) => id != null && servicesBox.get(k)?['id'] == id,
      orElse: () => index < servicesBox.length ? servicesBox.keyAt(index) : null,
    );
    if (key != null) await servicesBox.delete(key);
  }

  // ---------------- Fuel Logs ----------------
  Future<void> saveFuelLog(Map<String, dynamic> fuelLog) async {
    _ensureInitialized();
    await fuelLogsBox.add(fuelLog);
  }

  Future<void> updateFuelLog(int index, Map<String, dynamic> fuelLog) async {
    _ensureInitialized();
    final key = fuelLogsBox.keyAt(index);
    await fuelLogsBox.put(key, fuelLog);
  }

  Future<void> deleteFuelLog(int index, {dynamic id}) async {
    _ensureInitialized();
    final key = fuelLogsBox.keys.firstWhere(
      (k) => id != null && fuelLogsBox.get(k)?['id'] == id,
      orElse: () => index < fuelLogsBox.length ? fuelLogsBox.keyAt(index) : null,
    );
    if (key != null) await fuelLogsBox.delete(key);
  }

  // ---------------- Reminders ----------------
  Future<void> saveReminder(Map<String, dynamic> reminder) async {
    _ensureInitialized();
    await remindersBox.add(reminder);
  }

  Future<void> updateReminder(int index, Map<String, dynamic> reminder) async {
    _ensureInitialized();
    final key = remindersBox.keyAt(index);
    await remindersBox.put(key, reminder);
  }

  Future<void> deleteReminder(int index, {dynamic id}) async {
    _ensureInitialized();
    final key = remindersBox.keys.firstWhere(
      (k) => id != null && remindersBox.get(k)?['id'] == id,
      orElse: () => index < remindersBox.length ? remindersBox.keyAt(index) : null,
    );
    if (key != null) await remindersBox.delete(key);
  }

  // สำหรับ AppState ใช้เข้าถึง box ตรง ๆ
  Box get remindersHiveBox => remindersBox;
}
