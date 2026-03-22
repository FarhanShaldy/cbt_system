// ══════════════════════════════════════════════════════════════
// FILE   : active_session_card.dart
// Fungsi : Card untuk sesi yang sedang berjalan
// State  : ExamMonitorState via examMonitorProvider(examId)
// Methods: getSessionDurationSeconds(), formatDuration()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exam_monitor_notifier.dart';
import 'end_session_dialog.dart';

class ActiveSessionCard extends ConsumerWidget {
  final String examId;
  final Map<String, dynamic> session;

  const ActiveSessionCard({
    super.key,
    required this.examId,
    required this.session,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(examMonitorProvider(examId)); // rebuild saat state berubah
    final notifier = ref.read(examMonitorProvider(examId).notifier);
    final studentName = session['users']?['full_name'] ?? 'Siswa Tidak Diketahui';
    final duration = notifier.getSessionDurationSeconds(session);
    final timeRemaining = session['remaining_time'] ?? 0;
    final currentQuestion = session['current_question'] ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.materialOrange.withValues(alpha: 0.1),
                  child: const Icon(Icons.person, color: AppTheme.materialOrange),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        studentName,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      Text(
                        session['users']?['email'] ?? '',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.materialOrange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Aktif',
                    style: TextStyle(
                      color: AppTheme.materialOrange,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Row(
              children: [
                _buildSessionInfo(context, Icons.timer, 'Durasi', notifier.formatDuration(duration)),
                const SizedBox(width: AppTheme.spacingLg),
                _buildSessionInfo(context, Icons.help_outline, 'Soal', '$currentQuestion'),
                const SizedBox(width: AppTheme.spacingLg),
                _buildSessionInfo(context, Icons.hourglass_top, 'Sisa Waktu', notifier.formatDuration(timeRemaining)),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => EndSessionDialog(
                      examId: examId,
                      sessionId: session['id'],
                    ),
                  ),
                  icon: const Icon(Icons.stop, size: 16),
                  label: const Text('Akhiri Sesi'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.materialRed,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionInfo(BuildContext context, IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        Text(value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        Text(label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                )),
      ],
    );
  }
}
