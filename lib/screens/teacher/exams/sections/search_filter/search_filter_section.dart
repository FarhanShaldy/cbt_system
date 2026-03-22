// ══════════════════════════════════════════════════════════════
// FILE   : search_filter_section.dart
// SECTION: Search & Filter
// Fungsi : TextField pencarian + 4 FilterChip untuk filter ujian
// State  : ExamsState via examsProvider
// Methods: updateSearchQuery(), showXxxFilterDialog()
// Note   : searchController diterima sebagai parameter (UI state,
//          bukan business state) — pengecualian rule 3 yang justified
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exams_notifier.dart';
import 'subject_filter_dialog.dart';
import 'class_filter_dialog.dart';
import 'status_filter_dialog.dart';
import 'exam_type_filter_dialog.dart';

class SearchFilterSection extends ConsumerWidget {
  final TextEditingController searchController;

  const SearchFilterSection({
    super.key,
    required this.searchController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examsProvider);
    final notifier = ref.read(examsProvider.notifier);

    // Resolve status display name dari DB value
    final statusDisplayName = state.statuses
        .firstWhere(
          (s) => s['id'] == state.selectedStatus,
          orElse: () => {'name': state.selectedStatus},
        )['name']
        ?.toString() ?? state.selectedStatus;

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        boxShadow: [
          BoxShadow(
            color: AppTheme.grey500.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search TextField
          TextField(
            controller: searchController,
            onChanged: notifier.updateSearchQuery,
            decoration: InputDecoration(
              hintText:
                  'Cari ujian berdasarkan nama, mata pelajaran, kelas, atau jenis ujian...',
              hintStyle: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
              prefixIcon: Icon(Icons.search,
                  color: Theme.of(context).colorScheme.primary),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        searchController.clear();
                        notifier.updateSearchQuery('');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.grey300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.primaryBlue),
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainer,
            ),
          ),
          const SizedBox(height: 16),

          // Filter Chips (urutan: Subject → Class → ExamType → Status)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Subject filter
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Mata Pelajaran: ${state.selectedSubject}'),
                    selected: true,
                    onSelected: (_) =>
                        showSubjectFilterDialog(context, ref),
                    backgroundColor:
                        Theme.of(context).colorScheme.surfaceContainer,
                    selectedColor: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.2),
                    checkmarkColor:
                        Theme.of(context).colorScheme.primary,
                  ),
                ),
                // Class filter
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Kelas: ${state.selectedClass}'),
                    selected: true,
                    onSelected: (_) => showClassFilterDialog(context, ref),
                    backgroundColor:
                        Theme.of(context).colorScheme.surfaceContainer,
                    selectedColor: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.2),
                    checkmarkColor:
                        Theme.of(context).colorScheme.primary,
                  ),
                ),
                // ExamType filter
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label:
                        Text('Jenis Ujian: ${state.selectedExamType}'),
                    selected: true,
                    onSelected: (_) =>
                        showExamTypeFilterDialog(context, ref),
                    backgroundColor:
                        Theme.of(context).colorScheme.surfaceContainer,
                    selectedColor: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.2),
                    checkmarkColor:
                        Theme.of(context).colorScheme.primary,
                  ),
                ),
                // Status filter
                FilterChip(
                  label: Text('Status: $statusDisplayName'),
                  selected: true,
                  onSelected: (_) => showStatusFilterDialog(context, ref),
                  backgroundColor:
                      Theme.of(context).colorScheme.surfaceContainer,
                  selectedColor: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.2),
                  checkmarkColor: Theme.of(context).colorScheme.primary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
