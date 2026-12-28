class FuelConsumptionSummary {
  final bool hasMeasuredData;
  final bool estimated;
  final double litersPerKm;
  final double litersPer100Km;
  final double kmPerLiter;
  final double costPerKm;
  final double totalDistanceKm;
  final double totalLitersUsed;
  final double allLoggedLiters;
  final int measuredLogsCount;

  const FuelConsumptionSummary({
    required this.hasMeasuredData,
    this.estimated = false,
    required this.litersPerKm,
    required this.litersPer100Km,
    required this.kmPerLiter,
    required this.costPerKm,
    required this.totalDistanceKm,
    required this.totalLitersUsed,
    required this.allLoggedLiters,
    required this.measuredLogsCount,
  });

  const FuelConsumptionSummary.unmeasured({
    required this.allLoggedLiters,
    required this.measuredLogsCount,
  })  : hasMeasuredData = false,
        estimated = false,
        litersPerKm = 0.0,
        litersPer100Km = 0.0,
        kmPerLiter = 0.0,
        costPerKm = 0.0,
        totalDistanceKm = 0.0,
        totalLitersUsed = 0.0;
}

class FuelCalculator {
  FuelCalculator._();

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  static String _carKey(Map<String, dynamic> item) {
    final plate = item['carPlate']?.toString().trim() ?? '';
    if (plate.isNotEmpty) return plate;
    return item['carIdentifier']?.toString().trim() ?? '';
  }

  static bool _matchesCar(Map<String, dynamic> item, String? carIdentifier) {
    final target = carIdentifier?.trim() ?? '';
    if (target.isEmpty) return true;
    final itemPlate = item['carPlate']?.toString().trim() ?? '';
    final itemId = item['carIdentifier']?.toString().trim() ?? '';
    return itemPlate == target || itemId == target;
  }

  static bool _matchesTargetBucket(
      Map<String, dynamic> item, String? carIdentifier) {
    final target = carIdentifier?.trim() ?? '';
    if (target.isEmpty) {
      return _carKey(item).isEmpty;
    }
    return _matchesCar(item, target);
  }

  // Keep estimates from old receipts separate from confirmed full-tank cycles.
  static Iterable<_Cycle> _cycles(List<Map<String, dynamic>> logs) sync* {
    final buckets = <String, List<Map<String, dynamic>>>{};
    for (final log in logs) {
      buckets.putIfAbsent(_carKey(log), () => []).add(log);
    }
    for (final rows in buckets.values) {
      rows.sort((a, b) {
        final date = (a['date'] ?? '')
            .toString()
            .compareTo((b['date'] ?? '').toString());
        return date != 0
            ? date
            : _toDouble(a['mileage']).compareTo(_toDouble(b['mileage']));
      });
      final confirmed = <_Cycle>[];
      final estimates = <_Cycle>[];
      double? start, legacy;
      double liters = 0, cost = 0;
      for (final row in rows) {
        final km = _toDouble(row['mileage']);
        final amount = _toDouble(row['totalAmount']);
        final fuel = _toDouble(row['liters']);
        if (fuel <= 0 || !fuel.isFinite) {
          start = legacy = null;
          continue;
        }
        if (row['fullTank'] == null && km > 0) {
          if (legacy != null && km > legacy) {
            estimates.add((
              end: row,
              distance: km - legacy,
              liters: fuel,
              cost: amount,
              estimated: true
            ));
          }
          legacy = km;
        } else if (row['fullTank'] != null) {
          legacy = null;
        }
        if (start != null) {
          liters += fuel;
          cost += amount;
        }
        if (row['fullTank'] != true || km <= 0) continue;
        if (start != null && km > start) {
          confirmed.add((
            end: row,
            distance: km - start,
            liters: liters,
            cost: cost,
            estimated: false
          ));
        }
        start = km;
        liters = cost = 0;
      }
      yield* confirmed.isEmpty ? estimates : confirmed;
    }
  }

  static Map<String, double>? forLog(
      Map<String, dynamic> currentLog, List<Map<String, dynamic>> allFuelLogs) {
    final car = _carKey(currentLog);
    for (final cycle
        in _cycles(allFuelLogs.where((l) => _carKey(l) == car).toList())) {
      if (!identical(cycle.end, currentLog) &&
          (currentLog['id'] == null || currentLog['id'] != cycle.end['id'])) {
        continue;
      }
      return {
        'distanceKm': cycle.distance,
        'litersPerKm': cycle.liters / cycle.distance,
        'litersPer100Km': 100 * cycle.liters / cycle.distance,
        'kmPerLiter': cycle.distance / cycle.liters,
        'costPerKm': cycle.cost / cycle.distance,
      };
    }
    return null;
  }

  // Assign a complete interval to its closing month, even across a year boundary.
  static List<({DateTime month, double? kmPerLiter, bool estimated})> monthly(
      List<Map<String, dynamic>> logs,
      {DateTime? now,
      String? carIdentifier}) {
    final today = now ?? DateTime.now();
    final cycles =
        _cycles(logs.where((l) => _matchesCar(l, carIdentifier)).toList())
            .toList();
    return List.generate(6, (i) {
      final month = DateTime(today.year, today.month - 5 + i);
      double distance = 0, liters = 0;
      bool estimated = false;
      for (final cycle in cycles) {
        final date = DateTime.tryParse('${cycle.end['date']}')?.toLocal();
        if (date?.year != month.year || date?.month != month.month) continue;
        distance += cycle.distance;
        liters += cycle.liters;
        estimated |= cycle.estimated;
      }
      return (
        month: month,
        kmPerLiter: liters > 0 ? distance / liters : null,
        estimated: estimated
      );
    });
  }

  static FuelConsumptionSummary summarize(
    List<Map<String, dynamic>> fuelLogs, {
    String? carIdentifier,
  }) {
    final filtered =
        fuelLogs.where((l) => _matchesCar(l, carIdentifier)).toList();
    double allLoggedLiters = 0;
    int measuredLogsCount = 0;
    for (final log in filtered) {
      final liters = _toDouble(log['liters']);
      if (liters <= 0 || !liters.isFinite) continue;
      allLoggedLiters += liters;
      if (_toDouble(log['mileage']) > 0) measuredLogsCount++;
    }
    double totalDistanceKm = 0, totalLitersUsed = 0, totalCostUsed = 0;
    bool estimated = false;
    for (final cycle in _cycles(filtered)) {
      totalDistanceKm += cycle.distance;
      totalLitersUsed += cycle.liters;
      totalCostUsed += cycle.cost;
      estimated |= cycle.estimated;
    }

    if (totalDistanceKm <= 0 || totalLitersUsed <= 0) {
      return FuelConsumptionSummary.unmeasured(
        allLoggedLiters: allLoggedLiters,
        measuredLogsCount: measuredLogsCount,
      );
    }

    final litersPerKm = totalLitersUsed / totalDistanceKm;
    return FuelConsumptionSummary(
      hasMeasuredData: true,
      estimated: estimated,
      litersPerKm: litersPerKm,
      litersPer100Km: litersPerKm * 100.0,
      kmPerLiter: totalDistanceKm / totalLitersUsed,
      costPerKm: totalCostUsed / totalDistanceKm,
      totalDistanceKm: totalDistanceKm,
      totalLitersUsed: totalLitersUsed,
      allLoggedLiters: allLoggedLiters,
      measuredLogsCount: measuredLogsCount,
    );
  }

  static int? latestFuelMileage(
    List<Map<String, dynamic>> fuelLogs,
    String? carIdentifier,
  ) {
    double maxMileage = 0.0;
    for (final log in fuelLogs) {
      if (!_matchesTargetBucket(log, carIdentifier)) continue;
      final m = _toDouble(log['mileage']);
      if (m > maxMileage) maxMileage = m;
    }
    return maxMileage > 0 ? maxMileage.round() : null;
  }

  static int? latestKnownMileage({
    required List<Map<String, dynamic>> fuelLogs,
    required List<Map<String, dynamic>> services,
    String? carIdentifier,
  }) {
    double maxMileage = 0.0;
    for (final log in fuelLogs) {
      if (!_matchesTargetBucket(log, carIdentifier)) continue;
      final m = _toDouble(log['mileage']);
      if (m > maxMileage) maxMileage = m;
    }
    for (final service in services) {
      if (!_matchesTargetBucket(service, carIdentifier)) continue;
      final m = _toDouble(service['mileage']);
      if (m > maxMileage) maxMileage = m;
    }
    return maxMileage > 0 ? maxMileage.round() : null;
  }
}

typedef _Cycle = ({
  Map<String, dynamic> end,
  double distance,
  double liters,
  double cost,
  bool estimated
});
