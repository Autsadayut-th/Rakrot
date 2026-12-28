import 'package:flutter_test/flutter_test.dart';
import 'package:rakrot/services/fuel_calculator.dart';

void main() {
  Map<String, dynamic> bill(String date, int? km, int liters,
          {bool full = true, String car = 'A'}) =>
      {
        'carPlate': car,
        'date': date,
        'liters': liters,
        'mileage': km,
        'totalAmount': liters * 30,
        'fullTank': full
      };

  test('partial receipts close only at the next full tank, across years', () {
    final logs = [
      bill('2025-12-25', 100, 40),
      bill('2025-12-31', null, 10, full: false),
      bill('2026-01-05', 300, 10),
      bill('2026-02-02', 350, 5, full: false),
    ];
    final result = FuelCalculator.summarize(logs.reversed.toList());
    expect(result.totalLitersUsed, 20);
    expect(result.allLoggedLiters, 65);
    expect(result.kmPerLiter, 10);
    expect(result.costPerKm, 3);
    expect(FuelCalculator.forLog(logs[1], logs), isNull);
    expect(FuelCalculator.forLog(logs[2], logs)!['costPerKm'], 3);
    final trend = FuelCalculator.monthly(logs, now: DateTime(2026, 2));
    expect(trend.map((m) => m.kmPerLiter), [null, null, null, null, 10, null]);
    logs[2]['fullTank'] = false;
    expect(FuelCalculator.summarize(logs).hasMeasuredData, isFalse);
  });
  test('weighted monthly rate per car and all cars with missing months', () {
    final logs = [
      bill('2026-01-01', 100, 10),
      bill('2026-02-02', 200, 10),
      bill('2026-02-10', 500, 15),
      bill('2026-01-15', 10000, 30, car: 'B'),
      bill('2026-02-28', 10100, 25, car: 'B')
    ];
    final now = DateTime(2026, 2);
    expect(FuelCalculator.monthly(logs, now: now).last.kmPerLiter, 10);
    expect(
        FuelCalculator.monthly(logs, now: now, carIdentifier: 'A')
            .last
            .kmPerLiter,
        16);
  });
  test('legacy estimates never establish a confirmed baseline', () {
    final logs = [
      bill('2026-01-01', 100, 10)..remove('fullTank'),
      bill('2026-01-02', 200, 10)..remove('fullTank'),
      bill('2026-02-01', 300, 5)
    ];
    expect(FuelCalculator.summarize(logs).estimated, isTrue);
    logs.add(bill('2026-03-01', 500, 10));
    expect(FuelCalculator.summarize(logs).estimated, isFalse);
    expect(FuelCalculator.summarize(logs).kmPerLiter, 20);
  });
}
