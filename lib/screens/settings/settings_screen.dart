import '../../core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';

import '../../services/csv_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showExportCsvDialog(BuildContext context, AppState appState) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.table_chart),
        title: const Text('ส่งออก CSV (Excel)'),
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
                  const SnackBar(
                      content: Text(
                          'คัดลอก CSV ประวัติการซ่อมบำรุงลงคลีปบอร์ดเรียบร้อยแล้ว')),
                );
              }
            },
            child: const Text('ประวัติการซ่อม (CSV)'),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.copy, size: 18),
            label: const Text('ประวัติน้ำมัน (CSV)'),
            onPressed: () async {
              final csv = CsvService.generateFuelLogsCsv(appState.fuelLogs);
              await CsvService.copyCsvToClipboard(csv);
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text(
                          'คัดลอก CSV ประวัติเติมน้ำมันลงคลีปบอร์ดเรียบร้อยแล้ว')),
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
        icon: const Icon(Icons.cloud_upload_outlined),
        title: const Text('สำรองข้อมูล (Backup)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ข้อมูลสำรอง JSON ไม่รวมไฟล์รูปภาพ โปรดเก็บรูปต้นฉบับไว้ด้วย โดยเฉพาะเมื่อย้ายเครื่อง',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            Container(
              height: 150,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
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
                const SnackBar(
                    content: Text('คัดลอกข้อมูลสำรองลงคลีปบอร์ดเรียบร้อยแล้ว')),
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
        icon: const Icon(Icons.cloud_download_outlined),
        title: const Text('นำเข้าข้อมูล (Restore)'),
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
        flexibleSpace: AppTheme.header,
        title: const Text('ตั้งค่าและสำรองข้อมูล'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
              child: SwitchListTile(
            secondary: Icon(appState.isDarkMode
                ? Icons.dark_mode_rounded
                : Icons.light_mode_rounded),
            title: const Text('โหมดมืด'),
            value: appState.isDarkMode,
            onChanged: (_) => appState.toggleDarkMode(),
          )),
          const SizedBox(height: 20),
          const Text('สำรองและส่งออกข้อมูล',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: Icon(Icons.cloud_upload,
                  color: Theme.of(context).colorScheme.secondary),
              title: const Text('สำรองข้อมูล'),
              subtitle: const Text('คัดลอกข้อมูลรถและประวัติทั้งหมดเป็น JSON'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showBackupDialog(context, appState),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Icon(Icons.cloud_download,
                  color: Theme.of(context).colorScheme.secondary),
              title: const Text('กู้คืนข้อมูล'),
              subtitle: const Text('วางข้อมูล JSON ที่สำรองไว้'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showRestoreDialog(context, appState),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Icon(Icons.table_chart,
                  color: Theme.of(context).colorScheme.secondary),
              title: const Text('ส่งออก CSV'),
              subtitle:
                  const Text('คัดลอกประวัติซ่อมและเติมน้ำมันไปใช้ใน Excel'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showExportCsvDialog(context, appState),
            ),
          ),
          const SizedBox(height: 24),
          const Text('เกี่ยวกับแอปพลิเคชัน',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.directions_car),
                  title: Text('Rakrot (รักรถ)'),
                  subtitle: Text('เวอร์ชัน 1.7.0'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('แอปบันทึกการซ่อมบำรุงและดูแลรถยนต์'),
                  subtitle:
                      Text('ข้อมูลในระบบทั้งหมด: ${appState.cars.length} คัน • '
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
