// ══════════════════════════════════════════════════════════════
// FILE   : active_session_card.dart
// Fungsi : Card untuk sesi yang sedang berjalan
//          Tampilkan highlight merah + badge CURANG jika is_flagged=true
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exam_monitor_notifier.dart';
import 'terminate_session_dialog.dart';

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
    final notifier = ref.read(examMonitorProvider(examId).notifier);
    final studentName =
        session['users']?['full_name'] ?? 'Siswa Tidak Diketahui';
    final duration = notifier.getSessionDurationSeconds(session);
    final timeRemaining = session['remaining_time'] ?? 0;
    final currentQuestion = session['current_question'] ?? 0;
    final isFlagged = session['is_flagged'] == true;
    final violationCount = (session['violation_count'] as int?) ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: isFlagged
          ? Colors.red.shade700
          : Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: isFlagged
                      ? Colors.red.shade900
                      : AppTheme.materialOrange.withValues(alpha: 0.1),
                  child: Icon(
                    isFlagged ? Icons.warning_rounded : Icons.person,
                    color: isFlagged ? Colors.white : AppTheme.materialOrange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        studentName,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: isFlagged ? Colors.white : null,
                            ),
                      ),
                      Text(
                        session['users']?['email'] ?? '',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: isFlagged
                                  ? Colors.white70
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isFlagged
                        ? Colors.red.shade900
                        : AppTheme.materialOrange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isFlagged ? 'CURANG' : 'Aktif',
                    style: TextStyle(
                      color: isFlagged ? Colors.white : AppTheme.materialOrange,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (isFlagged && violationCount > 0) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.crisis_alert, color: Colors.amber, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '$violationCount kali keluar layar terdeteksi',
                    style: const TextStyle(
                      color: Colors.amber,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppTheme.spacingMd),
            Row(
              children: [
                _buildSessionInfo(
                    context,
                    Icons.timer,
                    'Durasi',
                    notifier.formatDuration(duration),
                    isFlagged),
                const SizedBox(width: AppTheme.spacingLg),
                _buildSessionInfo(
                    context,
                    Icons.help_outline,
                    'Soal',
                    '$currentQuestion',
                    isFlagged),
                const SizedBox(width: AppTheme.spacingLg),
                _buildSessionInfo(
                    context,
                    Icons.hourglass_top,
                    'Sisa Waktu',
                    notifier.formatDuration(timeRemaining),
                    isFlagged),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => TerminateSessionDialog(
                      examId: examId,
                      sessionId: session['id'],
                      studentName: studentName,
                      violationCount: violationCount,
                    ),
                  ),
                  icon: Icon(
                    Icons.stop_circle_outlined,
                    size: 16,
                    color: isFlagged ? Colors.white : AppTheme.materialRed,
                  ),
                  label: Text(
                    isFlagged ? 'Hentikan & Nilai 0' : 'Akhiri Sesi',
                    style: TextStyle(
                      color: isFlagged ? Colors.white : AppTheme.materialRed,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionInfo(BuildContext context, IconData icon, String label,
      String value, bool isFlagged) {
    return Column(
      children: [
        Icon(icon,
            size: 20,
            color: isFlagged
                ? Colors.white70
                : Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        Text(value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isFlagged ? Colors.white : null,
                )),
        Text(label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: isFlagged
                      ? Colors.white70
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                )),
      ],
    );
  }
}
