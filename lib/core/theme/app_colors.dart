import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xFF4F46E5);
  static const primarySoft = Color(0xFFEEF0FF);
  static const background = Color(0xFFF6F7FB);
  static const surface = Colors.white;
  static const textPrimary = Color(0xFF111827);
  static const textSecondary = Color(0xFF6B7280);
  static const border = Color(0xFFE5E7EB);

  static const urgent = Color(0xFFB91C1C);
  static const urgentSoft = Color(0xFFFEE2E2);
  static const success = Color(0xFF16A34A);
  static const successSoft = Color(0xFFDCFCE7);
  static const amber = Color(0xFFF59E0B);

  /// สีให้เลือกกำกับแท็กในหน้า Editor
  static const tagPalette = [
    Color(0xFF4F46E5), // indigo
    Color(0xFF0EA5E9), // sky
    Color(0xFF16A34A), // green
    Color(0xFFF59E0B), // amber
    Color(0xFFEA580C), // orange
    Color(0xFFDB2777), // pink
    Color(0xFF9333EA), // purple
    Color(0xFF64748B), // slate
  ];

  /// สีแถบซ้ายของการ์ดเตือนความจำ (วนตามลำดับ)
  static const reminderAccents = [urgent, primary, Color(0xFF0EA5E9)];
}
