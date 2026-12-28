import 'package:flutter_test/flutter_test.dart';
import 'package:rakrot/services/fuel_calculator.dart';

void main() {
  group('FuelCalculator.forLog', () {
    test('calculates litersPerKm, litersPer100Km, kmPerLiter, and costPerKm between consecutive odometer logs', () {
      final logs = [
        {
          'id': 3,
          'carPlate': 'กข 1234',
          'mileage': 10400,
          'liters': 32.0,
          'totalAmount': 1100.0,
          'date': '2026-12-20T10:00:00',
        },
        {
          'id': 2,
          'carPlate': 'กข 1234',
          'mileage': null, // บิลที่ไม่ได้กรอกไมล์ ต้องถูกข้ามในการหาจุดอ้างอิงก่อนหน้า
          'liters': 10.0,
          'totalAmount': 350.0,
          'date': '2026-12-15T10:00:00',
        },
        {
          'id': 1,
          'carPlate': 'กข 1234',
          'mileage': 10000,
          'liters': 30.0,
          'totalAmount': 1000.0,
          'date': '2026-12-10T10:00:00',
        },
      ];

      final result = FuelCalculator.forLog(logs.first, logs);

      expect(result, isNotNull);
      expect(result!['distanceKm'], closeTo(400.0, 0.0001));
      expect(result['litersPerKm'], closeTo(0.08, 0.0001));
      expect(result['litersPer100Km'], closeTo(8.0, 0.0001));
      expect(result['kmPerLiter'], closeTo(12.5, 0.0001));
      expect(result['costPerKm'], closeTo(2.75, 0.0001));
    });

    test('returns null for first baseline log or zero-distance log without dividing by zero', () {
      final logs = [
        {
          'id': 2,
          'carPlate': 'กข 1234',
          'mileage': 10000,
          'liters': 20.0,
          'totalAmount': 700.0,
        },
        {
          'id': 1,
          'carPlate': 'กข 1234',
          'mileage': 10000,
          'liters': 30.0,
          'totalAmount': 1000.0,
        },
      ];

      expect(FuelCalculator.forLog(logs.last, logs), isNull);
      expect(FuelCalculator.forLog(logs.first, logs), isNull);
    });
  });

  group('FuelCalculator.summarize', () {
    test('excludes baseline fill liters from measured interval consumption for single car', () {
      final logs = [
        {
          'id': 1,
          'carPlate': 'กข 1234',
          'mileage': 10000,
          'liters': 30.0,
          'totalAmount': 950.0,
        },
        {
          'id': 2,
          'carPlate': 'กข 1234',
          'mileage': 10400,
          'liters': 32.0,
          'totalAmount': 1100.0,
        },
        {
          'id': 3,
          'carPlate': 'กข 1234',
          'mileage': 10900,
          'liters': 38.0,
          'totalAmount': 1375.0,
        },
      ];

      final summary = FuelCalculator.summarize(logs, carIdentifier: 'กข 1234');

      expect(summary.hasMeasuredData, isTrue);
      expect(summary.measuredLogsCount, 3);
      expect(summary.totalDistanceKm, closeTo(900.0, 0.0001));
      expect(summary.totalLitersUsed, closeTo(70.0, 0.0001));
      expect(summary.allLoggedLiters, closeTo(100.0, 0.0001));
      expect(summary.litersPerKm, closeTo(70.0 / 900.0, 0.0001));
      expect(summary.litersPer100Km, closeTo((70.0 / 900.0) * 100, 0.0001));
      expect(summary.kmPerLiter, closeTo(900.0 / 70.0, 0.0001));
      expect(summary.costPerKm, closeTo(2475.0 / 900.0, 0.0001));
    });

    test('returns unmeasured summary safely when only one mileage log exists', () {
      final logs = [
        {
          'id': 1,
          'carPlate': 'กข 1234',
          'mileage': 10000,
          'liters': 30.0,
          'totalAmount': 950.0,
        },
      ];

      final summary = FuelCalculator.summarize(logs, carIdentifier: 'กข 1234');

      expect(summary.hasMeasuredData, isFalse);
      expect(summary.measuredLogsCount, 1);
      expect(summary.allLoggedLiters, closeTo(30.0, 0.0001));
      expect(summary.litersPerKm, 0.0);
      expect(summary.kmPerLiter, 0.0);
      expect(summary.costPerKm, 0.0);
    });

    test('aggregates distance and liters per car separately when viewing all cars', () {
      final logs = [
        // Car A: 500 km, 40 L used
        {'id': 1, 'carPlate': 'กข 1111', 'mileage': 10000, 'liters': 35.0, 'totalAmount': 1100.0},
        {'id': 2, 'carPlate': 'กข 1111', 'mileage': 10500, 'liters': 40.0, 'totalAmount': 1300.0},
        // Car B: 300 km, 30 L used (odometer at 150,000!)
        {'id': 3, 'carPlate': 'คง 9999', 'mileage': 150000, 'liters': 45.0, 'totalAmount': 1500.0},
        {'id': 4, 'carPlate': 'คง 9999', 'mileage': 150300, 'liters': 30.0, 'totalAmount': 900.0},
      ];

      final summary = FuelCalculator.summarize(logs);

      expect(summary.hasMeasuredData, isTrue);
      expect(summary.totalDistanceKm, closeTo(800.0, 0.0001));
      expect(summary.totalLitersUsed, closeTo(70.0, 0.0001));
      expect(summary.litersPerKm, closeTo(70.0 / 800.0, 0.0001));
      expect(summary.costPerKm, closeTo(2200.0 / 800.0, 0.0001));
    });

    test('handles logs without carPlate and finds latestKnownMileage across fuel and service logs', () {
      final fuelLogs = [
        {'id': 1, 'carPlate': null, 'mileage': 5000, 'liters': 20.0, 'totalAmount': 600.0},
        {'id': 2, 'carPlate': '', 'mileage': 5250, 'liters': 25.0, 'totalAmount': 750.0},
        {'id': 3, 'carPlate': 'กข 1234', 'mileage': 42000, 'liters': 30.0, 'totalAmount': 950.0},
      ];
      final services = [
        {'id': 10, 'carPlate': 'กข 1234', 'mileage': 45500, 'cost': 1500.0},
      ];

      final summary = FuelCalculator.summarize(fuelLogs);
      expect(summary.hasMeasuredData, isTrue);
      expect(summary.totalDistanceKm, closeTo(250.0, 0.0001));
      expect(summary.litersPerKm, closeTo(0.10, 0.0001));

      expect(FuelCalculator.latestFuelMileage(fuelLogs, 'กข 1234'), 42000);
      expect(
        FuelCalculator.latestKnownMileage(
          fuelLogs: fuelLogs,
          services: services,
          carIdentifier: 'กข 1234',
        ),
        45500,
      );
    });
  });
}
