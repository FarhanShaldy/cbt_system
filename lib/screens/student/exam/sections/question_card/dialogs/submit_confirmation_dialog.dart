// ══════════════════════════════════════════════════════════════
// FILE   : submit_confirmation_dialog.dart
// Fungsi : Dialog konfirmasi kumpulkan ujian
//          Menampilkan jumlah soal yang belum dijawab
// Methods: showSubmitConfirmationDialog()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../../theme/app_theme.dart';
import '../../../exam_notifier.dart';

void showSubmitConfirmationDialog(
  BuildContext context,
  WidgetRef ref,
  String examId,
) {
  final state = ref.read(examProvider(examId));
  final unansweredCount = state.unansweredCount;

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: const Text('Kumpulkan Ujian'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (unansweredCount > 0) ...[
            Text(
              'Anda memiliki $unansweredCount soal yang belum dijawab.',
              style: const TextStyle(
                color: AppTheme.materialRed,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            const Text('Apakah Anda yakin ingin mengumpulkan ujian?'),
          ] else ...[
            const Text(
                'Semua soal telah dijawab. Apakah Anda yakin ingin mengumpulkan ujian?'),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(ctx);
            ref.read(examProvider(examId).notifier).finishExam();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryBlue,
            foregroundColor: AppTheme.pureWhite,
          ),
          child: const Text('Kumpulkan'),
        ),
      ],
    ),
  );
}
