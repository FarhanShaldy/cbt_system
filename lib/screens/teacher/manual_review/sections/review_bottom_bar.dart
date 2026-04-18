// ══════════════════════════════════════════════════════════════
// FILE   : review_bottom_bar.dart
// Fungsi : Bottom bar review manual — progress + navigasi + submit
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../manual_review_notifier.dart';

class ReviewBottomBar extends ConsumerWidget {
  final (String, String) providerKey;
  final VoidCallback onSubmit;

  const ReviewBottomBar({
    super.key,
    required this.providerKey,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(manualReviewProvider(providerKey));
    final notifier = ref.read(manualReviewProvider(providerKey).notifier);
    final total = state.questions.length;
    final current = state.currentQuestionIndex;
    final overrideCount = state.overrides.length;
    final isSubmitted =
        state.result?['is_manually_reviewed'] as bool? ?? false;

    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppTheme.spacingMd, AppTheme.spacingSm, AppTheme.spacingMd, AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color:
                Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Progress ─────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Soal ${current + 1} / $total',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              if (overrideCount > 0 && !isSubmitted)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.materialOrange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$overrideCount override',
                    style: const TextStyle(
                      color: AppTheme.materialOrange,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // ── Navigasi + Submit ─────────────────────────────────
          Row(
            children: [
              IconButton(
                onPressed: current > 0
                    ? () => notifier.goToQuestion(current - 1)
                    : null,
                icon: const Icon(Icons.arrow_back_ios, size: 18),
                tooltip: 'Soal Sebelumnya',
              ),
              Expanded(
                child: isSubmitted
                    ? Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.materialGreen.withValues(alpha: 0.1),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusMd),
                          border: Border.all(
                              color: AppTheme.materialGreen
                                  .withValues(alpha: 0.3)),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle,
                                color: AppTheme.materialGreen, size: 18),
                            SizedBox(width: 6),
                            Text(
                              'Sudah Direview',
                              style: TextStyle(
                                color: AppTheme.materialGreen,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ElevatedButton.icon(
                        onPressed:
                            state.isSubmitting ? null : onSubmit,
                        icon: state.isSubmitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.pureWhite),
                              )
                            : const Icon(Icons.save_outlined, size: 18),
                        label: Text(
                            state.isSubmitting ? 'Menyimpan...' : 'Submit Review'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryBlue,
                          foregroundColor: AppTheme.pureWhite,
                        ),
                      ),
              ),
              IconButton(
                onPressed: current < total - 1
                    ? () => notifier.goToQuestion(current + 1)
                    : null,
                icon: const Icon(Icons.arrow_forward_ios, size: 18),
                tooltip: 'Soal Berikutnya',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
