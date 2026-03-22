// ══════════════════════════════════════════════════════════════
// FILE   : all_sessions_section.dart
// SECTION: Tab Semua
// Fungsi : Menampilkan semua sesi (aktif + selesai) dalam satu list
// State  : ExamMonitorState via examMonitorProvider(examId)
// Methods: -
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_monitor_notifier.dart';
import 'session_cards/active_session_card.dart';
import 'session_cards/completed_session_card.dart';

class AllSessionsSection extends ConsumerWidget {
  final String examId;
  const AllSessionsSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examMonitorProvider(examId));

    if (state.allSessions.isEmpty) {
      return _buildEmptyState(context, 'Belum ada sesi ujian');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.allSessions.length,
      itemBuilder: (_, index) {
        final session = state.allSessions[index];
        if (session['status'] == 'In Progress') {
          return ActiveSessionCard(examId: examId, session: session);
        }
        return CompletedSessionCard(examId: examId, session: session);
      },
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
