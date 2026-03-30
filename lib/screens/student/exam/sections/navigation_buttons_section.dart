// ══════════════════════════════════════════════════════════════
// FILE   : navigation_buttons_section.dart
// SECTION: Navigation Buttons (bottom row)
// Fungsi : Tombol Sebelumnya / Selanjutnya / Kumpulkan
// State  : ExamState via examProvider(examId)
// Methods: navigateToQuestion()
// Note   : onShowSubmitConfirmation dipanggil dari screen untuk dialog
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_notifier.dart';

class NavigationButtonsSection extends ConsumerWidget {
  final String examId;
  final VoidCallback onShowSubmitConfirmation;

  const NavigationButtonsSection({
    super.key,
    required this.examId,
    required this.onShowSubmitConfirmation,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examProvider(examId));
    final notifier = ref.read(examProvider(examId).notifier);

    final isFirst = state.currentQuestionIndex == 0;
    final isLast = state.currentQuestionIndex == state.questions.length - 1;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: AppTheme.black12,
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Tombol Sebelumnya
          Expanded(
            child: ElevatedButton(
              onPressed: isFirst
                  ? null
                  : () => notifier
                      .navigateToQuestion(state.currentQuestionIndex - 1),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.navyDarkGray,
                foregroundColor: AppTheme.pureWhite,
              ),
              child: const Text('Sebelumnya'),
            ),
          ),

          const SizedBox(width: 16),

          // Tombol Selanjutnya / Kumpulkan
          Expanded(
            child: ElevatedButton(
              onPressed: isLast
                  ? onShowSubmitConfirmation
                  : () => notifier
                      .navigateToQuestion(state.currentQuestionIndex + 1),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isLast ? AppTheme.materialGreen : AppTheme.primaryBlue,
                foregroundColor: AppTheme.pureWhite,
              ),
              child: Text(isLast ? 'Kumpulkan' : 'Selanjutnya'),
            ),
          ),
        ],
      ),
    );
  }
}
