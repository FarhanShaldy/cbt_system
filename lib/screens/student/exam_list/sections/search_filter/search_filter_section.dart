// ══════════════════════════════════════════════════════════════
// FILE   : search_filter_section.dart
// SECTION: Search & Filter
// Fungsi : TextField pencarian dan 2 FilterChip (subject/examType)
// State  : ExamListState via examListProvider
// Methods: updateSearchQuery(), updateSelectedSubject(), updateSelectedExamType()
// Note   : searchController diterima sebagai parameter (justified exception
//          rule 3): dibutuhkan untuk pre-fill TextField dan clear button
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exam_list_notifier.dart';
import 'subject_filter_dialog.dart';
import 'exam_type_filter_dialog.dart';

class SearchFilterSection extends ConsumerWidget {
  final TextEditingController searchController;

  const SearchFilterSection({super.key, required this.searchController});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examListProvider);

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
          // Search box
          TextField(
            controller: searchController,
            decoration: InputDecoration(
              hintText:
                  'Cari ujian berdasarkan nama, mata pelajaran, atau jenis ujian...',
              hintStyle: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              prefixIcon: Icon(
                Icons.search,
                color: Theme.of(context).colorScheme.primary,
              ),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => searchController.clear(),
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

          // Filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Subject filter
                Container(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Mata Pelajaran: ${state.selectedSubject}'),
                    selected: true,
                    onSelected: (_) => showSubjectFilterDialog(context, ref),
                    backgroundColor: AppTheme.grey100,
                    selectedColor:
                        AppTheme.primaryBlue.withValues(alpha: 0.2),
                    checkmarkColor: AppTheme.primaryBlue,
                  ),
                ),

                // Exam type filter
                Container(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Jenis Ujian: ${state.selectedExamType}'),
                    selected: true,
                    onSelected: (_) => showExamTypeFilterDialog(context, ref),
                    backgroundColor: AppTheme.grey100,
                    selectedColor:
                        AppTheme.primaryBlue.withValues(alpha: 0.2),
                    checkmarkColor: AppTheme.primaryBlue,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
