enum VehicleDocument {
  tax('ภาษีรถประจำปี'),
  compulsory('พ.ร.บ.'),
  insurance('ประกันรถยนต์');

  const VehicleDocument(this.label);
  final String label;
}

typedef DocumentAlert = ({
  int id,
  int days,
  DateTime when,
  String title,
  String body
});

class DocumentPlan {
  static const offsets = [30, 15, 7, 1];

  static int daysLeft(DateTime expiry, DateTime now) =>
      DateTime.utc(expiry.year, expiry.month, expiry.day)
          .difference(DateTime.utc(now.year, now.month, now.day))
          .inDays;

  static Map<String, dynamic> entry(List<Map<String, dynamic>> reminders,
      String plate, VehicleDocument type, DateTime? expiry) {
    // Ordinary reminders use positive IDs. Reserve four negative IDs per document.
    int id = -1;
    String? photo;
    for (final row in reminders) {
      if (row['document'] == null) continue;
      if (row['carPlate'] == plate && row['document'] == type.name) {
        id = row['id'];
        photo = row['receiptPath'];
        break;
      }
      if (row['id'] <= id) id = (row['id'] as int) - offsets.length;
    }
    return {
      'id': id,
      'type': 'date',
      'document': type.name,
      'carPlate': plate,
      'carIdentifier': plate,
      'title': type.label,
      'isCompleted': false,
      if (photo != null) 'receiptPath': photo,
      if (expiry != null)
        'dueDate': DateTime(expiry.year, expiry.month, expiry.day)
            .toIso8601String()
            .split('T')
            .first
    };
  }

  static Iterable<DocumentAlert> alerts(
      Map<String, dynamic> row, DateTime now) sync* {
    final expiry = DateTime.tryParse(row['dueDate'] ?? '');
    if (expiry == null) return;
    for (final (index, days) in offsets.indexed) {
      final when = DateTime(expiry.year, expiry.month, expiry.day - days, 9);
      if (!when.isAfter(now)) continue;
      yield (
        id: (row['id'] as int) - index,
        days: days,
        when: when,
        title: "${row['title']} • ${row['carPlate']}",
        body:
            "หมดอายุใน $days วัน (${expiry.day}/${expiry.month}/${expiry.year})"
      );
    }
  }
}
