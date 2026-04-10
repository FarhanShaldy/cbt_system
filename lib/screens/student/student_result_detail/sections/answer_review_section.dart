// ══════════════════════════════════════════════════════════════
// FILE   : answer_review_section.dart
// SECTION: Answer Review
// Fungsi : Menampilkan tombol untuk membuka review jawaban lengkap.
//          Logika cek ketersediaan di notifier, navigasi di section setelah return true.
// State  : (tidak ada — widget tidak membaca state, hanya memanggil notifier action)
// Methods: notifier.checkReviewAvailability()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../student_result_detail_notifier.dart';

class AnswerReviewSection extends ConsumerWidget {
  final String resultId;
  const AnswerReviewSection({super.key, required this.resultId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Review Jawaban',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        SizedBox(
          width: double.infinity,
          child: Card(
            elevation: AppTheme.elevationSm,
            color: Theme.of(context).colorScheme.surfaceContainer,
            child: Padding(
              padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
              child: Column(
                children: [
                  Text(
                    'Review lengkap jawaban akan tersedia setelah periode review ujian berakhir.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: isSmallScreen ? 12 : 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final canNavigate = await ref
                          .read(studentResultDetailProvider(resultId).notifier)
                          .checkReviewAvailability();
                      if (canNavigate && context.mounted) {
                        context.go('/student/review/$resultId');
                      }
                    },
                    icon: const Icon(Icons.visibility),
                    label: const Text('Lihat Review Lengkap'),
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: isSmallScreen ? 12 : 16,
                        vertical: isSmallScreen ? 6 : 8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
