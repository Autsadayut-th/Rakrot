import 'dart:math';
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

  late LazyBox<Uint8List> _photos;

  Future<Uint8List?> photo(String key) => _photos.get(key);

  // A picked image stays in memory until its parent row is saved.
  Future<void> _writePhotoRow(Box<Map> box, Map<String, dynamic> row,
      {dynamic key}) async {
    final previous = key == null ? null : box.get(key)?['receiptPath'];
    final value = row['receiptPath'];
    String? added;
    if (value is Uint8List) {
      added =
          'photo:${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 30)}';
      await _photos.put(added, value);
    }
    try {
      final saved = added == null ? row : {...row, 'receiptPath': added};
      if (key == null) {
        await box.add(saved);
      } else {
        await box.put(key, saved);
      }
    } catch (_) {
      if (added != null) await _photos.delete(added);
      rethrow;
    }
    if (previous != value) await _discardUnused([previous]);
  }

  Iterable<Box<Map>> get _records => [fuelLogsBox, servicesBox, remindersBox];
  Future<void> _discardUnused(Iterable<Object?> candidates) async {
    final keys = candidates
        .whereType<String>()
        .where((k) => k.startsWith('photo:'))
        .toSet();
    if (keys.isEmpty) return;
    for (final box in _records) {
      for (final row in box.values) {
        keys.remove(row['receiptPath']);
      }
    }
    if (keys.isNotEmpty) await _photos.deleteAll(keys);
  }

  late Box<CarModel> carsBox;
  late Box<Map> servicesBox;
  late Box<Map> fuelLogsBox;
  late Box<Map> remindersBox;
  late Box<Map> budgetsBox;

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
      _photos = await Hive.openLazyBox<Uint8List>('recordPhotos');
      budgetsBox = await Hive.openBox<Map>('monthlyBudgets');
      _journal = await Hive.openBox<Map>('restoreJournal');
      await recoverRestore();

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
    return carsBox.values.map((car) => car.toMap()).toList();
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

      final removedPhotos = [
        for (final box in _records)
          for (final row in box.values.where(matchesCar)) row['receiptPath']
      ];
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
      await _discardUnused(removedPhotos);
    }

    return deletedReminderIds;
  }

  late Box<Map> _journal;

  Future<void> stageRestore() async {
    if (_journal.containsKey('before')) throw StateError('Restore pending');
    await _journal.put('before', {
      'cars': carsBox.toMap(),
      for (final box in [..._records, budgetsBox]) box.name: box.toMap(),
    });
    await _journal.flush();
  }

  Future<void> recoverRestore() async {
    final before = _journal.get('before');
    if (before == null) return;
    await carsBox.clear();
    await carsBox.putAll(Map<dynamic, CarModel>.from(before['cars']));
    for (final box in [..._records, budgetsBox]) {
      await box.clear();
      await box.putAll(Map<dynamic, Map>.from(before[box.name]));
    }
    await finishRestore();
  }

  Future<void> finishRestore() async {
    await carsBox.flush();
    for (final box in [..._records, budgetsBox]) {
      await box.flush();
    }
    await _journal.delete('before');
    await _journal.flush();
  }

  /// ล้างข้อมูลทั้งหมดในฐานข้อมูล (ใช้ก่อน Restore)
  Future<void> clearAllData() async {
    _ensureInitialized();
    await Future.wait([
      carsBox.clear(),
      servicesBox.clear(),
      fuelLogsBox.clear(),
      remindersBox.clear(),
      budgetsBox.clear(),
    ]);
  }

  // Display order can differ from Hive order. Reject stale or ambiguous rows.
  Future<void> deleteRecord(Map<String, dynamic> original,
      {required bool fuel}) async {
    _ensureInitialized();
    final box = fuel ? fuelLogsBox : servicesBox;
    await box.delete(_recordKey(box, original));
    await _discardUnused([original['receiptPath']]);
  }

  dynamic _recordKey(Box<Map> box, Map<String, dynamic> original) =>
      box.keys.singleWhere((key) => mapEquals(box.get(key), original));

  Future<void> updateRecord(
      Map<String, dynamic> original, Map<String, dynamic> changes,
      {required bool fuel}) async {
    _ensureInitialized();
    final box = fuel ? fuelLogsBox : servicesBox;
    final key = _recordKey(box, original);
    await _writePhotoRow(
        box,
        {
          ...original,
          ...changes,
          if (original.containsKey('id')) 'id': original['id']
        },
        key: key);
  }

  // ---------------- Services ----------------
  Future<void> saveService(Map<String, dynamic> service) async {
    _ensureInitialized();
    await _writePhotoRow(servicesBox, service);
  }

  // ---------------- Fuel Logs ----------------
  Future<void> saveFuelLog(Map<String, dynamic> fuelLog) async {
    _ensureInitialized();
    await _writePhotoRow(fuelLogsBox, fuelLog);
  }

  // ---------------- Reminders ----------------
  Future<void> saveReminder(Map<String, dynamic> reminder) async {
    _ensureInitialized();
    await _writePhotoRow(remindersBox, reminder);
  }

  Future<void> updateReminder(int index, Map<String, dynamic> reminder) async {
    _ensureInitialized();
    final key = remindersBox.keyAt(index);
    await _writePhotoRow(remindersBox, reminder, key: key);
  }

  Future<void> deleteReminder(int index, {dynamic id}) async {
    _ensureInitialized();
    final key = remindersBox.keys.firstWhere(
      (k) => id != null && remindersBox.get(k)?['id'] == id,
      orElse: () =>
          index < remindersBox.length ? remindersBox.keyAt(index) : null,
    );
    if (key == null) return;
    final photo = remindersBox.get(key)?['receiptPath'];
    await remindersBox.delete(key);
    await _discardUnused([photo]);
  }

  // สำหรับ AppState ใช้เข้าถึง box ตรง ๆ
  Box get remindersHiveBox => remindersBox;
}
