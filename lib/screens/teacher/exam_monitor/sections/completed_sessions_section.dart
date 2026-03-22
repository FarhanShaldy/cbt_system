// ══════════════════════════════════════════════════════════════
// FILE   : completed_sessions_section.dart
// SECTION: Tab Selesai
// Fungsi : Menampilkan list sesi yang sudah selesai
// State  : ExamMonitorState via examMonitorProvider(examId)
// Methods: -
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_monitor_notifier.dart';
import 'empty_state_widget.dart';
import 'session_cards/completed_session_card.dart';

class CompletedSessionsSection extends ConsumerWidget {
  final String examId;
  const CompletedSessionsSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examMonitorProvider(examId));

    if (state.completedSessions.isEmpty) {
      return const EmptyStateWidget(message: 'Belum ada siswa yang selesai mengerjakan');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.completedSessions.length,
      itemBuilder: (_, index) => CompletedSessionCard(
        examId: examId,
        session: state.completedSessions[index],
      ),
    );
  }
}
