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

  const EndSessionDialog({
    super.key,
    required this.examId,
    required this.sessionId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AlertDialog(
      title: const Text('Akhiri Sesi'),
      content: const Text('Apakah Anda yakin ingin mengakhiri sesi ujian siswa ini?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            ref.read(examMonitorProvider(examId).notifier).endStudentSession(sessionId);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          child: const Text('Akhiri'),
        ),
      ],
    );
  }
}
