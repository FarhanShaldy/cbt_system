// lib/utils/score_helper.dart
// Utilitas terpusat untuk tampilan nilai — dipakai oleh semua screen.
// Standar: tanpa satuan, warna dari field `passed` DB, bukan threshold hardcode.

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ScoreHelper {
  ScoreHelper._();

  // Warna dari field `passed` DB (dihitung berdasarkan exam_type.passing_score).
  // null = belum ada hasil → abu-abu.
  static Color getColor(bool? passed) {
    if (passed == null) return Colors.grey;
    return passed ? AppTheme.materialGreen : AppTheme.materialRed;
  }

  // Format skor tanpa satuan: 80.0 → "80", 75.5 → "75.5", null → "Belum"
  static String formatScore(dynamic percentage) {
    if (percentage == null) return 'Belum';
    final val = (percentage as num).toDouble();
    return val % 1 == 0 ? val.toInt().toString() : val.toStringAsFixed(1);
  }

  // Pesan motivasi berdasarkan kelulusan dari DB.
  static String getMessage(bool? passed) {
    if (passed == null) return '';
    return passed
        ? 'Selamat! Anda lulus ujian ini.'
        : 'Perlu perbaikan. Jangan menyerah dan terus semangat belajar!';
  }
}
