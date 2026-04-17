// lib/screens/teacher/exam_monitor/sections/session_cards/terminate_session_dialog.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exam_monitor_notifier.dart';

class TerminateSessionDialog extends ConsumerWidget {
  final String examId;
  final String sessionId;
  final String studentName;
  final int violationCount;
  final Future<void> Function(String sessionId)? onConfirm;

  const TerminateSessionDialog({
    super.key,
    required this.examId,
    required this.sessionId,
    required this.studentName,
    required this.violationCount,
    this.onConfirm,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.warning_rounded, color: Theme.of(context).colorScheme.error),
          const SizedBox(width: 8),
          const Text('Hentikan Sesi Ujian'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Siswa: $studentName',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          if (violationCount > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Pelanggaran tercatat: $violationCount kali keluar layar',
                style: TextStyle(
                    color: Theme.of(context).colorScheme.error, fontSize: 13),
              ),
            ),
          const SizedBox(height: 16),
          const Text('Tindakan ini akan:'),
          const SizedBox(height: 8),
          _buildConsequence(context, '• Menghapus semua jawaban siswa'),
          _buildConsequence(context, '• Memberikan nilai 0'),
          _buildConsequence(context, '• Mengeluarkan siswa dari ujian'),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Tindakan TIDAK BISA dibatalkan.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onErrorContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            if (onConfirm != null) {
              onConfirm!(sessionId);
            } else {
              ref
                  .read(examMonitorProvider(examId).notifier)
                  .terminateStudentSession(sessionId);
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          child: const Text('Hentikan & Nilai 0'),
        ),
      ],
    );
  }

  Widget _buildConsequence(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(text,
          style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant)),
    );
  }
}
