// ══════════════════════════════════════════════════════════════
// FILE   : exam_header_section.dart
// SECTION: Exam Header (AppBar bottom)
// Fungsi : Menampilkan timer badge (normal/warning) + "Soal X/Y"
// State  : ExamState via examProvider(examId)
// Methods: (read-only)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_notifier.dart';

class ExamHeaderSection extends ConsumerWidget {
  final String examId;

  const ExamHeaderSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examProvider(examId));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Timer badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: state.isWarningTime
                  ? AppTheme.accentYellowOrange
                  : AppTheme.pureWhite.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.timer,
                  size: 16,
                  color: state.isWarningTime
                      ? AppTheme.navyDarkGray
                      : AppTheme.pureWhite,
                ),
                const SizedBox(width: 4),
                Text(
                  state.formattedTime,
                  style: TextStyle(
                    color: state.isWarningTime
                        ? AppTheme.navyDarkGray
                        : AppTheme.pureWhite,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Soal X/Y
          Text(
            'Soal ${state.currentQuestionIndex + 1}/${state.questions.length}',
            style: const TextStyle(
              color: AppTheme.pureWhite,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
