import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:rakrot/data/models/car_model.dart';
import 'package:rakrot/providers/app_state.dart';
import 'package:rakrot/services/expense_stats.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('uses fractional readings with an integer opening mileage', () {
    final stats = ExpenseStats.calculate([
      {'carPlate': 'A', 'date': '2025-12-31', 'mileage': 10000},
      {'carPlate': 'A', 'date': '2026-01-01', 'mileage': 10020.5, 'totalAmount': 41},
    ], [], DateTime(2026, 1), today: DateTime(2026, 2));
    expect(stats.distance, 20.5);
    expect(stats.costPerKm, 2);
  });

  final dec = DateTime(2025, 12);
  final jan = DateTime(2026, 1);
  final today = DateTime(2026, 2, 12);
  final logs = <Map<String, dynamic>>[
    {
      'carPlate': 'A',
      'date': '2025-12-31',
      'mileage': 10000,
      'totalAmount': 200
    },
    {
      'carPlate': 'A',
      'date': '2026-01-01',
      'mileage': 10150,
      'totalAmount': '250.25'
    },
    {
      'carPlate': 'A',
      'date': '2026-01-24',
      'mileage': null,
      'totalAmount': 49.75
    },
    {
      'carPlate': 'B',
      'date': '2026-01-22',
      'mileage': 130000,
      'totalAmount': 100
    },
    {
      'carPlate': 'B',
      'date': '2026-01-31',
      'mileage': 130100,
      'totalAmount': 100
    },
    {
      'carPlate': 'A',
      'date': '2026-02-01',
      'mileage': 10400,
      'totalAmount': 150
    },
  ];
  final services = <Map<String, dynamic>>[
    {'carPlate': 'A', 'date': '2026-01-25', 'mileage': 10200, 'cost': 100}
  ];
  ExpenseStats report(DateTime d, {bool year = false}) =>
      ExpenseStats.calculate(logs, services, d, yearly: year, today: today);
  test('compare January with December and combine distance by vehicle', () {
    final result = report(jan);
    expect(result.total, 60000);
    expect(result.distance, 300);
    expect(result.costPerKm, 2);
    expect(result.changeFrom(report(dec)), 200);
    expect(result.days, 31);
    expect(report(today).days, 12);
    expect(report(today).changeFrom(result), -75);
    expect(report(jan, year: true).total, 75000);
    expect(report(jan, year: true).distance, 500);
    expect(report(jan, year: true).days, 43);
  });
  test('no misleading ratios when data is absent', () {
    expect(report(dec).costPerKm, isNull);
    expect(report(dec).changeFrom(report(DateTime(2025, 11))), isNull);
    final mixed = ExpenseStats.calculate(
        logs,
        [
          ...services,
          {'carPlate': 'C', 'date': '2026-01-01', 'cost': 10}
        ],
        jan,
        today: today);
    expect(mixed.costPerKm, isNull);
    expect(mixed.total, 61000);
    expect(report(DateTime(2027)).days, 0);
  });
  test('budget persists by month and car, export, import and removal',
      () async {
    final dir = await Directory.systemTemp.createTemp('stats_test');
    addTearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });
    SharedPreferences.setMockInitialValues({});
    Hive.init(dir.path);
    Hive.registerAdapter(CarModelAdapter());
    final state = AppState();
    await state.loadAllData();
    await state.addCar({'plate': 'กข 1234'});
    await state.setBudget(jan, const ExpenseBudget.combined(30000));
    state.setSelectedCarFilter('กข 1234');
    expect(state.budgetFor(jan), isNull);
    await state.setBudget(jan, const ExpenseBudget.split(12000, 5000));
    final backup = state.exportBackupJson();
    final reopened = AppState();
    await reopened.loadAllData();
    expect(reopened.budgetFor(jan)?.total, 30000);
    reopened.setSelectedCarFilter('กข 1234');
    expect(reopened.budgetFor(jan)?.total, 17000);
    expect(reopened.budgetFor(dec), isNull);
    await reopened.setBudget(jan, null);
    expect(reopened.budgetFor(jan), isNull);
    expect(await reopened.importBackupJson(backup), isTrue);
    reopened.setSelectedCarFilter('กข 1234');
    expect(reopened.budgetFor(jan)?.fuel, 12000);
    await reopened.updateCar(0, {'plate': 'B'});
    expect(reopened.budgetFor(jan)?.service, 5000);
    await reopened.deleteCar(0, plate: 'B');
    reopened.setSelectedCarFilter('B');
    expect(reopened.budgetFor(jan), isNull);
    reopened.setSelectedCarFilter(null);
    expect(reopened.budgetFor(jan)?.total, 30000);
  });
}
