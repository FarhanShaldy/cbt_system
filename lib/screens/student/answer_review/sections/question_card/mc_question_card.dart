// ══════════════════════════════════════════════════════════════
// FILE   : mc_question_card.dart
// SECTION: Multiple Choice Question Card
// Fungsi : Menampilkan soal pilihan ganda beserta pilihan jawaban
//          dengan visual correctness (hijau/merah/abu)
// Note   : StatelessWidget — semua data diterima via constructor
//          dari question_card_section.dart
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../../../theme/app_theme.dart';

class MCQuestionCard extends StatelessWidget {
  final Map<String, dynamic> question;
  final Map<String, dynamic>? studentAnswer;
  final bool isAnswerCorrect;
  final List<Map<String, dynamic>> options;

  const MCQuestionCard({
    super.key,
    required this.question,
    required this.studentAnswer,
    required this.isAnswerCorrect,
    required this.options,
  });

  // Cek apakah opsi ini yang dipilih siswa
  bool _isStudentSelectedOption(Map<String, dynamic> option) {
    if (studentAnswer == null) return false;
    return studentAnswer!['selected_option_id'] == option['id'];
  }

  // Cek apakah opsi ini adalah jawaban benar
  bool _isOptionCorrect(Map<String, dynamic> option) {
    return option['is_correct'] == true;
  }

  // Warna background indikator huruf (A/B/C/D)
  Color? _getIndicatorColor(
      bool isSelected, bool isCorrect, bool wasAnswered) {
    if (!wasAnswered) return AppTheme.grey300;
    if (isSelected) {
      return isAnswerCorrect ? AppTheme.materialGreen : AppTheme.materialRed;
    }
    if (isCorrect && !isAnswerCorrect) return AppTheme.materialGreen;
    return AppTheme.grey300;
  }

  // Warna border indikator huruf
  Color _getIndicatorBorderColor(bool isSelected, bool isCorrect) {
    if (isSelected) return AppTheme.pureWhite;
    if (isCorrect && !isAnswerCorrect) return AppTheme.pureWhite;
    return AppTheme.grey400;
  }

  // Warna teks indikator huruf
  Color _getIndicatorTextColor(
      bool isSelected, bool isCorrect, bool wasAnswered) {
    if (!wasAnswered) return AppTheme.grey600;
    if (isSelected) return AppTheme.pureWhite;
    if (isCorrect && !isAnswerCorrect) return AppTheme.pureWhite;
    return AppTheme.grey600;
  }

  Widget _buildOptionCard(
    BuildContext context,
    Map<String, dynamic> option,
    int index,
  ) {
    final isSelected = _isStudentSelectedOption(option);
    final isCorrect = _isOptionCorrect(option);
    final wasAnswered = studentAnswer != null;

    Color? borderColor;
    Color? backgroundColor;
    IconData? trailingIcon;
    Color? iconColor;

    if (!wasAnswered) {
      borderColor = AppTheme.grey300;
    } else if (isSelected) {
      if (isAnswerCorrect) {
        borderColor = AppTheme.materialGreen;
        backgroundColor = AppTheme.materialGreen.withValues(alpha: 0.1);
        trailingIcon = Icons.check_circle;
        iconColor = AppTheme.materialGreen;
      } else {
        borderColor = AppTheme.materialRed;
        backgroundColor = AppTheme.materialRed.withValues(alpha: 0.1);
        trailingIcon = Icons.cancel;
        iconColor = AppTheme.materialRed;
      }
    } else if (isCorrect && !isAnswerCorrect) {
      borderColor = AppTheme.materialGreen;
      backgroundColor = AppTheme.materialGreen.withValues(alpha: 0.15);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(
          color: borderColor ?? Theme.of(context).colorScheme.outlineVariant,
          width: isSelected ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Row(
        children: [
          // Indikator huruf (A, B, C, D, ...)
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _getIndicatorColor(isSelected, isCorrect, wasAnswered),
              border: Border.all(
                color: _getIndicatorBorderColor(isSelected, isCorrect),
                width: 2,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              String.fromCharCode(65 + index), // A, B, C, D...
              style: TextStyle(
                color: _getIndicatorTextColor(
                    isSelected, isCorrect, wasAnswered),
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: AppTheme.spacingMd),

          // Teks opsi
          Expanded(
            child: Text(
              option['option_text'] ?? '',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
            ),
          ),

          // Ikon status (centang/silang)
          if (trailingIcon != null)
            Icon(trailingIcon, color: iconColor, size: 24),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header soal
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.materialBlack.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Soal ${question['question_number']}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppTheme.primaryBlue,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 12),
                Text(
                  question['question_text'] ?? 'Teks soal tidak tersedia',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        height: 1.5,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Daftar opsi
          ...options.asMap().entries.map(
                (entry) => _buildOptionCard(context, entry.value, entry.key),
              ),
        ],
      ),
    );
  }
}
