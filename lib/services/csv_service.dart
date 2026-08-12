import 'package:flutter/services.dart';

class CsvService {
  CsvService._();

  /// สร้างและส่งออกข้อมูลประวัติซ่อมบำรุงในรูปแบบ CSV (UTF-8 BOM สำหรับ Excel)
  static String generateServicesCsv(List<Map<String, dynamic>> services) {
    final buffer = StringBuffer();
    // UTF-8 BOM เพื่อให้ Excel เปิดภาษาไทยได้ถูกต้อง
    buffer.write('\uFEFF');
    buffer.writeln('ลำดับ,วันที่,ทะเบียนรถ,หัวข้อการซ่อม,ค่าใช้จ่าย (บาท),เลขไมล์ (กม.),หมายเหตุ');

    for (int i = 0; i < services.length; i++) {
      final s = services[i];
      final date = _escapeCsv(s['date']?.toString() ?? '');
      final plate = _escapeCsv(s['carPlate']?.toString() ?? '');
      final type = _escapeCsv(s['serviceType']?.toString() ?? '');
      final cost = s['cost']?.toString() ?? '0';
      final mileage = s['mileage']?.toString() ?? '0';
      final note = _escapeCsv(s['note']?.toString() ?? '');

      buffer.writeln('${i + 1},$date,$plate,$type,$cost,$mileage,$note');
    }

    return buffer.toString();
  }

  /// สร้างและส่งออกข้อมูลประวัติน้ำมันในรูปแบบ CSV
  static String generateFuelLogsCsv(List<Map<String, dynamic>> fuelLogs) {
    final buffer = StringBuffer();
    buffer.write('\uFEFF');
    buffer.writeln('ลำดับ,วันที่,ทะเบียนรถ,ประเภทน้ำมัน,จำนวนเงิน (บาท),ปริมาณ (ลิตร),ราคาต่อลิตร (บาท),เลขไมล์ (กม.)');

    for (int i = 0; i < fuelLogs.length; i++) {
      final f = fuelLogs[i];
      final date = _escapeCsv(f['date']?.toString() ?? '');
      final plate = _escapeCsv(f['carPlate']?.toString() ?? '');
      final type = _escapeCsv(f['fuelType']?.toString() ?? '');
      final amount = f['totalAmount']?.toString() ?? '0';
      final liters = f['liters']?.toString() ?? '0';
      final pricePerLiter = f['pricePerLiter']?.toString() ?? '0';
      final mileage = f['mileage']?.toString() ?? '0';

      buffer.writeln('${i + 1},$date,$plate,$type,$amount,$liters,$pricePerLiter,$mileage');
    }

    return buffer.toString();
  }

  /// คัดลอกข้อมูล CSV ลง Clipboard เพื่อนำไป Paste ลง Excel
  static Future<void> copyCsvToClipboard(String csvData) async {
    await Clipboard.setData(ClipboardData(text: csvData));
  }

  static String _escapeCsv(String input) {
    if (input.contains(',') || input.contains('"') || input.contains('\n')) {
      final escaped = input.replaceAll('"', '""');
      return '"$escaped"';
    }
    return input;
  }
}
