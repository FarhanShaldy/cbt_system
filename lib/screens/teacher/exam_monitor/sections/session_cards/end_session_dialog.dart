// ══════════════════════════════════════════════════════════════
// FILE   : end_session_dialog.dart
// Fungsi : Dialog konfirmasi untuk mengakhiri sesi ujian siswa
// State  : ExamMonitorState via examMonitorProvider(examId)
// Methods: endStudentSession(sessionId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exam_monitor_notifier.dart';

class EndSessionDialog extends ConsumerWidget {
  final String examId;
  final String sessionId;
  final String studentName;

  /// Callback end — diperlukan saat dipakai oleh admin.
  /// Jika null (default untuk teacher), EndSessionDialog membaca examMonitorProvider.
  final Future<void> Function(String sessionId)? onConfirm;

  const EndSessionDialog({
    super.key,
    required this.examId,
    required this.sessionId,
    required this.studentName,
    this.onConfirm,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AlertDialog(
      title: const Text('Akhiri Sesi'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Siswa: $studentName',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          const Text('Sesi ujian siswa ini akan diakhiri dan nilai akan dihitung otomatis berdasarkan jawaban yang sudah diberikan.'),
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
              ref.read(examMonitorProvider(examId).notifier).endStudentSession(sessionId);
            }
          },
          child: const Text('Akhiri Sesi'),
        ),
      ],
    );
  }
}
