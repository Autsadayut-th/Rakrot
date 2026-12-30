import 'package:rakrot/widgets/shared/receipt_viewer_dialog.dart';
import '../../core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../services/notification_service.dart';
import '../../services/vehicle_documents.dart';
import '../../widgets/shared/confirm_delete_dialog.dart';

class DocumentsScreen extends StatefulWidget {
  final String? initialCarPlate;
  const DocumentsScreen({super.key, this.initialCarPlate});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  bool _busy = false;

  Color get _accent => Theme.of(context).brightness == Brightness.dark
      ? Colors.lightBlue.shade200
      : Theme.of(context).colorScheme.primary;
  final _date = DateFormat('d MMM yyyy', 'th');

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _change(String plate, VehicleDocument type, DateTime? previous,
      {bool remove = false}) async {
    final state = context.read<AppState>();
    DateTime? expiry;
    final now = DateTime.now();
    if (remove) {
      if (await ConfirmDeleteDialog.show(context,
              content:
                  'ลบวันหมดอายุ${type.label} ของรถ $plate พร้อมรูปแนบและยกเลิกการเตือนทั้งหมดของเอกสารนี้?') !=
          true) {
        return;
      }
    } else {
      expiry = await showDatePicker(
          context: context,
          builder: (context, child) {
            final theme = Theme.of(context);
            return Theme(
              data: theme.copyWith(
                  colorScheme: theme.colorScheme.copyWith(primary: _accent)),
              child: child!,
            );
          },
          helpText: 'วันหมดอายุ${type.label} • $plate',
          confirmText: 'บันทึก',
          cancelText: 'ยกเลิก',
          initialDate: previous ?? now,
          firstDate: DateTime(1900),
          lastDate: DateTime(2200, 12, 31));
      if (expiry == null) return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      final synced = await state.setDocument(plate, type, expiry);
      if (!synced) {
        _message('บันทึกข้อมูลแล้ว แต่ปรับการเตือนไม่สำเร็จ กรุณาลองอีกครั้ง');
      } else if (expiry == null) {
        _message('ลบเอกสารและยกเลิกการเตือนแล้ว');
      } else {
        final row = state.documents.singleWhere(
            (r) => r['carPlate'] == plate && r['document'] == type.name);
        final count = DocumentPlan.alerts(row, DateTime.now()).length;
        if (count == 0) {
          _message('บันทึกแล้ว ไม่มีรอบแจ้งเตือนที่เหลือก่อนหมดอายุ');
        } else {
          await _enable(count);
        }
      }
    } catch (_) {
      _message('บันทึกไม่สำเร็จ กรุณาลองอีกครั้ง');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _enable([int? count]) async {
    final state = context.read<AppState>();
    try {
      final allowed = await NotificationService().requestDocumentPermission();
      if (!allowed) {
        _message(
            'ปิดการแจ้งเตือนอยู่ เปิดสิทธิ์แจ้งเตือน Rakrot ในการตั้งค่าเครื่อง');
      } else if (count != null) {
        _message('บันทึกแล้ว ตั้งเตือน $count ครั้ง');
      } else {
        final ok = await state.syncDocuments();
        _message(ok
            ? 'เปิดการแจ้งเตือนแล้ว'
            : 'ตั้งเตือนไม่สำเร็จ กรุณาลองอีกครั้ง');
      }
    } catch (_) {
      _message('ตรวจสอบสิทธิ์แจ้งเตือนในการตั้งค่าเครื่อง');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final plate = widget.initialCarPlate ?? state.selectedCarFilter;
    final cars = state.cars.where((c) => plate == null || plate == c['plate']);
    final docs = state.documents;
    return Scaffold(
      appBar:
          AppBar(flexibleSpace: AppTheme.header, title: const Text('เอกสารรถ')),
      body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('วันหมดอายุเอกสาร',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text(
            'เตือนล่วงหน้า 30, 15, 7 และ 1 วัน เวลาประมาณ 09:00 น. เฉพาะรอบที่ยังไม่ผ่าน'),
        Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: _accent),
                onPressed: _busy ? null : () => _enable(),
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text('เปิดการแจ้งเตือน'))),
        if (_busy) const LinearProgressIndicator(),
        if (cars.isEmpty) const Text('เพิ่มรถที่หน้าโรงรถก่อนบันทึกเอกสาร'),
        for (final car in cars) ...[
          const SizedBox(height: 12),
          Text("${car['name']} • ${car['plate']}",
              style: Theme.of(context).textTheme.titleMedium),
          Card(
              child: Column(children: [
            for (final type in VehicleDocument.values) ...[
              if (type.index != 0) const Divider(height: 1),
              _tile(
                  car['plate'],
                  type,
                  docs
                      .where((r) =>
                          r['carPlate'] == car['plate'] &&
                          r['document'] == type.name)
                      .firstOrNull),
            ],
          ])),
        ],
      ])),
    );
  }

  Widget _tile(String plate, VehicleDocument type, Map<String, dynamic>? doc) {
    final expiry = DateTime.tryParse(doc?['dueDate'] ?? '');
    final now = DateTime.now();
    final days = expiry == null ? null : DocumentPlan.daysLeft(expiry, now);
    final next = doc == null ? null : DocumentPlan.alerts(doc, now).firstOrNull;
    final scheme = Theme.of(context).colorScheme;
    final color = days == null
        ? scheme.onSurfaceVariant
        : days <= 0
            ? scheme.error
            : days <= 30
                ? (Theme.of(context).brightness == Brightness.dark
                    ? Colors.orangeAccent
                    : Colors.orange.shade900)
                : _accent;
    final status = days == null
        ? 'แตะเพื่อกำหนดวันหมดอายุ'
        : days < 0
            ? 'หมดอายุแล้ว ${-days} วัน'
            : days == 0
                ? 'หมดอายุวันนี้'
                : 'เหลือ $days วัน';
    return Column(children: [
      ListTile(
        leading: Icon(
            switch (type) {
              VehicleDocument.tax => Icons.receipt_long_outlined,
              VehicleDocument.compulsory => Icons.health_and_safety_outlined,
              VehicleDocument.insurance => Icons.shield_outlined,
            },
            color: color),
        key: ValueKey('$plate-${type.name}'),
        onTap: _busy ? null : () => _change(plate, type, expiry),
        title: Text(type.label,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (expiry != null) Text(_date.format(expiry)),
          Text(status, style: TextStyle(color: color)),
          if (next != null)
            Text('รอบถัดไป ${_date.format(next.when)}',
                style: Theme.of(context).textTheme.bodySmall),
        ]),
        trailing: expiry == null
            ? const Icon(Icons.add_circle_outline)
            : Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                    tooltip: 'แก้ไขวันหมดอายุ',
                    onPressed:
                        _busy ? null : () => _change(plate, type, expiry),
                    icon: const Icon(Icons.edit_outlined)),
                IconButton(
                    tooltip: 'ลบเอกสาร',
                    onPressed: _busy
                        ? null
                        : () => _change(plate, type, expiry, remove: true),
                    icon: const Icon(Icons.delete_outline)),
              ]),
      ),
      Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: PhotoAttachment(
              key: ValueKey('photo-$plate-${type.name}'),
              label: 'เอกสาร',
              value: doc?['receiptPath'],
              enabled: !_busy,
              onChanged: (bytes) async {
                setState(() => _busy = true);
                try {
                  await context
                      .read<AppState>()
                      .setDocumentPhoto(plate, type, bytes);
                  _message(
                      bytes == null ? 'นำรูปออกแล้ว' : 'บันทึกรูปเอกสารแล้ว');
                } finally {
                  if (mounted) setState(() => _busy = false);
                }
              })),
    ]);
  }
}
