// ══════════════════════════════════════════════════════════════
// FILE   : status_indicator_section.dart
// SECTION: Status Ujian
// Fungsi : Panel informasi status ujian saat ini (warna + ikon + deskripsi)
// State  : ExamEditState via adminExamEditProvider(examId)
// Helpers: _getStatusLabel, _getStatusDescription, _getStatusColor,
//          _getStatusBackgroundColor, _getStatusBorderColor, _getStatusIcon
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exam_edit_notifier.dart';

class StatusIndicatorSection extends ConsumerWidget {
  final String examId;
  const StatusIndicatorSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminExamEditProvider(examId));
    final status = state.selectedStatus;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Status Ujian',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _getStatusBackgroundColor(status, context),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: _getStatusBorderColor(status, context)),
              ),
              child: Row(
                children: [
                  Icon(_getStatusIcon(status),
                      color: _getStatusColor(status, context)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Status Saat Ini: ${_getStatusLabel(status)}',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                  color: _getStatusColor(status, context),
                                  fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getStatusDescription(status),
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getStatusLabel(String status) => switch (status) {
        'Draft' => 'Draft',
        'Scheduled' => 'Terjadwal',
        'Active' => 'Aktif',
        'Inactive' => 'Tidak Aktif',
        _ => status,
      };

  String _getStatusDescription(String status) => switch (status) {
        'Draft' =>
          'Ujian belum dipublikasikan. Siswa belum bisa melihat ujian ini.',
        'Scheduled' => 'Ujian akan aktif sesuai jadwal yang ditentukan.',
        'Active' => 'Ujian sedang aktif. Siswa dapat mengikuti ujian sekarang.',
        'Inactive' => 'Ujian tidak aktif. Siswa tidak dapat mengikuti ujian.',
        _ => '',
      };

  Color _getStatusColor(String status, BuildContext context) =>
      switch (status) {
        'Draft' => Colors.grey,
        'Scheduled' => Colors.blue,
        'Active' => Colors.green,
        'Inactive' => Colors.red,
        _ => Theme.of(context).colorScheme.onSurface,
      };

  Color _getStatusBackgroundColor(String status, BuildContext context) =>
      _getStatusColor(status, context).withValues(alpha: 0.08);

  Color _getStatusBorderColor(String status, BuildContext context) =>
      _getStatusColor(status, context).withValues(alpha: 0.3);

  IconData _getStatusIcon(String status) => switch (status) {
        'Draft' => Icons.edit_note,
        'Scheduled' => Icons.schedule,
        'Active' => Icons.play_circle_outline,
        'Inactive' => Icons.pause_circle_outline,
        _ => Icons.info_outline,
      };
}
