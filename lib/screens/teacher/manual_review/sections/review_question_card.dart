// ══════════════════════════════════════════════════════════════
// FILE   : review_question_card.dart
// Fungsi : Card soal untuk review manual — tampilkan soal, jawaban
//          siswa, status benar/salah, dan toggle override
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../manual_review_notifier.dart';

class ReviewQuestionCard extends ConsumerWidget {
  final (String, String) providerKey;
  final int questionIndex;

  const ReviewQuestionCard({
    super.key,
    required this.providerKey,
    required this.questionIndex,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(manualReviewProvider(providerKey));
    if (questionIndex >= state.questions.length) return const SizedBox.shrink();

    final question = state.questions[questionIndex];
    final qId = question['id'] as String;
    final qType = question['question_type'] as String? ?? '';
    final qText = question['question_text'] as String? ?? '';
    final qNum = question['question_number'] as int? ?? (questionIndex + 1);
    final answer = state.getStudentAnswer(qId);
    final isCorrect = state.getIsCorrect(qId, question);
    final hasOverride = state.overrides.containsKey(qId);
    final notifier = ref.read(manualReviewProvider(providerKey).notifier);
    final isSubmitted = state.result?['is_manually_reviewed'] as bool? ?? false;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Nomor + status ──────────────────────────────────
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Soal $qNum',
                  style: const TextStyle(
                    color: AppTheme.primaryBlue,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _typeColor(qType).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  qType == 'Essay' ? 'Essay' : 'Pilihan Ganda',
                  style: TextStyle(
                    color: _typeColor(qType),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (hasOverride) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.materialOrange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Dioverride',
                    style: TextStyle(
                      color: AppTheme.materialOrange,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: AppTheme.spacingMd),

          // ── Teks soal ────────────────────────────────────────
          Card(
            elevation: 0,
            color: Theme.of(context).colorScheme.surfaceContainer,
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spacingMd),
              child: Text(
                qText,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ),

          const SizedBox(height: AppTheme.spacingMd),

          // ── Jawaban siswa ────────────────────────────────────
          _buildStudentAnswer(context, question, answer, qType),

          const SizedBox(height: AppTheme.spacingLg),

          // ── Status saat ini ──────────────────────────────────
          _buildCurrentStatus(context, isCorrect),

          const SizedBox(height: AppTheme.spacingMd),

          // ── Toggle override (hanya jika belum submitted) ─────
          if (!isSubmitted) _buildOverrideToggle(context, qId, isCorrect, notifier),
        ],
      ),
    );
  }

  Widget _buildStudentAnswer(
    BuildContext context,
    Map<String, dynamic> question,
    Map<String, dynamic>? answer,
    String qType,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Jawaban Siswa:',
          style: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        if (answer == null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: AppTheme.grey500.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: AppTheme.grey500.withValues(alpha: 0.3)),
            ),
            child: Text(
              'Tidak ada jawaban',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
            ),
          )
        else if (qType == 'Essay')
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: AppTheme.primaryBlue.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(
                  color: AppTheme.primaryBlue.withValues(alpha: 0.2)),
            ),
            child: Text(
              answer['answer_text'] as String? ?? '-',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          ..._buildMcOptions(context, question, answer),
      ],
    );
  }

  List<Widget> _buildMcOptions(
    BuildContext context,
    Map<String, dynamic> question,
    Map<String, dynamic> answer,
  ) {
    final options = (question['options'] as List? ?? [])
        .map((o) => Map<String, dynamic>.from(o))
        .toList();
    final selectedId = answer['selected_option_id'] as String?;

    return options.map((opt) {
      final optId = opt['id'] as String;
      final optText = opt['option_text'] as String? ?? '';
      final isCorrectOption = opt['is_correct'] as bool? ?? false;
      final isSelected = optId == selectedId;

      Color bgColor = Colors.transparent;
      Color borderColor =
          Theme.of(context).colorScheme.outline.withValues(alpha: 0.3);
      Widget? trailing;

      if (isSelected && isCorrectOption) {
        bgColor = AppTheme.materialGreen.withValues(alpha: 0.1);
        borderColor = AppTheme.materialGreen;
        trailing =
            const Icon(Icons.check_circle, color: AppTheme.materialGreen, size: 18);
      } else if (isSelected && !isCorrectOption) {
        bgColor = AppTheme.materialRed.withValues(alpha: 0.1);
        borderColor = AppTheme.materialRed;
        trailing =
            const Icon(Icons.cancel, color: AppTheme.materialRed, size: 18);
      } else if (!isSelected && isCorrectOption) {
        bgColor = AppTheme.materialGreen.withValues(alpha: 0.05);
        borderColor = AppTheme.materialGreen.withValues(alpha: 0.5);
        trailing = Icon(Icons.check_circle_outline,
            color: AppTheme.materialGreen.withValues(alpha: 0.6), size: 18);
      }

      return Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                optText,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      );
    }).toList();
  }

  Widget _buildCurrentStatus(BuildContext context, bool? isCorrect) {
    final color = isCorrect == null
        ? AppTheme.grey500
        : isCorrect
            ? AppTheme.materialGreen
            : AppTheme.materialRed;
    final icon = isCorrect == null
        ? Icons.help_outline
        : isCorrect
            ? Icons.check_circle_outline
            : Icons.cancel_outlined;
    final label = isCorrect == null
        ? 'Belum dapat dinilai otomatis'
        : isCorrect
            ? 'Benar'
            : 'Salah';

    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 6),
        Text(
          'Status saat ini: $label',
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: color, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildOverrideToggle(
    BuildContext context,
    String questionId,
    bool? currentIsCorrect,
    ManualReviewNotifier notifier,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Override Status:',
          style: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => notifier.toggleOverride(questionId, true),
                icon: const Icon(Icons.check_circle_outline, size: 18),
                label: const Text('Tandai Benar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.materialGreen,
                  side: BorderSide(
                    color: currentIsCorrect == true
                        ? AppTheme.materialGreen
                        : AppTheme.materialGreen.withValues(alpha: 0.4),
                    width: currentIsCorrect == true ? 2 : 1,
                  ),
                  backgroundColor: currentIsCorrect == true
                      ? AppTheme.materialGreen.withValues(alpha: 0.08)
                      : null,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => notifier.toggleOverride(questionId, false),
                icon: const Icon(Icons.cancel_outlined, size: 18),
                label: const Text('Tandai Salah'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.materialRed,
                  side: BorderSide(
                    color: currentIsCorrect == false
                        ? AppTheme.materialRed
                        : AppTheme.materialRed.withValues(alpha: 0.4),
                    width: currentIsCorrect == false ? 2 : 1,
                  ),
                  backgroundColor: currentIsCorrect == false
                      ? AppTheme.materialRed.withValues(alpha: 0.08)
                      : null,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Tekan tombol yang sama lagi untuk membatalkan override.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }

  Color _typeColor(String qType) =>
      qType == 'Essay' ? AppTheme.materialOrange : AppTheme.primaryBlue;
}
