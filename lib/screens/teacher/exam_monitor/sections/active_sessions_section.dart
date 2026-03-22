// ══════════════════════════════════════════════════════════════
// FILE   : active_sessions_section.dart
// SECTION: Tab Aktif
// Fungsi : Menampilkan list sesi yang sedang berjalan
// State  : ExamMonitorState via examMonitorProvider(examId)
// Methods: -
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_monitor_notifier.dart';
import 'session_cards/active_session_card.dart';

class ActiveSessionsSection extends ConsumerWidget {
  final String examId;
  const ActiveSessionsSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examMonitorProvider(examId));

    if (state.activeSessions.isEmpty) {
      return _buildEmptyState(context, 'Tidak ada siswa yang sedang mengerjakan ujian');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.activeSessions.length,
      itemBuilder: (_, index) => ActiveSessionCard(
        examId: examId,
        session: state.activeSessions[index],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.hourglass_empty, size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text(message,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
