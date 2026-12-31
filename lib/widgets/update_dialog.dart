import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../services/app_release.dart';

bool _checking = false;
DateTime? _lastCheck;

Future<void> checkUpdates(BuildContext context, {bool manual = false}) async {
  if (_checking) return;
  final now = DateTime.now();
  if (!manual &&
      _lastCheck != null &&
      now.difference(_lastCheck!) < const Duration(hours: 6)) {
    return;
  }
  _checking = true;
  void message(String text) {
    if (manual && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  try {
    message('กำลังตรวจสอบอัปเดต…');
    final installed = (await updates.invokeMethod<String>('version'))!;
    final release = await AppRelease.latest(installed);
    if (release == null) {
      _lastCheck = now;
      message('ใช้เวอร์ชันล่าสุดแล้ว (v$installed)');
      return;
    }
    if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return;
    final prefs = await SharedPreferences.getInstance();
    final key = 'updateLater_${release.version}';
    if (!manual && now.millisecondsSinceEpoch < (prefs.getInt(key) ?? 0)) {
      return;
    }
    if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return;
    _lastCheck = now;
    final later = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _UpdateDialog(release, installed),
    );
    if (later == true) {
      await prefs.setInt(
          key, now.add(const Duration(days: 1)).millisecondsSinceEpoch);
    }
  } catch (_) {
    message('ตรวจสอบอัปเดตไม่ได้ กรุณาลองอีกครั้งภายหลัง');
  } finally {
    _checking = false;
  }
}

class _UpdateDialog extends StatefulWidget {
  final AppRelease release;
  final String installed;
  const _UpdateDialog(this.release, this.installed);
  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  http.Client? client;
  double progress = 0;
  String? error;

  @override
  void dispose() {
    client?.close();
    super.dispose();
  }

  Future<void> download() async {
    final connection = http.Client();
    setState(() {
      client = connection;
      progress = 0;
      error = null;
    });
    try {
      await widget.release.install(connection, (value) {
        if (mounted && (value - progress >= .01 || value == 1)) {
          setState(() => progress = value);
        }
      });
      if (mounted) Navigator.pop(context, false);
    } catch (e) {
      if (mounted) {
        setState(() {
          client = null;
          error = e is PlatformException && e.code == 'invalid'
              ? 'ไฟล์ไม่ตรงกับรุ่นหรือลายเซ็นของแอปที่ติดตั้งอยู่'
              : 'อัปเดตไม่ได้ กรุณาตรวจสอบอินเทอร์เน็ต พื้นที่ว่าง และสิทธิ์ติดตั้งแอป';
        });
      }
    } finally {
      connection.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final release = widget.release;
    final busy = client != null;
    return AlertDialog(
      scrollable: true,
      icon: const Icon(Icons.system_update),
      title: Text('Rakrot v${release.version} มาแล้ว'),
      content: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('เวอร์ชันปัจจุบัน v${widget.installed}'),
        const SizedBox(height: 16),
        Text('มีอะไรใหม่', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(release.notes.isEmpty
            ? 'ผู้เผยแพร่ไม่ได้ระบุรายละเอียด'
            : release.notes),
        const SizedBox(height: 16),
        if (release.apk == null)
          const Text('ยังไม่มีไฟล์ APK กรุณาตรวจสอบอีกครั้งภายหลัง')
        else if (!busy)
          Text(
              'ดาวน์โหลด ${(release.size / 1048576).toStringAsFixed(1)} MB จาก GitHub แล้วกดยืนยันการติดตั้งบน Android'),
        if (error != null)
          Text(error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ]),
      actions: [
        if (busy) ...[
          LinearProgressIndicator(value: progress),
          Text(progress == 1
              ? 'กำลังตรวจสอบไฟล์…'
              : 'ดาวน์โหลด ${(progress * 100).floor()}%'),
        ],
        TextButton(
            onPressed: busy && progress == 1
                ? null
                : () => Navigator.pop(context, !busy),
            child: Text(busy ? 'ยกเลิก' : 'ไว้ภายหลัง')),
        if (!busy && release.apk != null)
          FilledButton(onPressed: download, child: const Text('อัปเดตเลย')),
      ],
    );
  }
}
