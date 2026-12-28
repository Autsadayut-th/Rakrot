import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/app_state.dart';

import '../../services/csv_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showExportCsvDialog(BuildContext context, AppState appState) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.table_chart, color: Colors.orange),
            SizedBox(width: 8),
            Text('ส่งออก CSV (Excel)'),
          ],
        ),
        content: const Text(
          'เลือกประเภทข้อมูลที่ต้องการคัดลอกในรูปแบบ CSV เพื่อนำไปเปิดทำบัญชีต่อใน Excel หรือ Google Sheets:',
          style: TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final csv = CsvService.generateServicesCsv(appState.services);
              await CsvService.copyCsvToClipboard(csv);
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('คัดลอก CSV ประวัติการซ่อมบำรุงลงคลีปบอร์ดเรียบร้อยแล้ว')),
                );
              }
            },
            child: const Text('ประวัติการซ่อม (CSV)'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            icon: const Icon(Icons.copy, size: 18),
            label: const Text('ประวัติน้ำมัน (CSV)'),
            onPressed: () async {
              final csv = CsvService.generateFuelLogsCsv(appState.fuelLogs);
              await CsvService.copyCsvToClipboard(csv);
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('คัดลอก CSV ประวัติเติมน้ำมันลงคลีปบอร์ดเรียบร้อยแล้ว')),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  void _showBackupDialog(BuildContext context, AppState appState) {
    final jsonStr = appState.exportBackupJson();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.cloud_upload_outlined, color: AppColors.primary),
            SizedBox(width: 8),
            Text('สำรองข้อมูล (Backup)'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'คัดลอกข้อความ JSON ด้านล่างนี้ไปเก็บไว้ เพื่อนำกลับมาสำรองข้อมูลในภายหลังได้:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            Container(
              height: 150,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  jsonStr,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ปิด'),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.copy, size: 18),
            label: const Text('คัดลอกลง คลิปบอร์ด'),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: jsonStr));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('คัดลอกข้อมูลสำรองลงคลีปบอร์ดเรียบร้อยแล้ว')),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showRestoreDialog(BuildContext context, AppState appState) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.cloud_download_outlined, color: Colors.green),
            SizedBox(width: 8),
            Text('นำเข้าข้อมูล (Restore)'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'วางข้อความ JSON ข้อมูลสำรองที่คุณเคยคัดลอกไว้เพื่อเรียกคืนข้อมูล (ข้อมูลเดิมในแอปจะถูกแทนที่ด้วยข้อมูลสำรอง):',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 6,
              decoration: const InputDecoration(
                hintText: 'วางข้อความ JSON ที่นี่...',
                border: OutlineInputBorder(),
              ),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ยกเลิก'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.green),
            icon: const Icon(Icons.download, size: 18),
            label: const Text('นำเข้าข้อมูล'),
            onPressed: () async {
              final text = controller.text.trim();
              if (text.isEmpty) return;

              final success = await appState.importBackupJson(text);
              if (ctx.mounted) Navigator.pop(ctx);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success
                        ? 'นำเข้าข้อมูลสำรองเรียบร้อยแล้ว!'
                        : 'รูปแบบข้อมูลไม่ถูกต้อง กรุณาตรวจสอบอีกครั้ง'),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('ตั้งค่า & สำรองข้อมูล'),
        backgroundColor: AppColors.primary,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('การสำรองและคืนค่าข้อมูล',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary)),
          const SizedBox(height: 12),

          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE8EAF6),
                child: Icon(Icons.cloud_upload, color: AppColors.primary),
              ),
              title: const Text('สำรองข้อมูล (Backup Data)'),
              subtitle: const Text('ส่งออกข้อมูลรถและประวัติทั้งหมดเป็นไฟล์ JSON'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showBackupDialog(context, appState),
            ),
          ),
          const SizedBox(height: 8),

          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE8F5E9),
                child: Icon(Icons.cloud_download, color: Colors.green),
              ),
              title: const Text('นำเข้าข้อมูล (Restore Data)'),
              subtitle: const Text('เรียกคืนข้อมูลรถและประวัติจากไฟล์ JSON สำรอง'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showRestoreDialog(context, appState),
            ),
          ),
          const SizedBox(height: 8),

          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFFFF3E0),
                child: Icon(Icons.table_chart, color: Colors.orange),
              ),
              title: const Text('ส่งออกไฟล์ CSV (Excel / Sheet)'),
              subtitle: const Text('คัดลอกประวัติการซ่อมและน้ำมันในรูปแบบ CSV สำหรับเปิดใน Excel'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showExportCsvDialog(context, appState),
            ),
          ),

          const SizedBox(height: 24),
          const Text('เกี่ยวกับแอปพลิเคชัน',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary)),
          const SizedBox(height: 12),

          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.directions_car, color: AppColors.primary),
                  title: Text('Rakrot (รักรถ)'),
                  subtitle: Text('เวอร์ชัน 1.2.0'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline, color: Colors.grey),
                  title: const Text('แอปบันทึกการซ่อมบำรุงและดูแลรถยนต์'),
                  subtitle: Text('ข้อมูลในระบบทั้งหมด: ${appState.cars.length} คัน • '
                      '${appState.services.length} ซ่อม • '
                      '${appState.fuelLogs.length} เติมน้ำมัน'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
