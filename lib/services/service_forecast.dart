import 'package:intl/intl.dart';

class ServiceForecast {
  final double target;
  final double? latest, average;
  final DateTime? recorded, due;
  final DateTime today;
  ServiceForecast._(this.target, this.latest, this.average, this.recorded,
      this.due, this.today);

  static DateTime _day(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  static final km = NumberFormat('#,##0.###', 'th');
  static const leadDays = 7;
  double? get remaining => latest == null
      ? null
      : (target - latest!).clamp(0.0, double.infinity).toDouble();
  int? get days => due?.difference(today).inDays;

  static ServiceForecast? estimate(
      Map reminder, Iterable<Map> rows, DateTime now) {
    if (reminder['type'] != 'mileage' || reminder['isCompleted'] == true) {
      return null;
    }
    final target = double.tryParse('${reminder['dueMileage']}');
    final plate = (reminder['carPlate'] ?? reminder['carIdentifier'] ?? '')
        .toString()
        .trim();
    if (plate.isEmpty || target == null || !target.isFinite || target <= 0) {
      return null;
    }
    final today = _day(now);
    final daily = <DateTime, double>{};
    for (final row in rows) {
      if ((row['carPlate'] ?? row['carIdentifier'] ?? '').toString().trim() !=
          plate) {
        continue;
      }
      final date = DateTime.tryParse('${row['date']}')?.toLocal();
      final value = double.tryParse('${row['mileage']}');
      if (date == null ||
          date.isAfter(now) ||
          value == null ||
          !value.isFinite ||
          value <= 0) {
        continue;
      }
      final day = _day(date);
      if (value > (daily[day] ?? 0)) daily[day] = value;
    }
    final dates = daily.keys.toList()..sort();
    if (dates.isEmpty) {
      return ServiceForecast._(target, null, null, null, null, today);
    }
    final end = dates.last;
    final last = daily[end]!;
    double? rate;
    DateTime? due;
    // Use the most recent continuous readings, falling back to one longer interval.
    var start = end;
    for (final date in dates.reversed.skip(1)) {
      if (daily[date]! > daily[start]!) break;
      if (end.difference(date).inDays > 90 && start != end) break;
      start = date;
    }
    if (start != end && last > daily[start]!) {
      rate = (last - daily[start]!) / end.difference(start).inDays;
      final estimate = (target - last) / rate;
      if (estimate > 0 && estimate <= 36525) {
        due = end.add(Duration(days: (estimate - 1e-9).ceil().clamp(1, 36525)));
      }
    }
    return ServiceForecast._(target, last, rate, end, due, today);
  }

  String get summary {
    if (latest == null) return 'ครบกำหนด ${km.format(target)} กม.';
    if (remaining == 0) return 'ถึงระยะแล้ว • ${km.format(target)} กม.';
    final left = 'เหลือ ${km.format(remaining)} กม.';
    if (days == null) return left;
    return days! <= 0 ? 'ควรตรวจเลขไมล์วันนี้' : '$left • อีกประมาณ $days วัน';
  }

  String get details {
    final date = DateFormat('d MMM yyyy', 'th');
    return [
      if (recorded != null)
        'ล่าสุด ${km.format(latest)} กม. • ${date.format(recorded!)}',
      if (remaining != null && remaining! > 0)
        'เหลือ ${km.format(remaining)} กม.',
      if (average != null) 'เฉลี่ย ${km.format(average)} กม./วัน',
      if (due != null) 'คาดว่าครบ ${date.format(due!)}',
      if (days != null && days! > 0) 'อีกประมาณ $days วัน',
      if (days != null && days! <= 0) 'ถึงวันคาดการณ์แล้ว กรุณาอัปเดตเลขไมล์',
      if (remaining == 0) 'ถึงระยะเช็กแล้ว',
      if (average == null && remaining != 0)
        'บันทึกเลขไมล์ที่เพิ่มขึ้นอย่างน้อย 2 ครั้งในคนละวันเพื่อคาดการณ์',
    ].join('\n');
  }

  DateTime? get alertTime {
    if (due == null) return null;
    return DateTime(due!.year, due!.month, due!.day - leadDays, 9);
  }
}
