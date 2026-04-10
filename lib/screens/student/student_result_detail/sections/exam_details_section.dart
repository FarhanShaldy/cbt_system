// ══════════════════════════════════════════════════════════════
// FILE   : exam_details_section.dart
// SECTION: Exam Details
// Fungsi : Menampilkan tabel informasi detail ujian (judul, mapel, soal, waktu, dll)
// State  : StudentResultDetailState via studentResultDetailProvider
// Methods: (private) _buildDetailRow(); (private static) _formatDate(), _convertUtcToWib()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../student_result_detail_notifier.dart';

class ExamDetailsSection extends ConsumerWidget {
  final String resultId;
  const ExamDetailsSection({super.key, required this.resultId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(studentResultDetailProvider(resultId));
    // Guard: section ini hanya dirender ketika result sudah ada (parent sudah check)
    // Defensive null check untuk safety jika dipanggil di luar konteks yang diharapkan
    final result = state.result;
    if (result == null) return const SizedBox.shrink();
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Detail Ujian',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        Card(
          elevation: AppTheme.elevationSm,
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: Padding(
            padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
            child: Column(
              children: [
                _buildDetailRow(context, 'Judul Ujian',
                    result['exams']['title'] ?? 'Tidak Ada Judul', isSmallScreen),
                const Divider(),
                _buildDetailRow(context, 'Mata Pelajaran',
                    result['exams']['subjects']['name'] ?? 'Tidak Ada Mata Pelajaran',
                    isSmallScreen),
                const Divider(),
                _buildDetailRow(context, 'Total Soal',
                    '${result['total_questions'] ?? 0} soal', isSmallScreen),
                const Divider(),
                _buildDetailRow(context, 'Jawaban Benar',
                    '${result['correct_answers'] ?? 0} soal', isSmallScreen),
                const Divider(),
                _buildDetailRow(context, 'Jawaban Salah',
                    '${result['wrong_answers'] ?? 0} soal', isSmallScreen),
                const Divider(),
                _buildDetailRow(context, 'Tidak Dijawab',
                    '${result['unanswered_questions'] ?? 0} soal', isSmallScreen),
                const Divider(),
                _buildDetailRow(context, 'Waktu Pengerjaan',
                    '${result['time_taken_minutes'] ?? 0} menit', isSmallScreen),
                const Divider(),
                _buildDetailRow(
                    context,
                    'Tanggal Selesai',
                    _formatDate(result['completion_time'], isSmallScreen),
                    isSmallScreen),
                const Divider(),
                _buildDetailRow(
                    context,
                    'Nilai',
                    '${result['percentage']?.toStringAsFixed(1) ?? '0.0'}',
                    isSmallScreen),
                const Divider(),
                _buildDetailRow(
                    context, 'Grade', '${result['grade'] ?? 'T'}', isSmallScreen),
                const Divider(),
                _buildDetailRow(
                    context,
                    'Status Kelulusan',
                    result['passed'] == true ? 'LULUS' : 'TIDAK LULUS',
                    isSmallScreen),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(
      BuildContext context, String label, String value, bool isSmallScreen) {
    return Padding(
      padding:
          EdgeInsets.symmetric(vertical: isSmallScreen ? 4.0 : AppTheme.spacingSm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: isSmallScreen ? 11 : 14,
              ),
            ),
          ),
          const Spacer(flex: 1),
          Expanded(
            flex: 5,
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w500,
                fontSize: isSmallScreen ? 11 : 14,
              ),
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // Format date string UTC ke tampilan WIB
  // Format compact (isSmallScreen): "06/01/26 14:30"
  // Format full: "06/01/2026 14:30 WIB"
  static String _formatDate(String? dateString, bool isSmallScreen) {
    if (dateString == null) return 'Tanggal tidak valid';
    try {
      final date = DateTime.parse(dateString);
      final wibTime = _convertUtcToWib(date);
      if (isSmallScreen) {
        final year2Digits = wibTime.year.toString().substring(2);
        return '${wibTime.day.toString().padLeft(2, '0')}/'
            '${wibTime.month.toString().padLeft(2, '0')}/'
            '$year2Digits '
            '${wibTime.hour.toString().padLeft(2, '0')}:'
            '${wibTime.minute.toString().padLeft(2, '0')}';
      } else {
        return '${wibTime.day.toString().padLeft(2, '0')}/'
            '${wibTime.month.toString().padLeft(2, '0')}/'
            '${wibTime.year} '
            '${wibTime.hour.toString().padLeft(2, '0')}:'
            '${wibTime.minute.toString().padLeft(2, '0')} WIB';
      }
    } catch (e) {
      return 'Tanggal tidak valid';
    }
  }

  // WIB adalah UTC+7
  static DateTime _convertUtcToWib(DateTime utcDateTime) {
    return utcDateTime.add(const Duration(hours: 7));
  }
}
