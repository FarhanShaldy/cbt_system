// ══════════════════════════════════════════════════════════════
// FILE   : active_session_card.dart
// Fungsi : Card untuk sesi yang sedang berjalan
//          Highlight merah + badge CURANG jika is_flagged=true
// Note   : StatelessWidget — format utils diinline, tidak depend on notifier
//          onTerminate optional: jika null, TerminateSessionDialog baca examMonitorProvider
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../../../theme/app_theme.dart';
import 'end_session_dialog.dart';
import 'terminate_session_dialog.dart';

class ActiveSessionCard extends StatelessWidget {
  final String examId;
  final Map<String, dynamic> session;

  /// Callback terminate — diperlukan saat dipakai oleh admin.
  /// Jika null (default untuk teacher), TerminateSessionDialog membaca examMonitorProvider.
  final Future<void> Function(String sessionId)? onTerminate;

  /// Callback end (Akhiri Sesi normal) — diperlukan saat dipakai oleh admin.
  /// Jika null (default untuk teacher), EndSessionDialog membaca examMonitorProvider.
  final Future<void> Function(String sessionId)? onEnd;

  const ActiveSessionCard({
    super.key,
    required this.examId,
    required this.session,
    this.onTerminate,
    this.onEnd,
  });

  @override
  Widget build(BuildContext context) {
    final studentName =
        session['users']?['full_name'] ?? 'Siswa Tidak Diketahui';
    final duration = _getSessionDurationSeconds(session);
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
                    color:
                        isFlagged ? Colors.white : AppTheme.materialOrange,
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
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(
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
                      color: isFlagged
                          ? Colors.white
                          : AppTheme.materialOrange,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (violationCount > 0) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.crisis_alert,
                      color: Colors.amber, size: 16),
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
                    _formatDuration(duration),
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
                    _formatDuration(timeRemaining),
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
                    builder: (_) => isFlagged
                        ? TerminateSessionDialog(
                            examId: examId,
                            sessionId: session['id'],
                            studentName: studentName,
                            violationCount: violationCount,
                            onConfirm: onTerminate,
                          )
                        : EndSessionDialog(
                            examId: examId,
                            sessionId: session['id'],
                            studentName: studentName,
                            onConfirm: onEnd,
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

  // Format detik ke string Xj Ym Zd
  static String _formatDuration(dynamic seconds) {
    if (seconds == null) return '0d';
    int s;
    if (seconds is int) {
      s = seconds;
    } else if (seconds is double) {
      s = seconds.toInt();
    } else if (seconds is String) {
      s = int.tryParse(seconds) ?? 0;
    } else {
      s = 0;
    }
    if (s <= 0) return '0d';
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    if (h > 0) return '${h}j ${m}m ${sec}d';
    if (m > 0) return '${m}m ${sec}d';
    return '${sec}d';
  }

  // Hitung durasi sesi aktif dari start_time hingga sekarang (dalam detik)
  static int _getSessionDurationSeconds(Map<String, dynamic> session) {
    if (session['start_time'] == null) return 0;
    try {
      final startStr = session['start_time'].toString();
      final localStart = DateTime.parse(startStr.split('.')[0]);
      final duration = DateTime.now().difference(localStart).inSeconds;
      return duration > 0 ? duration : 0;
    } catch (_) {
      return 0;
    }
  }
}
