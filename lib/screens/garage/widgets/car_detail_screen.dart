import '../../../core/theme/app_theme.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../reminders/documents_screen.dart';
import '../../../../providers/app_state.dart';
import '../../../../services/pdf_service.dart';
import '../../../../widgets/shared/confirm_delete_dialog.dart';
import '../../../../widgets/shared/speedometer_gauge_widget.dart';

class CarDetailScreen extends StatelessWidget {
  final Map<String, dynamic> car;
  final int carIndex;

  const CarDetailScreen({
    super.key,
    required this.car,
    required this.carIndex,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appState = context.watch<AppState>();

    final carPlate = car['plate'] ?? '';
    final carServices = appState.getFilteredServices(carIdentifier: carPlate);
    final carFuelLogs = appState.getFilteredFuelLogs(carIdentifier: carPlate);

    String? imagePath = car['imagePath'];
    bool hasImage = false;
    if (imagePath != null && imagePath.isNotEmpty) {
      if (File(imagePath).existsSync()) {
        hasImage = true;
      }
    }

    final currencyFormat = NumberFormat('#,##0.00', 'th');
    final dateFormat = DateFormat('d MMM yyyy', 'th');

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: AppTheme.header,
        title: Text(
          car['name'] ?? 'รายละเอียดรถ',
          style:
              const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
            tooltip: 'ออกรายงาน PDF',
            onPressed: () {
              PdfService.generateAndPreviewServiceReport(
                car: car,
                services: carServices,
                fuelLogs: carFuelLogs,
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.white),
            tooltip: 'ลบรถคันนี้',
            onPressed: () async {
              final confirm = await ConfirmDeleteDialog.show(
                context,
                content:
                    'คุณต้องการลบรถคันนี้และข้อมูลที่เกี่ยวข้องทั้งหมดใช่หรือไม่?',
              );
              if (confirm == true) {
                await appState.deleteCar(carIndex, plate: car['plate']);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('ลบรถเรียบร้อยแล้ว')),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // รูปรถ
            Hero(
              tag: 'car_image_$carIndex',
              child: Container(
                width: double.infinity,
                height: hasImage ? 220 : 120,
                decoration: BoxDecoration(
                  gradient: AppTheme.gradient,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      spreadRadius: 2,
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: hasImage
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.file(
                          File(imagePath!),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Icon(Icons.broken_image,
                                size: 60, color: Colors.grey),
                          ),
                        ),
                      )
                    : Center(
                        child: Icon(
                          Icons.directions_car_filled,
                          size: 70,
                          color: Colors.white70,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 20),

            // 🏎️ Custom Speedometer Gauge Widget (คำนวณจากเลขไมล์จริง)
            Builder(builder: (context) {
              final progress = appState.getServiceIntervalProgress(carPlate);
              return SpeedometerGaugeWidget(
                currentVal: progress['currentKm'] ?? 0.0,
                maxVal: progress['targetKm'] ?? 10000.0,
                title: 'สถานะเช็คระยะรอบถัดไป',
                unit: 'กิโลเมตรสะสม',
              );
            }),
            const SizedBox(height: 20),

            // รายละเอียดรถ Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildDetailRow(context,
                        icon: Icons.label_outline,
                        label: 'ชื่อรถ',
                        value: car['name'] ?? '-',
                        isTitle: true),
                    const Divider(height: 20),
                    _buildDetailRow(context,
                        icon: Icons.credit_card,
                        label: 'เลขทะเบียน',
                        value: car['plate'] ?? '-'),
                    const Divider(height: 20),
                    _buildDetailRow(context,
                        icon: Icons.calendar_today,
                        label: 'ปีรถ',
                        value: car['year'] ?? '-'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            Card(
                child: ListTile(
              leading: const Icon(Icons.folder_copy_outlined),
              title: const Text('เอกสารรถ'),
              subtitle: const Text('ภาษีรถ • พ.ร.บ. • ประกันรถยนต์'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          DocumentsScreen(initialCarPlate: carPlate))),
            )),
            const SizedBox(height: 16),
            // ปุ่ม PDF Button
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('ส่งออกรายงาน PDF',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                onPressed: () {
                  PdfService.generateAndPreviewServiceReport(
                    car: car,
                    services: carServices,
                    fuelLogs: carFuelLogs,
                  );
                },
              ),
            ),
            const SizedBox(height: 24),

            // ประวัติการซ่อมบำรุงของรถคันนี้
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                    child: Text('ประวัติการซ่อมบำรุง',
                        style: theme.textTheme.titleMedium)),
                Text('${carServices.length} รายการ',
                    style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 8),

            if (carServices.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                    child: Text('ไม่มีประวัติการซ่อมบำรุงสำหรับรถคันนี้',
                        style: TextStyle(color: Colors.grey))),
              )
            else
              ...carServices.map((s) {
                DateTime? dateObj;
                try {
                  dateObj = DateTime.parse(s['date']);
                } catch (_) {}
                final cost =
                    double.tryParse(s['cost']?.toString() ?? '0') ?? 0.0;

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(Icons.build),
                    title: Text(s['serviceType'] ?? 'ซ่อมบำรุง',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                        '${dateObj != null ? dateFormat.format(dateObj) : s['date']} • ${s['mileage']} กม.'),
                    trailing: Text('฿${currencyFormat.format(cost)}',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.secondary)),
                  ),
                );
              }),

            const SizedBox(height: 20),

            // ประวัติการเติมน้ำมันของรถคันนี้
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                    child: Text('ประวัติการเติมน้ำมัน',
                        style: theme.textTheme.titleMedium)),
                Text('${carFuelLogs.length} รายการ',
                    style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 8),

            if (carFuelLogs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                    child: Text('ไม่มีประวัติการเติมน้ำมันสำหรับรถคันนี้',
                        style: TextStyle(color: Colors.grey))),
              )
            else
              ...carFuelLogs.map((f) {
                DateTime? dateObj;
                try {
                  dateObj = DateTime.parse(f['date']);
                } catch (_) {}
                final total =
                    double.tryParse(f['totalAmount']?.toString() ?? '0') ?? 0.0;
                final liters =
                    double.tryParse(f['liters']?.toString() ?? '0') ?? 0.0;

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(Icons.local_gas_station),
                    title: Text(f['fuelType'] ?? 'น้ำมัน',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                        '${dateObj != null ? dateFormat.format(dateObj) : f['date']} • ${liters.toStringAsFixed(2)} ลิตร'),
                    trailing: Text('฿${currencyFormat.format(total)}',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.secondary)),
                  ),
                );
              }),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context,
      {required IconData icon,
      required String label,
      required String value,
      bool isTitle = false}) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: theme.colorScheme.primary, size: 22),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(
                value,
                style: isTitle
                    ? TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).textTheme.titleMedium?.color)
                    : TextStyle(
                        fontSize: 15,
                        color: Theme.of(context).textTheme.titleMedium?.color),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
