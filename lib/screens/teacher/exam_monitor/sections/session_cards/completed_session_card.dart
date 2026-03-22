// ══════════════════════════════════════════════════════════════
// FILE   : completed_session_card.dart
// Fungsi : Card untuk sesi yang sudah selesai
// State  : ExamMonitorState via examMonitorProvider(examId)
// Methods: formatDateTime()
// Note   : student_results sudah dinormalisasi di Notifier (Rule 2)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exam_monitor_notifier.dart';

class CompletedSessionCard extends ConsumerWidget {
  final String examId;
  final Map<String, dynamic> session;

  const CompletedSessionCard({
    super.key,
    required this.examId,
    required this.session,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(examMonitorProvider(examId)); // rebuild saat state berubah
    final notifier = ref.read(examMonitorProvider(examId).notifier);
    final studentName = session['users']?['full_name'] ?? 'Siswa Tidak Diketahui';
    final results = session['student_results'] as Map<String, dynamic>?;
    final percentage = results?['percentage'] as double?;
    final passed = results?['passed'] as bool?;

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.materialGreen.withValues(alpha: 0.1),
          child: const Icon(Icons.check_circle, color: AppTheme.materialGreen),
        ),
        title: Text(studentName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (session['start_time'] != null)
              Text('Mulai: ${notifier.formatDateTime(session['start_time'])}'),
            if (session['end_time'] != null)
              Text('Selesai: ${notifier.formatDateTime(session['end_time'])}'),
          ],
        ),
        trailing: SizedBox(
          width: 60,
          child: Align(
            alignment: Alignment.centerRight,
            child: percentage != null
                ? Text(
                    '${percentage.toStringAsFixed(0)}%',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: (passed == true || percentage >= 70)
                              ? AppTheme.materialGreen
                              : AppTheme.materialOrange,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )
                : Text(
                    'Belum',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
        ),
      ),
    );
  }
}
