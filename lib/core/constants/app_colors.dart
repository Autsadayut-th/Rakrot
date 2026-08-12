import 'package:flutter/material.dart';

/// สีหลักของแอป Rakrot — ใช้จากที่นี่แทน hard-coded ทุกที่
class AppColors {
  AppColors._(); // ป้องกันการสร้าง instance

  // สีหลัก
  static const Color primary = Color(0xFF1a237e);
  static const Color primaryLight = Color(0xFF534bae);
  static const Color primaryDark = Color(0xFF000051);

  // สีเสริม
  static const Color accent = Color(0xFFFF6D00);
  static const Color accentLight = Color(0xFFFF9E40);

  // สีพื้นหลัง
  static const Color background = Color(0xFFF5F7FA);
  static const Color surface = Colors.white;
  static const Color cardBackground = Colors.white;

  // สีข้อความ
  static const Color textPrimary = Color(0xFF333333);
  static const Color textSecondary = Color(0xFF757575);
  static const Color textHint = Color(0xFFBDBDBD);

  // สีสถานะ
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFF9800);
  static const Color error = Color(0xFFE53935);
  static const Color info = Color(0xFF2196F3);

  // สีสำหรับ feature cards
  static const Color carColor = Color(0xFF3F51B5);
  static const Color serviceColor = Color(0xFF2196F3);
  static const Color fuelColor = Color(0xFF4CAF50);
  static const Color reminderColor = Color(0xFFFF9800);
}
