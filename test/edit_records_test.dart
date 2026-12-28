import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rakrot/data/models/car_model.dart';
import 'package:rakrot/providers/app_state.dart';
import 'package:rakrot/screens/fuel/fuel_log_screen.dart';
import 'package:rakrot/screens/service/service_log_screen.dart';

class PreviewState extends AppState {
  final AppState source;
  PreviewState(this.source);
  Map<String, dynamic>? saved;
  @override
  List<Map<String, dynamic>> get cars => source.cars;
  @override
  List<Map<String, dynamic>> get services => source.services;
  @override
  List<Map<String, dynamic>> get fuelLogs => source.fuelLogs;

  @override
  Future<void> editRecord(
      Map<String, dynamic> original, Map<String, dynamic> changes,
      {required bool fuel}) async {
    saved = {...original, ...changes};
  }

  @override
  Future<void> addReminder(Map<String, dynamic> reminder) async =>
      fail('Unexpected reminder');
}

void main() {
  late Directory temp;
  final state = AppState();
  setUpAll(() async {
    await initializeDateFormatting('th');
    SharedPreferences.setMockInitialValues({});
    temp = await Directory.systemTemp.createTemp('rakrot_edit');
    Hive.init(temp.path);
    Hive.registerAdapter(CarModelAdapter());
    await state.loadAllData();
    await state.addCar({'plate': 'A', 'name': 'Car'});
    await state.addCar({'plate': 'B', 'name': 'Other'});
    state.setSelectedCarFilter('A');
    for (final id in [1, 2, 3]) {
      await state.addFuelLog({
        'id': id,
        'carPlate': id == 1 ? 'B' : 'A',
        'date': '2025-01-0${id}T12:30:00',
        'mileage': id * 100,
        'totalAmount': 300.0,
        'liters': 10.0,
        'pricePerLiter': 30.0,
        'fuelType': 'ดีเซล B7'
      });
    }
    await state.addService({
      'id': 4,
      'carPlate': 'A',
      'date': '2025-02-01',
      'serviceType': 'ยาง',
      'cost': 800.0,
      'note': 'เดิม',
      'mileage': 500,
      'receiptPath': 'receipt.jpg'
    });
  });
  tearDownAll(() async {
    await Hive.close();
    await temp.delete(recursive: true);
  });

  final preview = PreviewState(state)..setSelectedCarFilter('A');
  Widget app(Widget screen) => ChangeNotifierProvider<AppState>.value(
      value: preview, child: MaterialApp(home: screen));

  testWidgets('edit filtered fuel row, enforce mileage and retain time',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(650, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(app(const FuelLogScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('แก้ไขรายการเติมน้ำมัน').last);
    await tester.pumpAndSettle();
    final km = find.byKey(const Key('fuel_mileage_input'));
    await tester.enterText(km, '350');
    await tester.tap(find.text('บันทึกการแก้ไข'));
    await tester.pumpAndSettle();
    expect(find.text('ต้องไม่เกิน 300 กม.'), findsOneWidget);
    await tester.enterText(km, '220');
    await tester.enterText(find.byKey(const Key('fuel_amount_input')), '600');
    await tester.tap(find.text('บันทึกการแก้ไข'));
    await tester.pumpAndSettle();
    expect(preview.saved?['id'], 2);
    await tester.pumpAndSettle();
    expect(preview.saved!, containsPair('mileage', 220));
    expect(preview.saved!, containsPair('date', '2025-01-02T12:30:00'));
    expect(preview.saved!, containsPair('liters', 20.0));
    expect(state.fuelLogs.length, 3);
  });

  testWidgets('service edit preserves receipt without adding reminders',
      (tester) async {
    await tester.pumpWidget(app(const ServiceLogScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('แก้ไขรายการซ่อมบำรุง'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'ยางใหม่');
    await tester.tap(find.text('บันทึกการแก้ไข'));
    await tester.pumpAndSettle();
    final row = preview.saved!;
    expect(row['serviceType'], 'ยางใหม่');
    expect(row['receiptPath'], 'receipt.jpg');
    expect(row['id'], 4);
    expect(state.reminders, isEmpty);
  });
  test('stale write rejected and log excludes personal details', () async {
    await state.loadAllData();
    final messages = <String>[];
    final previous = debugPrint;
    addTearDown(() => debugPrint = previous);
    debugPrint = (message, {wrapWidth}) {
      if (message != null && message.startsWith('[Rakrot]')) messages.add(message);
    };
    final fuel = state.getFilteredFuelLogs().last;
    await state.editRecord(fuel, {'totalAmount': 600.0}, fuel: true);
    expect(state.getTotalFuelCost(), 900);
    expect(state.fuelLogs.singleWhere((row) => row['id'] == 1)['totalAmount'],
        300);
    expect(state.fuelLogs.length, 3);
    final row = state.services.single;
    await state.editRecord(row, {'cost': 900.0}, fuel: false);
    await expectLater(
        state.editRecord(row, {'cost': 1.0}, fuel: false), throwsStateError);
    expect(state.getTotalServiceCost(), 900);
    await state.deleteFuelLog(state.getFilteredFuelLogs().last);
    expect(state.fuelLogs.map((row) => row['id']), [3, 1]);
    expect(messages.map((line) => line.split(' ').last), [
      'แก้ไขรายการเติมน้ำมัน',
      'แก้ไขรายการซ่อมบำรุง',
      'ลบรายการเติมน้ำมัน',
    ]);
    expect(Hive.isBoxOpen('activity'), isFalse);
  });
}
