import '../services/service_forecast.dart';
import '../services/expense_stats.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/data_service.dart';
import '../services/fuel_calculator.dart';
import '../services/notification_service.dart';
import '../services/vehicle_documents.dart';

/// AppState - จัดการสถานะทั้งแอป (Global State Provider)
class AppState with ChangeNotifier {
  final DataService _dataService = DataService();
  bool _initialized = false;

  // ข้อมูล
  List<Map<String, dynamic>> _cars = [];
  List<Map<String, dynamic>> _services = [];
  List<Map<String, dynamic>> _fuelLogs = [];
  List<Map<String, dynamic>> _reminders = [];

  static const String _darkModePrefKey = 'is_dark_mode';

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

  Future<void> toggleDarkMode() async {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_darkModePrefKey, _isDarkMode);
    } catch (e) {
      if (kDebugMode) {
        print('Error saving dark mode preference: $e');
      }
    }
  }

  void setSelectedCarFilter(String? carIdentifier) {
    _selectedCarFilter = carIdentifier;
    notifyListeners();
  }

  /// กรองรายการซ่อมตามรถที่เลือก (ถ้าไม่เลือก คืนค่าทั้งหมด)
  List<Map<String, dynamic>> getFilteredServices({String? carIdentifier}) {
    final target = carIdentifier ?? _selectedCarFilter;
    if (target == null || target.isEmpty) return services;
    return services
        .where((s) => s['carIdentifier'] == target || s['carPlate'] == target)
        .toList();
  }

  /// กรองประวัติน้ำมันตามรถที่เลือก
  List<Map<String, dynamic>> getFilteredFuelLogs({String? carIdentifier}) {
    final target = carIdentifier ?? _selectedCarFilter;
    if (target == null || target.isEmpty) return fuelLogs;
    return fuelLogs
        .where((f) => f['carIdentifier'] == target || f['carPlate'] == target)
        .toList();
  }

  /// กรองการแจ้งเตือนตามรถที่เลือก
  List<Map<String, dynamic>> getFilteredReminders({String? carIdentifier}) {
    final target = carIdentifier ?? _selectedCarFilter;
    if (target == null || target.isEmpty) return reminders;
    return reminders
        .where((r) => r['carIdentifier'] == target || r['carPlate'] == target)
        .toList();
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
      final amt =
          double.tryParse(item['totalAmount']?.toString() ?? '0') ?? 0.0;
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

  /// คำนวณอัตราสิ้นเปลืองน้ำมันรายบิล (ลิตร/กม., ลิตร/100 กม., กม./ลิตร และ บาท/กม.)
  Map<String, double>? getFuelEconomyForLog(Map<String, dynamic> currentLog) {
    return FuelCalculator.forLog(currentLog, fuelLogs);
  }

  /// สรุปอัตราการใช้น้ำมันสะสมตามรถที่เลือก (หรือรวมทุกคันแบบแยกคำนวณรายคัน)
  FuelConsumptionSummary getFuelConsumptionSummary({String? carIdentifier}) {
    final target = carIdentifier ?? selectedCarFilter;
    return FuelCalculator.summarize(fuelLogs, carIdentifier: target);
  }

  /// ดึงเลขไมล์เติมน้ำมันล่าสุดของรถคันที่ระบุ
  double? getLatestFuelMileage(String? carIdentifier) {
    return FuelCalculator.latestFuelMileage(fuelLogs, carIdentifier);
  }

  /// ดึงเลขไมล์สูงสุดล่าสุดของรถคันที่ระบุ (เทียบทั้งประวัติน้ำมันและซ่อมบำรุง)
  double? getLatestCarMileage(String? carIdentifier) {
    return FuelCalculator.latestKnownMileage(
      fuelLogs: fuelLogs,
      services: services,
      carIdentifier: carIdentifier,
    );
  }

  // Each month maps the empty key (all cars) and individual plates to independent limits.
  final _budgets = <String, Map<String, ExpenseBudget>>{};
  String _monthKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  ExpenseBudget? budgetFor(DateTime date) =>
      _budgets[_monthKey(date)]?[selectedCarFilter ?? ''];

  Map<String, Map<String, ExpenseBudget>> _parseBudgets(Map data) => {
        for (final entry in data.entries)
          entry.key as String: {
            for (final item in (entry.value as Map).entries)
              item.key as String: ExpenseBudget.parse(item.value as Map)
          }
      };

  Future<void> _writeMonth(
      String month, Map<String, ExpenseBudget> values) async {
    if (values.isEmpty) {
      await _dataService.budgetsBox.delete(month);
      _budgets.remove(month);
    } else {
      await _dataService.budgetsBox
          .put(month, values.map((k, v) => MapEntry(k, v.toJson())));
      _budgets[month] = values;
    }
  }

  Future<void> setBudget(DateTime date, ExpenseBudget? budget) async {
    final month = _monthKey(date);
    final key = selectedCarFilter ?? '';
    final values = <String, ExpenseBudget>{...?_budgets[month]};
    if (budget == null) {
      values.remove(key);
    } else {
      values[key] = budget;
    }
    await _writeMonth(month, values);
    notifyListeners();
  }

  Future<void> _moveBudgets(String? oldPlate, String? newPlate) async {
    if (oldPlate == null || oldPlate.isEmpty) return;
    for (final month in _budgets.keys.toList()) {
      final values = {..._budgets[month]!};
      final old = values.remove(oldPlate);
      if (old == null) continue;
      if (newPlate != null && newPlate.isNotEmpty) values[newPlate] = old;
      await _writeMonth(month, values);
    }
  }

  /// คำนวณค่าใช้จ่ายรวมรายเดือนย้อนหลัง [months] เดือน (เรียงจากเก่าไปใหม่)
  List<Map<String, dynamic>> getMonthlyExpenses({
    int months = 6,
    String? carIdentifier,
  }) {
    final now = DateTime.now();
    final monthTotals = <String, double>{};
    final monthDates = <DateTime>[];

    for (int i = months - 1; i >= 0; i--) {
      final monthDate = DateTime(now.year, now.month - i, 1);
      final key =
          '${monthDate.year}-${monthDate.month.toString().padLeft(2, '0')}';
      monthDates.add(monthDate);
      monthTotals[key] = 0.0;
    }

    void addToMonth(dynamic dateVal, dynamic amountVal) {
      if (dateVal == null) return;
      final parsedDate = DateTime.tryParse(dateVal.toString());
      if (parsedDate == null) return;
      final key =
          '${parsedDate.year}-${parsedDate.month.toString().padLeft(2, '0')}';
      if (!monthTotals.containsKey(key)) return;
      final amount = double.tryParse(amountVal?.toString() ?? '0') ?? 0.0;
      monthTotals[key] = (monthTotals[key] ?? 0.0) + amount;
    }

    for (final s in getFilteredServices(carIdentifier: carIdentifier)) {
      addToMonth(s['date'], s['cost']);
    }
    for (final f in getFilteredFuelLogs(carIdentifier: carIdentifier)) {
      addToMonth(f['date'], f['totalAmount']);
    }

    return monthDates.map((d) {
      final key = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      return {
        'month': d,
        'total': monthTotals[key] ?? 0.0,
      };
    }).toList();
  }

  /// คำนวณระยะทางสะสมสำหรับเช็คระยะรอบถัดไปจากเลขไมล์จริงของรถ
  Map<String, double> getServiceIntervalProgress(
    String carPlate, {
    double defaultIntervalKm = 10000.0,
  }) {
    final carServices = getFilteredServices(carIdentifier: carPlate);
    final carFuelLogs = getFilteredFuelLogs(carIdentifier: carPlate);
    final carReminders = getFilteredReminders(carIdentifier: carPlate);

    double lastServiceMileage = 0.0;
    for (final s in carServices) {
      final m = double.tryParse(s['mileage']?.toString() ?? '0') ?? 0.0;
      if (m > lastServiceMileage) lastServiceMileage = m;
    }

    double latestMileage = lastServiceMileage;
    for (final f in carFuelLogs) {
      final m = double.tryParse(f['mileage']?.toString() ?? '0') ?? 0.0;
      if (m > latestMileage) latestMileage = m;
    }

    // ถ้ามีการแจ้งเตือนตามเลขไมล์ที่ยังไม่เสร็จและมากกว่าเลขไมล์ซ่อมล่าสุด ให้ใช้เป็นเป้าหมาย
    double targetInterval = defaultIntervalKm;
    double? nextDueMileage;
    for (final r in carReminders) {
      if (r['type'] == 'mileage' && !(r['isCompleted'] as bool? ?? false)) {
        final due = double.tryParse(r['dueMileage']?.toString() ?? '0') ?? 0.0;
        if (due > lastServiceMileage &&
            (nextDueMileage == null || due < nextDueMileage)) {
          nextDueMileage = due;
        }
      }
    }
    if (nextDueMileage != null && (nextDueMileage - lastServiceMileage) > 0) {
      targetInterval = nextDueMileage - lastServiceMileage;
    }

    double drivenSinceService = 0.0;
    if (lastServiceMileage > 0) {
      drivenSinceService =
          (latestMileage - lastServiceMileage).clamp(0.0, targetInterval);
    } else if (latestMileage > 0) {
      drivenSinceService = (latestMileage % targetInterval);
    }

    return {
      'currentKm': drivenSinceService,
      'targetKm': targetInterval,
      'latestMileage': latestMileage,
      'lastServiceMileage': lastServiceMileage,
    };
  }

  Future<void> _ensureInitialized() async {
    if (!_initialized) {
      await _dataService.init();
      try {
        final prefs = await SharedPreferences.getInstance();
        _isDarkMode = prefs.getBool(_darkModePrefKey) ?? false;
      } catch (e) {
        if (kDebugMode) {
          print('Error loading dark mode preference: $e');
        }
      }
      _budgets.addAll(_parseBudgets(_dataService.budgetsBox.toMap()));
      _initialized = true;
    }
  }

  /// โหลดข้อมูลทั้งหมด (ใช้ Future.wait เพื่อโหลดพร้อมกัน)
  ServiceForecast? forecast(Map row) => ServiceForecast.estimate(
      row, services.followedBy(fuelLogs), DateTime.now());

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
      await NotificationService().syncMileage(_reminders, forecast);

      if (kDebugMode) {
        print(
            'โหลดข้อมูลสำเร็จ: รถ ${_cars.length}, บริการ ${_services.length}, '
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
    final oldPlate = _cars[index]['plate'];
    await _dataService.updateCar(index, car);
    if (oldPlate != car['plate']) {
      await _moveBudgets(oldPlate, car['plate']);
      for (final doc in documents.where((row) => row['carPlate'] == oldPlate)) {
        await _saveDocumentRow(
            {...doc, 'carPlate': car['plate'], 'carIdentifier': car['plate']});
      }
      if (_selectedCarFilter == oldPlate) _selectedCarFilter = car['plate'];
    }
    await loadAllData();
    await syncDocuments();
  }

  Future<void> deleteCar(int index, {String? plate}) async {
    final removedPlate = plate ?? _cars[index]['plate'];
    final deletedReminderIds =
        await _dataService.deleteCar(index, plate: plate);
    await _moveBudgets(removedPlate, null);
    for (final reminderId in deletedReminderIds) {
      try {
        await NotificationService().cancel(reminderId);
      } catch (e) {
        if (kDebugMode) {
          print('Error cancelling notification $reminderId: $e');
        }
      }
    }
    if (plate != null && _selectedCarFilter == plate) {
      _selectedCarFilter = null;
    }
    await loadAllData();
    await syncDocuments();
  }

  // ==================== บริการ ====================
  void _logActivity(String action, String category) {
    if (kDebugMode) {
      debugPrint(
          '[Rakrot] ${DateTime.now().toIso8601String()} $actionรายการ$category');
    }
  }

  Future<void> editRecord(
      Map<String, dynamic> original, Map<String, dynamic> changes,
      {required bool fuel}) async {
    await _dataService.updateRecord(original, changes, fuel: fuel);
    _logActivity('แก้ไข', fuel ? 'เติมน้ำมัน' : 'ซ่อมบำรุง');
    await loadAllData();
  }

  Future<void> addService(Map<String, dynamic> service) async {
    await _dataService.saveService(service);
    _logActivity('เพิ่ม', 'ซ่อมบำรุง');
    await loadAllData();
  }

  Future<void> deleteService(Map<String, dynamic> original) async {
    await _dataService.deleteRecord(original, fuel: false);
    _logActivity('ลบ', 'ซ่อมบำรุง');
    await loadAllData();
  }

  // ==================== น้ำมัน ====================
  Future<void> addFuelLog(Map<String, dynamic> fuelLog) async {
    await _dataService.saveFuelLog(fuelLog);
    _logActivity('เพิ่ม', 'เติมน้ำมัน');
    await loadAllData();
  }

  Future<void> deleteFuelLog(Map<String, dynamic> original) async {
    await _dataService.deleteRecord(original, fuel: true);
    _logActivity('ลบ', 'เติมน้ำมัน');
    await loadAllData();
  }

  // ==================== เตือนความจำ ====================
  List<Map<String, dynamic>> get documents =>
      _reminders.where((r) => r['document'] != null).toList();

  Future<bool> syncDocuments() =>
      NotificationService().syncDocuments(documents);

  Future<void> _saveDocumentRow(Map<String, dynamic> row) async {
    final index = _reminders.indexWhere((r) => r['id'] == row['id']);
    if (index < 0) {
      await _dataService.saveReminder(row);
    } else {
      await _dataService.updateReminder(index, row);
    }
  }

  Future<void> setDocumentPhoto(
      String plate, VehicleDocument type, Uint8List? bytes) async {
    if (!_cars.any((c) => c['plate'] == plate)) {
      throw StateError('Car not found');
    }
    final old = documents
        .where((r) => r['carPlate'] == plate && r['document'] == type.name)
        .firstOrNull;
    if (bytes == null && old?['dueDate'] == null) {
      if (old == null) return;
      await _dataService.deleteReminder(_reminders.indexOf(old), id: old['id']);
    } else {
      final row = old ?? DocumentPlan.entry(_reminders, plate, type, null);
      await _saveDocumentRow({...row, 'receiptPath': bytes});
    }
    await loadAllData();
    _logActivity(bytes == null ? 'ลบ' : 'แนบ', 'รูปเอกสาร');
  }

  Future<bool> setDocument(
      String plate, VehicleDocument type, DateTime? expiry) async {
    if (!_cars.any((c) => c['plate'] == plate)) {
      throw StateError('Car not found');
    }
    if (expiry == null) {
      final row = documents.singleWhere(
          (r) => r['carPlate'] == plate && r['document'] == type.name);
      await _dataService.deleteReminder(_reminders.indexOf(row), id: row['id']);
    } else {
      await _saveDocumentRow(
          DocumentPlan.entry(_reminders, plate, type, expiry));
    }
    await loadAllData();
    _logActivity(expiry == null ? 'ลบ' : 'บันทึก', 'เอกสารรถ');
    return syncDocuments();
  }

  Future<void> addReminder(Map<String, dynamic> reminder) async {
    await _dataService.saveReminder(reminder);
    if (kDebugMode) {
      debugPrint('[Rakrot] Reminder saved');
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
      'version': '1.8.0',
      'exportedAt': DateTime.now().toIso8601String(),
      'cars': _cars,
      'services': _services,
      'fuelLogs': _fuelLogs,
      'reminders': _reminders,
      'monthlyBudgets': _budgets,
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Import ข้อมูลจาก JSON string เข้าสู่แอป (ล้างข้อมูลเดิมก่อนนำเข้าเพื่อป้องกันข้อมูลซ้ำ)
  bool _restoring = false;
  Future<bool> importBackupJson(String jsonString) async {
    if (_restoring || _isLoading) return false;
    _restoring = true;
    var staged = false;
    try {
      final dynamic decoded = json.decode(jsonString);
      if (decoded is! Map<String, dynamic>) return false;
      final Map<String, dynamic> data = decoded;
      if (data['app'] != 'Rakrot') return false;
      for (final key in ['cars', 'services', 'fuelLogs', 'reminders']) {
        final rows = data[key];
        if (rows is! List || rows.any((row) => row is! Map || row.isEmpty)) {
          return false;
        }
      }
      if (data.containsKey('monthlyBudgets') &&
          data['monthlyBudgets'] is! Map) {
        return false;
      }

      await _ensureInitialized();
      final restored = _parseBudgets(data['monthlyBudgets'] ?? {});
      for (final car in data['cars']) {
        for (final field in ['name', 'plate', 'year', 'id', 'imagePath']) {
          if (car[field] != null && car[field] is! String) return false;
        }
        if (car['plate'] == null && car['name'] == null) return false;
      }
      await _dataService.stageRestore();
      staged = true;
      await _dataService.clearAllData();
      _budgets.clear();
      for (final entry in restored.entries) {
        await _writeMonth(entry.key, entry.value);
      }

      // เพิ่มรถ
      if (data['cars'] is List) {
        for (var car in data['cars']) {
          if (car is Map) {
            await _dataService.saveCar(Map<String, dynamic>.from(car));
          }
        }
      }
      // เพิ่มซ่อม
      if (data['services'] is List) {
        for (var service in data['services']) {
          if (service is Map) {
            await _dataService.saveService(Map<String, dynamic>.from(service));
          }
        }
      }
      // เพิ่มน้ำมัน
      if (data['fuelLogs'] is List) {
        for (var fuelLog in data['fuelLogs']) {
          if (fuelLog is Map) {
            await _dataService.saveFuelLog(Map<String, dynamic>.from(fuelLog));
          }
        }
      }
      // เพิ่มเตือน
      if (data['reminders'] is List) {
        for (var reminder in data['reminders']) {
          if (reminder is Map) {
            await _dataService
                .saveReminder(Map<String, dynamic>.from(reminder));
          }
        }
      }

      _selectedCarFilter = null;
      await loadAllData();
      await syncDocuments();
      await _dataService.finishRestore();
      return true;
    } catch (e) {
      if (staged) {
        await _dataService.recoverRestore();
        _budgets
          ..clear()
          ..addAll(_parseBudgets(_dataService.budgetsBox.toMap()));
        await loadAllData();
      }
      if (kDebugMode) {
        print('Import error: $e');
      }
      return false;
    } finally {
      _restoring = false;
    }
  }
}
