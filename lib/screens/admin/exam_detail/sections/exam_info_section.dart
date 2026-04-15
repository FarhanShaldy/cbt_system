// ══════════════════════════════════════════════════════════════
// FILE   : exam_info_section.dart
// SECTION: Informasi Ujian
// Fungsi : Menampilkan detail ujian (judul, status badge, info grid)
//          + baris "Dibuat oleh" (khusus admin)
// State  : AdminExamDetailState via adminExamDetailProvider(examId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_detail_notifier.dart';

class ExamInfoSection extends ConsumerWidget {
  final String examId;
  const ExamInfoSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminExamDetailProvider(examId));
    final notifier = ref.read(adminExamDetailProvider(examId).notifier);

    if (state.exam == null) return const SizedBox.shrink();
    final exam = state.exam!;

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
                Expanded(
                  child: Text(
                    exam['title'] ?? 'Tanpa Judul',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                _buildStatusBadge(context, exam['status'] ?? 'Draft'),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            if (exam['description'] != null &&
                exam['description'].toString().isNotEmpty) ...[
              Text(
                exam['description'],
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: AppTheme.spacingMd),
            ],
            _buildInfoRow(context, Icons.book_outlined, 'Mata Pelajaran',
                exam['subjects']?['name'] ?? 'N/A'),
            _buildInfoRow(
              context,
              Icons.people_outline,
              'Kelas',
              '${exam['classes']?['name'] ?? 'N/A'} (Kelas ${exam['classes']?['grade_level'] ?? 'N/A'})',
            ),
            _buildInfoRow(context, Icons.category_outlined, 'Tipe Ujian',
                exam['exam_types']?['name'] ?? 'N/A'),
            _buildInfoRow(context, Icons.timer_outlined, 'Durasi',
                '${exam['exam_types']?['duration_minutes'] ?? 60} menit'),
            _buildInfoRow(context, Icons.schedule_outlined, 'Waktu Mulai',
                notifier.formatDateTime(exam['start_time'])),
            _buildInfoRow(context, Icons.event_available_outlined, 'Waktu Selesai',
                notifier.formatDateTime(exam['end_time'])),
            _buildInfoRow(context, Icons.help_outline, 'Jumlah Soal',
                '${state.questions.length} soal'),
            _buildInfoRow(context, Icons.person_outline, 'Peserta',
                '${state.examSessions.length} siswa'),
            _buildInfoRow(context, Icons.shuffle, 'Acak Soal',
                exam['randomize_questions'] == true ? 'Ya' : 'Tidak'),
            _buildInfoRow(
              context,
              Icons.visibility_outlined,
              'Tampilkan Hasil',
              exam['show_results_immediately'] == true
                  ? 'Langsung'
                  : 'Setelah Selesai',
            ),
            // Khusus admin: tampilkan pembuat ujian
            _buildInfoRow(context, Icons.account_circle_outlined, 'Dibuat oleh',
                exam['users']?['full_name'] ?? 'N/A'),
            _buildInfoRow(context, Icons.create_outlined, 'Dibuat pada',
                notifier.formatDateTime(exam['created_at'])),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context, String status) {
    final color = _getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        _getExamStatus(status),
        style: TextStyle(color: color, fontWeight: FontWeight.w500),
      ),
    );
  }

  Widget _buildInfoRow(
      BuildContext context, IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  String _getExamStatus(String status) {
    switch (status) {
      case 'Active': return 'Aktif';
      case 'Draft': return 'Draft';
      case 'Completed': return 'Selesai';
      case 'Scheduled': return 'Terjadwal';
      case 'Inactive': return 'Tidak Aktif';
      default: return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Active': return AppTheme.materialGreen;
      case 'Draft': return AppTheme.grey500;
      case 'Completed': return AppTheme.materialBlue;
      case 'Scheduled': return AppTheme.materialOrange;
      case 'Inactive': return AppTheme.materialRed;
      default: return AppTheme.grey500;
    }
  }
}
