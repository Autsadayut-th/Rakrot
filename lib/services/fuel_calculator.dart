class FuelConsumptionSummary {
  final bool hasMeasuredData;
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

  static bool _matchesTargetBucket(Map<String, dynamic> item, String? carIdentifier) {
    final target = carIdentifier?.trim() ?? '';
    if (target.isEmpty) {
      return _carKey(item).isEmpty;
    }
    return _matchesCar(item, target);
  }

  /// คำนวณอัตราการใช้น้ำมันของบิลปัจจุบันเทียบกับบิลก่อนหน้าของรถคันเดียวกันที่มีเลขไมล์
  static Map<String, double>? forLog(
    Map<String, dynamic> currentLog,
    List<Map<String, dynamic>> allFuelLogs,
  ) {
    final currentMileage = _toDouble(currentLog['mileage']);
    final liters = _toDouble(currentLog['liters']);
    final totalAmount = _toDouble(currentLog['totalAmount']);

    if (currentMileage <= 0 || liters <= 0) return null;

    final targetKey = _carKey(currentLog);
    final carLogs = allFuelLogs
        .where((l) => _carKey(l) == targetKey && _toDouble(l['mileage']) > 0)
        .toList();

    carLogs.sort((a, b) {
      final mCompare = _toDouble(b['mileage']).compareTo(_toDouble(a['mileage']));
      if (mCompare != 0) return mCompare;
      return (b['date']?.toString() ?? '').compareTo(a['date']?.toString() ?? '');
    });

    final currentId = currentLog['id'];
    final currentIndex = carLogs.indexWhere(
      (l) => currentId != null ? l['id'] == currentId : identical(l, currentLog),
    );
    if (currentIndex == -1 || currentIndex >= carLogs.length - 1) return null;

    final prevLog = carLogs[currentIndex + 1];
    final prevMileage = _toDouble(prevLog['mileage']);
    final distance = currentMileage - prevMileage;
    if (distance <= 0) return null;

    final litersPerKm = liters / distance;
    return {
      'distanceKm': distance,
      'litersPerKm': litersPerKm,
      'litersPer100Km': litersPerKm * 100.0,
      'kmPerLiter': distance / liters,
      'costPerKm': totalAmount / distance,
    };
  }

  /// สรุปอัตราการใช้น้ำมันสะสม (แยกคำนวณตามคันรถก่อนรวม เพื่อไม่ให้เลขไมล์ข้ามคันปนกัน)
  static FuelConsumptionSummary summarize(
    List<Map<String, dynamic>> fuelLogs, {
    String? carIdentifier,
  }) {
    final filtered = fuelLogs.where((l) => _matchesCar(l, carIdentifier)).toList();

    double allLoggedLiters = 0.0;
    final buckets = <String, List<Map<String, dynamic>>>{};
    int measuredLogsCount = 0;

    for (final log in filtered) {
      final liters = _toDouble(log['liters']);
      if (liters > 0) {
        allLoggedLiters += liters;
      }
      final mileage = _toDouble(log['mileage']);
      if (mileage > 0 && liters > 0) {
        measuredLogsCount++;
        final key = _carKey(log);
        buckets.putIfAbsent(key, () => []).add(log);
      }
    }

    double totalDistanceKm = 0.0;
    double totalLitersUsed = 0.0;
    double totalCostUsed = 0.0;

    for (final logs in buckets.values) {
      if (logs.length < 2) continue;

      logs.sort((a, b) {
        final mCompare = _toDouble(a['mileage']).compareTo(_toDouble(b['mileage']));
        if (mCompare != 0) return mCompare;
        return (a['date']?.toString() ?? '').compareTo(b['date']?.toString() ?? '');
      });

      final firstMileage = _toDouble(logs.first['mileage']);
      final lastMileage = _toDouble(logs.last['mileage']);
      final carDistance = lastMileage - firstMileage;
      if (carDistance <= 0) continue;

      double carLiters = 0.0;
      double carCost = 0.0;
      for (int i = 1; i < logs.length; i++) {
        carLiters += _toDouble(logs[i]['liters']);
        carCost += _toDouble(logs[i]['totalAmount']);
      }

      if (carLiters > 0) {
        totalDistanceKm += carDistance;
        totalLitersUsed += carLiters;
        totalCostUsed += carCost;
      }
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
