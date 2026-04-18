// ══════════════════════════════════════════════════════════════
// FILE   : teacher_assignment_screen.dart
// Route  : /admin/teacher-assignment
// Layout : ResponsiveLayoutWrapper — mobile card list, web sidebar
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import '../../../widgets/admin_bottom_navigation.dart';
import 'teacher_assignment_notifier.dart';
import 'sections/teacher_assignment_card.dart';
import 'sections/add_assignment_sheet.dart';

class TeacherAssignmentScreen extends ConsumerStatefulWidget {
  const TeacherAssignmentScreen({super.key});

  @override
  ConsumerState<TeacherAssignmentScreen> createState() =>
      _TeacherAssignmentScreenState();
}

class _TeacherAssignmentScreenState
    extends ConsumerState<TeacherAssignmentScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      ref
          .read(teacherAssignmentProvider.notifier)
          .updateSearch(_searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => const AddAssignmentSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = _TeacherAssignmentBody(searchController: _searchController);

    return ResponsiveLayoutWrapper(
      mobileChild: Scaffold(
        appBar: AppBar(
          title: const Text('Penugasan Guru'),
          backgroundColor: AppTheme.primaryBlue,
          foregroundColor: AppTheme.pureWhite,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
              onPressed: () =>
                  ref.read(teacherAssignmentProvider.notifier).loadData(),
            ),
          ],
        ),
        body: body,
        floatingActionButton: FloatingActionButton(
          onPressed: _showAddSheet,
          backgroundColor: AppTheme.materialGreen,
          child: const Icon(Icons.add, color: AppTheme.pureWhite),
        ),
        bottomNavigationBar: const AdminBottomNavigation(currentIndex: 4),
      ),
      webChild: Scaffold(
        appBar: AppBar(
          title: const Text('Penugasan Guru'),
          backgroundColor: AppTheme.primaryBlue,
          foregroundColor: AppTheme.pureWhite,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
              onPressed: () =>
                  ref.read(teacherAssignmentProvider.notifier).loadData(),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16, left: 8),
              child: ElevatedButton.icon(
                onPressed: _showAddSheet,
                icon: const Icon(Icons.add),
                label: const Text('Tambah Penugasan'),
              ),
            ),
          ],
        ),
        body: body,
      ),
    );
  }
}

class _TeacherAssignmentBody extends ConsumerWidget {
  final TextEditingController searchController;

  const _TeacherAssignmentBody({required this.searchController});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(teacherAssignmentProvider);
    final notifier = ref.read(teacherAssignmentProvider.notifier);
    final filteredGroups = state.filteredGroups;
    final hasActiveFilter = state.searchQuery.isNotEmpty ||
        state.filterClassId != null ||
        state.filterSubjectId != null;

    return Column(
      children: [
        // Filter section — always visible (seperti user management)
        Container(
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
              // Search bar nama guru
              TextField(
                controller: searchController,
                decoration: InputDecoration(
                  hintText: 'Cari nama guru...',
                  hintStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                  prefixIcon: Icon(Icons.search,
                      color: Theme.of(context).colorScheme.primary),
                  suffixIcon: state.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            searchController.clear();
                            notifier.updateSearch('');
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    borderSide: BorderSide(color: AppTheme.grey300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    borderSide: const BorderSide(color: AppTheme.primaryBlue),
                  ),
                  filled: true,
                  fillColor:
                      Theme.of(context).colorScheme.surfaceContainer,
                ),
                onChanged: notifier.updateSearch,
              ),
              const SizedBox(height: 12),
              // Dropdown kelas + mapel
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _FilterDropdown<String?>(
                    value: state.filterClassId,
                    hint: 'Semua Kelas',
                    items: [
                      const DropdownMenuItem<String?>(
                          value: null, child: Text('Semua Kelas')),
                      ...state.allClasses.map((c) => DropdownMenuItem<String?>(
                            value: (c['id'] as String?) ?? '',
                            child: Text(
                                '${c['grade_level'] ?? ''} ${(c['name'] as String?) ?? ''}'),
                          )),
                    ],
                    onChanged: notifier.setFilterClass,
                  ),
                  _FilterDropdown<String?>(
                    value: state.filterSubjectId,
                    hint: 'Semua Mapel',
                    items: [
                      const DropdownMenuItem<String?>(
                          value: null, child: Text('Semua Mapel')),
                      ...state.allSubjectsInAssignments
                          .map((s) => DropdownMenuItem<String?>(
                                value: (s['id'] as String?) ?? '',
                                child: Text((s['name'] as String?) ?? ''),
                              )),
                    ],
                    onChanged: notifier.setFilterSubject,
                  ),
                  if (hasActiveFilter)
                    TextButton.icon(
                      icon: const Icon(Icons.filter_alt_off, size: 16),
                      label: const Text('Reset'),
                      onPressed: () {
                        searchController.clear();
                        notifier.clearFilters();
                      },
                    ),
                ],
              ),
            ],
          ),
        ),

        // List
        Expanded(
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : filteredGroups.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.assignment_ind_outlined,
                            size: 64,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.4),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            hasActiveFilter
                                ? 'Tidak ada penugasan yang cocok dengan filter.'
                                : 'Belum ada penugasan guru.',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(AppTheme.spacingMd),
                      itemCount: filteredGroups.length,
                      itemBuilder: (_, i) => Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppTheme.spacingMd),
                        child: TeacherAssignmentCard(
                            teacherGroup: filteredGroups[i]),
                      ),
                    ),
        ),
      ],
    );
  }
}

/// Dropdown filter berukuran compact dengan border — konsisten di seluruh filter bar
class _FilterDropdown<T> extends StatelessWidget {
  final T value;
  final String hint;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _FilterDropdown({
    required this.value,
    required this.hint,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.grey300),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          hint: Text(hint,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
          items: items,
          onChanged: onChanged,
          isDense: true,
        ),
      ),
    );
  }
}
