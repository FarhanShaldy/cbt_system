// ══════════════════════════════════════════════════════════════
// FILE   : completed_session_card.dart
// Fungsi : Card untuk sesi yang sudah selesai
// Note   : StatelessWidget — formatDateTime diinline, tidak depend on notifier
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../../../theme/app_theme.dart';
import '../../../../../utils/score_helper.dart';

class CompletedSessionCard extends StatelessWidget {
  final String examId;
  final Map<String, dynamic> session;

  const CompletedSessionCard({
    super.key,
    required this.examId,
    required this.session,
  });

  @override
  Widget build(BuildContext context) {
    final studentName = session['users']?['full_name'] ?? 'Siswa Tidak Diketahui';
    final results = session['student_results'] as Map<String, dynamic>?;
    final percentage = results?['percentage'] as num?;
    final passed = results?['passed'] as bool?;
    final isTerminated = session['status'] == 'Terminated';

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isTerminated
              ? AppTheme.materialRed.withValues(alpha: 0.1)
              : AppTheme.materialGreen.withValues(alpha: 0.1),
          child: Icon(
            isTerminated ? Icons.block : Icons.check_circle,
            color: isTerminated ? AppTheme.materialRed : AppTheme.materialGreen,
          ),
        ),
        title: Text(studentName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isTerminated)
              Container(
                margin: const EdgeInsets.only(bottom: 2),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.materialRed.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'Dihentikan',
                  style: TextStyle(
                    color: AppTheme.materialRed,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (session['start_time'] != null)
              Text('Mulai: ${_formatDateTime(session['start_time'])}'),
            if (session['end_time'] != null)
              Text('Selesai: ${_formatDateTime(session['end_time'])}'),
          ],
        ),
        trailing: SizedBox(
          width: 72,
          child: Align(
            alignment: Alignment.centerRight,
            child: percentage != null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        ScoreHelper.formatScore(percentage),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: ScoreHelper.getColor(passed),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (results?['grade'] != null)
                        Text(
                          results!['grade'] as String,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: ScoreHelper.getColor(passed),
                          ),
                          maxLines: 1,
                        ),
                    ],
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

  // Format datetime string ke dd/MM/yyyy HH:mm WIB
  // DB menyimpan WIB time dengan UTC timezone indicator — komponen waktu dipakai langsung
  static String _formatDateTime(String? dateTimeStr) {
    if (dateTimeStr == null) return 'N/A';
    final dt = DateTime.parse(dateTimeStr);
    final d = dt.isUtc
        ? DateTime(dt.year, dt.month, dt.day, dt.hour, dt.minute)
        : dt;
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')} WIB';
  }
}
