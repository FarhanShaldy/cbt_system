// ══════════════════════════════════════════════════════════════
// FILE   : results_list_section.dart
// SECTION: Results List
// Fungsi : ListView hasil ujian siswa
// State  : StudentResultsState via studentResultsProvider
// Methods: (read-only)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../student_results_notifier.dart';
import 'result_card.dart';

class ResultsListSection extends ConsumerWidget {
  const ResultsListSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(studentResultsProvider);

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.results.length,
      itemBuilder: (context, index) {
        return ResultCard(result: state.results[index]);
      },
    );
  }
}
