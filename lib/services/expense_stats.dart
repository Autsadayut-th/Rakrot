// Amounts are summed in satang so a budget matches its receipts exactly.
class ExpenseBudget {
  final int fuel, service, total;
  const ExpenseBudget.combined(this.total)
      : fuel = 0,
        service = 0;
  const ExpenseBudget.split(this.fuel, this.service) : total = fuel + service;
  bool get split => fuel + service > 0;
  Map<String, int> toJson() =>
      split ? {'fuel': fuel, 'service': service} : {'total': total};

  factory ExpenseBudget.parse(Map row) {
    final budget = row.containsKey('total')
        ? ExpenseBudget.combined(row['total'])
        : ExpenseBudget.split(row['fuel'], row['service']);
    if (budget.fuel < 0 || budget.service < 0 || budget.total <= 0) {
      throw const FormatException('Invalid budget');
    }
    return budget;
  }
}

class ExpenseStats {
  final int fuel, service, count, days;
  final double distance;
  final bool incomplete;
  const ExpenseStats._(this.fuel, this.service, this.count, this.distance,
      this.days, this.incomplete);
  int get total => fuel + service;
  double? get costPerKm =>
      distance > 0 && !incomplete ? total / 100 / distance : null;
  double? changeFrom(ExpenseStats previous) => previous.total > 0
      ? (total - previous.total) * 100 / previous.total
      : null;

  static ExpenseStats calculate(List<Map<String, dynamic>> fuelLogs,
      List<Map<String, dynamic>> services, DateTime period,
      {bool yearly = false, DateTime? today}) {
    final start = DateTime(period.year, yearly ? 1 : period.month);
    final end = DateTime(start.year, start.month + (yearly ? 12 : 1));
    final now = today ?? DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final until = tomorrow.isBefore(end) ? tomorrow : end;
    int ordinal(DateTime d) =>
        DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    final days = (ordinal(until) - ordinal(start)).clamp(0, 366);
    final before = <String, double>{};
    final readings = <String, ({double low, double high})>{};
    final cars = <String>{};
    int fuel = 0, service = 0, count = 0;
    void add(Map row, bool isFuel) {
      final date = DateTime.tryParse('${row['date']}')?.toLocal();
      if (date == null || !date.isBefore(until)) return;
      final plate = row['carPlate']?.toString().trim() ?? '';
      final key =
          plate.isEmpty ? row['carIdentifier']?.toString().trim() ?? '' : plate;
      final km = double.tryParse('${row['mileage']}') ?? 0.0;
      if (date.isBefore(start)) {
        if (km > (before[key] ?? 0)) before[key] = km;
        return;
      }
      final amount = double.tryParse('${row[isFuel ? 'totalAmount' : 'cost']}');
      if (amount == null || !amount.isFinite || amount < 0) return;
      if (isFuel) {
        fuel += (amount * 100).round();
      } else {
        service += (amount * 100).round();
      }
      count++;
      cars.add(key);
      if (km <= 0) return;
      final last = readings[key];
      readings[key] = (
        low: last == null || km < last.low ? km : last.low,
        high: last == null || km > last.high ? km : last.high
      );
    }

    for (final row in fuelLogs) {
      add(row, true);
    }
    for (final row in services) {
      add(row, false);
    }
    double distance = 0;
    bool incomplete = false;
    for (final car in cars) {
      final range = readings[car];
      if (range == null || car.isEmpty || (before[car] ?? 0) > range.low) {
        incomplete = true;
        continue;
      }
      // Assign each mileage interval to the period of its closing reading.
      final delta = range.high - (before[car] ?? range.low);
      if (delta == 0) incomplete = true;
      distance += delta;
    }
    return ExpenseStats._(fuel, service, count, distance, days, incomplete);
  }
}
