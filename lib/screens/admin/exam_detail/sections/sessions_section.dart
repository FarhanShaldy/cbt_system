// ══════════════════════════════════════════════════════════════
// FILE   : sessions_section.dart
// SECTION: Sesi Ujian
// Fungsi : Menampilkan daftar sesi ujian siswa dengan status & skor
// State  : AdminExamDetailState via adminExamDetailProvider(examId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../../../../utils/score_helper.dart';
import '../exam_detail_notifier.dart';

class SessionsSection extends ConsumerWidget {
  final String examId;
  const SessionsSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminExamDetailProvider(examId));
    final notifier = ref.read(adminExamDetailProvider(examId).notifier);

    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.people_outline,
                    color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Sesi Ujian (${state.examSessions.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            if (state.examSessions.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppTheme.spacingXl),
                  child: Text('Belum ada siswa yang mengerjakan ujian ini'),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: state.examSessions.length,
                itemBuilder: (context, index) => _buildSessionItem(
                    context, state.examSessions[index], notifier),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionItem(
    BuildContext context,
    Map<String, dynamic> session,
    AdminExamDetailNotifier notifier,
  ) {
    final studentName =
        session['users']?['full_name'] ?? 'Siswa Tidak Diketahui';
    final status = _getSessionStatus(session['status'] ?? '');
    final statusColor = _getSessionStatusColor(session['status'] ?? '');
    // student_results sudah dinormalisasi jadi Map? oleh AdminExamDetailService
    final results = session['student_results'] as Map<String, dynamic>?;
    final percentage = results?['percentage'] as num?;
    final grade = results?['grade'] as String?;
    final passed = results?['passed'] as bool?;

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingSm),
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor:
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
          child: Text(
            studentName.isNotEmpty ? studentName[0].toUpperCase() : 'S',
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        title: Text(studentName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'Mulai: ${notifier.formatDateTime(session['start_time'], convertToWib: false)}'),
            if (session['end_time'] != null)
              Text(
                  'Selesai: ${notifier.formatDateTime(session['end_time'], convertToWib: false)}'),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Text(
                status,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (percentage != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  grade != null
                      ? '${ScoreHelper.formatScore(percentage)}  $grade'
                      : ScoreHelper.formatScore(percentage),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: ScoreHelper.getColor(passed),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _getSessionStatus(String status) {
    switch (status) {
      case 'In Progress': return 'Sedang Berlangsung';
      case 'Completed': return 'Selesai';
      case 'Terminated': return 'Dihentikan';
      default: return status;
    }
  }

  Color _getSessionStatusColor(String status) {
    switch (status) {
      case 'In Progress': return AppTheme.materialOrange;
      case 'Completed': return AppTheme.materialGreen;
      case 'Terminated': return AppTheme.materialRed;
      default: return AppTheme.grey500;
    }
  }
}
