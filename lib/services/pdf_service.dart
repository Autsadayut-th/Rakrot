import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

class PdfService {
  /// สร้างและแสดงตัวอย่าง PDF รายงานประวัติการซ่อมบำรุง
  static Future<void> generateAndPreviewServiceReport({
    required Map<String, dynamic> car,
    required List<Map<String, dynamic>> services,
    required List<Map<String, dynamic>> fuelLogs,
  }) async {
    final pdf = pw.Document();

    final font = await PdfGoogleFonts.sarabunRegular();
    final fontBold = await PdfGoogleFonts.sarabunBold();

    final dateFormat = DateFormat('d MMM yyyy', 'th');
    final currencyFormat = NumberFormat('#,##0.00', 'th');

    final String carName = car['name'] ?? 'ไม่ระบุชื่อรถ';
    final String carPlate = car['plate'] ?? '-';
    final String carYear = car['year']?.toString() ?? '-';

    // คำนวณยอดรวม
    double totalServiceCost = services.fold(0.0, (sum, item) {
      return sum + (double.tryParse(item['cost']?.toString() ?? '0') ?? 0.0);
    });

    double totalFuelCost = fuelLogs.fold(0.0, (sum, item) {
      return sum + (double.tryParse(item['totalAmount']?.toString() ?? '0') ?? 0.0);
    });

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Header
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'รายงานประวัติการซ่อมบำรุงรถยนต์',
                      style: pw.TextStyle(font: fontBold, fontSize: 20, color: PdfColors.indigo900),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'แอปพลิเคชัน Rakrot (รักรถ)',
                      style: pw.TextStyle(font: font, fontSize: 12, color: PdfColors.grey700),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'วันที่ออกรายงาน: ${dateFormat.format(DateTime.now())}',
                      style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey600),
                    ),
                  ],
                ),
              ],
            ),
            pw.Divider(thickness: 1, color: PdfColors.indigo300),
            pw.SizedBox(height: 16),

            // Car Info Card
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.indigo50,
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: PdfColors.indigo200),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('ชื่อรถ: $carName', style: pw.TextStyle(font: fontBold, fontSize: 14)),
                      pw.SizedBox(height: 4),
                      pw.Text('เลขทะเบียน: $carPlate', style: pw.TextStyle(font: font, fontSize: 12)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('ปีรถ: $carYear', style: pw.TextStyle(font: font, fontSize: 12)),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'ค่าใช้จ่ายรวมทั้งสิ้น: ฿${currencyFormat.format(totalServiceCost + totalFuelCost)}',
                        style: pw.TextStyle(font: fontBold, fontSize: 12, color: PdfColors.indigo900),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Section: Service History Table
            pw.Text(
              '🛠️ ประวัติการซ่อมบำรุง (${services.length} รายการ - รวม ฿${currencyFormat.format(totalServiceCost)})',
              style: pw.TextStyle(font: fontBold, fontSize: 14, color: PdfColors.indigo900),
            ),
            pw.SizedBox(height: 8),

            if (services.isEmpty)
              pw.Text('ไม่มีประวัติการซ่อมบำรุง', style: pw.TextStyle(font: font, fontSize: 11, color: PdfColors.grey600))
            else
              pw.TableHelper.fromTextArray(
                headers: ['วันที่', 'รายการซ่อม / อะไหล่', 'เลขไมล์ (กม.)', 'หมายเหตุ', 'ค่าใช้จ่าย (บาท)'],
                headerStyle: pw.TextStyle(font: fontBold, fontSize: 10, color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo800),
                cellStyle: pw.TextStyle(font: font, fontSize: 9),
                cellAlignment: pw.Alignment.centerLeft,
                data: services.map((s) {
                  DateTime? d;
                  try {
                    d = DateTime.parse(s['date']);
                  } catch (_) {}
                  return [
                    d != null ? dateFormat.format(d) : s['date'] ?? '-',
                    s['serviceType'] ?? '-',
                    s['mileage']?.toString() ?? '-',
                    s['note'] ?? '-',
                    '฿${currencyFormat.format(double.tryParse(s['cost']?.toString() ?? '0') ?? 0)}',
                  ];
                }).toList(),
              ),

            pw.SizedBox(height: 20),

            // Section: Fuel History Summary
            pw.Text(
              '⛽ ประวัติการเติมน้ำมัน (${fuelLogs.length} รายการ - รวม ฿${currencyFormat.format(totalFuelCost)})',
              style: pw.TextStyle(font: fontBold, fontSize: 14, color: PdfColors.indigo900),
            ),
            pw.SizedBox(height: 8),

            if (fuelLogs.isEmpty)
              pw.Text('ไม่มีประวัติการเติมน้ำมัน', style: pw.TextStyle(font: font, fontSize: 11, color: PdfColors.grey600))
            else
              pw.TableHelper.fromTextArray(
                headers: ['วันที่', 'ชนิดน้ำมัน', 'ปริมาณ (ลิตร)', 'จำนวนเงิน (บาท)'],
                headerStyle: pw.TextStyle(font: fontBold, fontSize: 10, color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.teal800),
                cellStyle: pw.TextStyle(font: font, fontSize: 9),
                cellAlignment: pw.Alignment.centerLeft,
                data: fuelLogs.map((f) {
                  DateTime? d;
                  try {
                    d = DateTime.parse(f['date']);
                  } catch (_) {}
                  final liters = double.tryParse(f['liters']?.toString() ?? '0') ?? 0;
                  final total = double.tryParse(f['totalAmount']?.toString() ?? '0') ?? 0;
                  return [
                    d != null ? dateFormat.format(d) : f['date'] ?? '-',
                    f['fuelType'] ?? '-',
                    '${liters.toStringAsFixed(2)} ลิตร',
                    '฿${currencyFormat.format(total)}',
                  ];
                }).toList(),
              ),

            // Footer
            pw.Spacer(),
            pw.Divider(thickness: 0.5, color: PdfColors.grey400),
            pw.Center(
              child: pw.Text(
                'เอกสารนี้สร้างโดยแอปพลิเคชัน Rakrot • บันทึกและดูแลรักษารถยนต์อย่างมืออาชีพ',
                style: pw.TextStyle(font: font, fontSize: 9, color: PdfColors.grey600),
              ),
            ),
          ];
        },
      ),
    );

    // เปิดหน้า Preview และพิมพ์/แชร์ PDF
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Rakrot_Report_${carPlate.replaceAll(' ', '_')}.pdf',
    );
  }
}
