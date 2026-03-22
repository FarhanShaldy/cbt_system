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
import 'empty_state_widget.dart';
import 'session_cards/active_session_card.dart';
import 'session_cards/completed_session_card.dart';

class AllSessionsSection extends ConsumerWidget {
  final String examId;
  const AllSessionsSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examMonitorProvider(examId));

    // Gunakan activeSessions IDs untuk determine card type — hindari duplikasi magic string
    final activeIds = state.activeSessions.map((s) => s['id']).toSet();

    if (state.allSessions.isEmpty) {
      return const EmptyStateWidget(message: 'Belum ada sesi ujian');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.allSessions.length,
      itemBuilder: (_, index) {
        final session = state.allSessions[index];
        if (activeIds.contains(session['id'])) {
          return ActiveSessionCard(examId: examId, session: session);
        }
        return CompletedSessionCard(examId: examId, session: session);
      },
    );
  }
}
