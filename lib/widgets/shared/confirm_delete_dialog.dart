import 'package:flutter/material.dart';

/// Dialog ยืนยันการลบ — ใช้แทน showDialog ที่ซ้ำในทุก screen
class ConfirmDeleteDialog extends StatelessWidget {
  final String title;
  final String content;
  final String cancelText;
  final String confirmText;

  const ConfirmDeleteDialog({
    super.key,
    this.title = 'ยืนยันการลบ',
    required this.content,
    this.cancelText = 'ยกเลิก',
    this.confirmText = 'ลบ',
  });

  /// แสดง dialog และ return true ถ้ายืนยัน, false ถ้ายกเลิก
  static Future<bool> show(
    BuildContext context, {
    String title = 'ยืนยันการลบ',
    required String content,
    String cancelText = 'ยกเลิก',
    String confirmText = 'ลบ',
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (_) => ConfirmDeleteDialog(
            title: title,
            content: content,
            cancelText: cancelText,
            confirmText: confirmText,
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: Text(content),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelText),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
          child: Text(confirmText),
        ),
      ],
    );
  }
}
