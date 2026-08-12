import 'dart:io';
import 'package:flutter/material.dart';

class ReceiptViewerDialog extends StatelessWidget {
  final String imagePath;
  final String title;

  const ReceiptViewerDialog({
    super.key,
    required this.imagePath,
    required this.title,
  });

  static void show(BuildContext context, {required String imagePath, required String title}) {
    showDialog(
      context: context,
      builder: (_) => ReceiptViewerDialog(imagePath: imagePath, title: title),
    );
  }

  @override
  Widget build(BuildContext context) {
    final file = File(imagePath);
    final exists = file.existsSync();

    return Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppBar(
            title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 16)),
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Flexible(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: exists
                  ? Image.file(file, fit: BoxFit.contain)
                  : const Padding(
                      padding: EdgeInsets.all(40),
                      child: Text('ไม่พบไฟล์รูปภาพใบเสร็จ', style: TextStyle(color: Colors.white70)),
                    ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
