import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exams_notifier.dart';
import 'filter_dialogs/subject_filter_dialog.dart';
import 'filter_dialogs/class_filter_dialog.dart';
import 'filter_dialogs/status_filter_dialog.dart';

class SearchFilterSection extends ConsumerStatefulWidget {
  const SearchFilterSection({super.key});

  @override
  ConsumerState<SearchFilterSection> createState() => _SearchFilterSectionState();
}

class _SearchFilterSectionState extends ConsumerState<SearchFilterSection> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    ref.read(adminExamsProvider.notifier).updateSearch(_searchController.text);
  }

  void _showSubjectFilter() {
    showDialog(
      context: context,
      builder: (_) => const SubjectFilterDialog(),
    );
  }

  void _showClassFilter() {
    showDialog(
      context: context,
      builder: (_) => const ClassFilterDialog(),
    );
  }

  void _showStatusFilter() {
    showDialog(
      context: context,
      builder: (_) => const StatusFilterDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminExamsProvider);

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
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Cari ujian berdasarkan nama, mata pelajaran, atau kelas...',
              hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
              prefixIcon: Icon(Icons.search, color: Theme.of(context).colorScheme.primary),
              suffixIcon: state.searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Theme.of(context).colorScheme.outline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
            ),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Mata Pelajaran: ${state.selectedSubject}'),
                    selected: true,
                    onSelected: (_) => _showSubjectFilter(),
                    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                    selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                    checkmarkColor: Theme.of(context).colorScheme.primary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Kelas: ${state.selectedClass}'),
                    selected: true,
                    onSelected: (_) => _showClassFilter(),
                    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                    selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                    checkmarkColor: Theme.of(context).colorScheme.primary,
                  ),
                ),
                FilterChip(
                  label: Text('Status: ${state.selectedStatus}'),
                  selected: true,
                  onSelected: (_) => _showStatusFilter(),
                  backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                  selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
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
