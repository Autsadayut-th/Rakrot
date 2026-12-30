import 'package:flutter_test/flutter_test.dart';
import 'package:rakrot/services/service_forecast.dart';

void main() {
  final today = DateTime(2026, 1, 31, 12);
  final reminder = {'type': 'mileage', 'carPlate': 'A', 'dueMileage': '50000'};
  Map row(int days, double km, [String plate = 'A']) => {
        'date': DateTime(2026, 1, 31 - days).toIso8601String(),
        'carPlate': plate,
        'mileage': km
      };
  ServiceForecast forecast(List<Map> rows) =>
      ServiceForecast.estimate(reminder, rows, today)!;
  test('uses daily maximum per car, fractional km and rounds up days', () {
    final f = forecast([
      row(0, 45250.5),
      row(0, 45249),
      row(10, 44730.5),
      row(1, 60000, 'B'),
      row(-1, 60000)
    ]);
    expect(f.average, 52);
    expect(f.remaining, 4749.5);
    expect(f.days, 92);
    expect(f.alertTime, DateTime(2026, 4, 26, 9));
  });
  test('does not move projection forward on reopening', () {
    final f = forecast([row(10, 49900), row(20, 49800)]);
    expect(f.days, 0);
  });
  test('no rate for missing, same day, flat or decreasing readings', () {
    for (final rows in <List<Map>>[
      [],
      [row(0, 1), row(0, 2)],
      [row(2, 1), row(0, 1)],
      [row(2, 3), row(0, 2)]
    ]) {
      expect(forecast(rows).due, isNull);
    }
  });
  test('reached target and completed reminders', () {
    expect(forecast([row(0, 50000)]).remaining, 0);
    expect(
        ServiceForecast.estimate({...reminder, 'isCompleted': true}, [], today),
        isNull);
  });
}
