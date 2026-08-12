import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../data/data_service.dart';

/// AppState - จัดการสถานะทั้งแอป (Global State Provider)
class AppState with ChangeNotifier {
  final DataService _dataService = DataService();
  bool _initialized = false;

  // ข้อมูล
  List<Map<String, dynamic>> _cars = [];
  List<Map<String, dynamic>> _services = [];
  List<Map<String, dynamic>> _fuelLogs = [];
  List<Map<String, dynamic>> _reminders = [];

  bool _isLoading = false;
  bool _isDarkMode = false;
  String? _selectedCarFilter; // null = ดูทั้งหมด, หรือใส่ car plate/name/id

  // Getters
  List<Map<String, dynamic>> get cars => List.unmodifiable(_cars);
  List<Map<String, dynamic>> get services => List.unmodifiable(_services);
  List<Map<String, dynamic>> get fuelLogs => List.unmodifiable(_fuelLogs);
  List<Map<String, dynamic>> get reminders => List.unmodifiable(_reminders);
  bool get isLoading => _isLoading;
  bool get isDarkMode => _isDarkMode;
  String? get selectedCarFilter => _selectedCarFilter;

  void toggleDarkMode() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }

  void setSelectedCarFilter(String? carIdentifier) {
    _selectedCarFilter = carIdentifier;
    notifyListeners();
  }

  /// กรองรายการซ่อมตามรถที่เลือก (ถ้าไม่เลือก คืนค่าทั้งหมด)
  List<Map<String, dynamic>> getFilteredServices({String? carIdentifier}) {
    final target = carIdentifier ?? _selectedCarFilter;
    if (target == null || target.isEmpty) return services;
    return services.where((s) => s['carIdentifier'] == target || s['carPlate'] == target).toList();
  }

  /// กรองประวัติน้ำมันตามรถที่เลือก
  List<Map<String, dynamic>> getFilteredFuelLogs({String? carIdentifier}) {
    final target = carIdentifier ?? _selectedCarFilter;
    if (target == null || target.isEmpty) return fuelLogs;
    return fuelLogs.where((f) => f['carIdentifier'] == target || f['carPlate'] == target).toList();
  }

  /// กรองการแจ้งเตือนตามรถที่เลือก
  List<Map<String, dynamic>> getFilteredReminders({String? carIdentifier}) {
    final target = carIdentifier ?? _selectedCarFilter;
    if (target == null || target.isEmpty) return reminders;
    return reminders.where((r) => r['carIdentifier'] == target || r['carPlate'] == target).toList();
  }

  // ==================== Analytics & Stats ====================

  /// รวมค่าซ่อมบำรุงทั้งหมด
  double getTotalServiceCost({String? carIdentifier}) {
    final list = getFilteredServices(carIdentifier: carIdentifier);
    return list.fold(0.0, (sum, item) {
      final cost = double.tryParse(item['cost']?.toString() ?? '0') ?? 0.0;
      return sum + cost;
    });
  }

  /// รวมค่าน้ำมันทั้งหมด
  double getTotalFuelCost({String? carIdentifier}) {
    final list = getFilteredFuelLogs(carIdentifier: carIdentifier);
    return list.fold(0.0, (sum, item) {
      final amt = double.tryParse(item['totalAmount']?.toString() ?? '0') ?? 0.0;
      return sum + amt;
    });
  }

  /// รวมค่าใช้จ่ายทั้งหมด (ซ่อม + น้ำมัน)
  double getTotalCost({String? carIdentifier}) {
    return getTotalServiceCost(carIdentifier: carIdentifier) +
        getTotalFuelCost(carIdentifier: carIdentifier);
  }

  /// รวมจำนวนลิตรที่เติม
  double getTotalFuelLiters({String? carIdentifier}) {
    final list = getFilteredFuelLogs(carIdentifier: carIdentifier);
    return list.fold(0.0, (sum, item) {
      final liters = double.tryParse(item['liters']?.toString() ?? '0') ?? 0.0;
      return sum + liters;
    });
  }

  /// คำนวณอัตราสิ้นเปลืองน้ำมัน (กม./ลิตร และ บาท/กม.)
  Map<String, double>? getFuelEconomyForLog(Map<String, dynamic> currentLog) {
    final plate = currentLog['carPlate'];
    final currentMileage = double.tryParse(currentLog['mileage']?.toString() ?? '0') ?? 0.0;
    final liters = double.tryParse(currentLog['liters']?.toString() ?? '0') ?? 0.0;
    final totalAmount = double.tryParse(currentLog['totalAmount']?.toString() ?? '0') ?? 0.0;

    if (currentMileage <= 0 || liters <= 0) return null;

    final carLogs = _fuelLogs.where((l) => plate == null || l['carPlate'] == plate).toList();
    carLogs.sort((a, b) {
      final mA = double.tryParse(a['mileage']?.toString() ?? '0') ?? 0.0;
      final mB = double.tryParse(b['mileage']?.toString() ?? '0') ?? 0.0;
      return mB.compareTo(mA);
    });

    final currentIndex = carLogs.indexWhere((l) => l['id'] == currentLog['id']);
    if (currentIndex == -1 || currentIndex >= carLogs.length - 1) return null;

    final prevLog = carLogs[currentIndex + 1];
    final prevMileage = double.tryParse(prevLog['mileage']?.toString() ?? '0') ?? 0.0;

    final distance = currentMileage - prevMileage;
    if (distance <= 0) return null;

    final kmPerLiter = distance / liters;
    final costPerKm = totalAmount / distance;

    return {
      'kmPerLiter': kmPerLiter,
      'costPerKm': costPerKm,
    };
  }

  Future<void> _ensureInitialized() async {
    if (!_initialized) {
      await _dataService.init();
      _initialized = true;
    }
  }

  /// โหลดข้อมูลทั้งหมด (ใช้ Future.wait เพื่อโหลดพร้อมกัน)
  Future<void> loadAllData() async {
    if (_isLoading) return;

    await _ensureInitialized();
    _isLoading = true;
    notifyListeners();

    try {
      final results = await Future.wait([
        _dataService.getCars(),
        _dataService.getServices(),
        _dataService.getFuelLogs(),
        _dataService.getReminders(),
      ]);

      final carsData = results[0];
      final servicesData = results[1];
      final fuelLogsData = results[2];
      final remindersData = results[3];

      // เรียงลำดับล่าสุดก่อน
      servicesData.sort((a, b) => (b['date'] ?? '').compareTo(a['date'] ?? ''));
      fuelLogsData.sort((a, b) => (b['date'] ?? '').compareTo(a['date'] ?? ''));

      _cars = carsData;
      _services = servicesData;
      _fuelLogs = fuelLogsData;
      _reminders = remindersData;

      if (kDebugMode) {
        print('โหลดข้อมูลสำเร็จ: รถ ${_cars.length}, บริการ ${_services.length}, '
            'น้ำมัน ${_fuelLogs.length}, เตือน ${_reminders.length}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error loading data: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==================== รถยนต์ ====================
  Future<void> addCar(Map<String, dynamic> car) async {
    await _dataService.saveCar(car);
    await loadAllData();
  }

  Future<void> updateCar(int index, Map<String, dynamic> car) async {
    await _dataService.updateCar(index, car);
    await loadAllData();
  }

  Future<void> deleteCar(int index, {String? plate}) async {
    await _dataService.deleteCar(index, plate: plate);
    await loadAllData();
  }

  // ==================== บริการ ====================
  Future<void> addService(Map<String, dynamic> service) async {
    await _dataService.saveService(service);
    await loadAllData();
  }

  Future<void> deleteService(int index, {dynamic id}) async {
    await _dataService.deleteService(index, id: id);
    await loadAllData();
  }

  // ==================== น้ำมัน ====================
  Future<void> addFuelLog(Map<String, dynamic> fuelLog) async {
    await _dataService.saveFuelLog(fuelLog);
    await loadAllData();
  }

  Future<void> deleteFuelLog(int index, {dynamic id}) async {
    await _dataService.deleteFuelLog(index, id: id);
    await loadAllData();
  }

  // ==================== เตือนความจำ ====================
  Future<void> addReminder(Map<String, dynamic> reminder) async {
    await _dataService.saveReminder(reminder);
    if (kDebugMode) {
      print('เพิ่ม reminder สำเร็จ: $reminder');
    }
    await loadAllData();
  }

  Future<void> deleteReminder(int index, {dynamic id}) async {
    await _dataService.deleteReminder(index, id: id);
    await loadAllData();
  }

  /// สลับสถานะเสร็จ/ยังไม่เสร็จ
  Future<void> toggleReminderComplete(int index) async {
    final key = _dataService.remindersHiveBox.keyAt(index);

    final reminder = Map<String, dynamic>.from(_reminders[index]);
    reminder['isCompleted'] = !(reminder['isCompleted'] as bool? ?? false);

    await _dataService.remindersHiveBox.put(key, reminder);
    await loadAllData();
  }

  // ==================== Backup & Restore ====================

  /// Export ข้อมูลทั้งหมดเป็น JSON string
  String exportBackupJson() {
    final data = {
      'app': 'Rakrot',
      'version': '1.0.0',
      'exportedAt': DateTime.now().toIso8601String(),
      'cars': _cars,
      'services': _services,
      'fuelLogs': _fuelLogs,
      'reminders': _reminders,
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Import ข้อมูลจาก JSON string เข้าสู่แอป
  Future<bool> importBackupJson(String jsonString) async {
    try {
      final Map<String, dynamic> data = json.decode(jsonString);
      if (data['app'] != 'Rakrot') return false;

      // เพิ่มรถ
      if (data['cars'] is List) {
        for (var car in data['cars']) {
          await _dataService.saveCar(Map<String, dynamic>.from(car));
        }
      }
      // เพิ่มซ่อม
      if (data['services'] is List) {
        for (var service in data['services']) {
          await _dataService.saveService(Map<String, dynamic>.from(service));
        }
      }
      // เพิ่มน้ำมัน
      if (data['fuelLogs'] is List) {
        for (var fuelLog in data['fuelLogs']) {
          await _dataService.saveFuelLog(Map<String, dynamic>.from(fuelLog));
        }
      }
      // เพิ่มเตือน
      if (data['reminders'] is List) {
        for (var reminder in data['reminders']) {
          await _dataService.saveReminder(Map<String, dynamic>.from(reminder));
        }
      }

      await loadAllData();
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Import error: $e');
      }
      return false;
    }
  }
}
