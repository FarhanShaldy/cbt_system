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

class TeacherAssignmentScreen extends ConsumerWidget {
  const TeacherAssignmentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(teacherAssignmentProvider);
    final body = _TeacherAssignmentBody(state: state);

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
          onPressed: () => showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (_) => const AddAssignmentSheet(),
          ),
          backgroundColor: AppTheme.materialGreen,
          child: const Icon(Icons.add, color: AppTheme.pureWhite),
        ),
        bottomNavigationBar: const AdminBottomNavigation(currentIndex: 2),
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
                onPressed: () => showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => const AddAssignmentSheet(),
                ),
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

class _TeacherAssignmentBody extends ConsumerStatefulWidget {
  final TeacherAssignmentState state;

  const _TeacherAssignmentBody({required this.state});

  @override
  ConsumerState<_TeacherAssignmentBody> createState() =>
      _TeacherAssignmentBodyState();
}

class _TeacherAssignmentBodyState
    extends ConsumerState<_TeacherAssignmentBody> {
  bool _filtersExpanded = false;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final notifier = ref.read(teacherAssignmentProvider.notifier);
    final filteredGroups = state.filteredGroups;
    final isDesktop = MediaQuery.of(context).size.width >= 768;

    return Column(
      children: [
        // Filter bar
        if (isDesktop)
          _buildFilterRow(context, state, notifier)
        else
          ExpansionTile(
            title: const Text('Filter'),
            initiallyExpanded: _filtersExpanded,
            onExpansionChanged: (v) =>
                setState(() => _filtersExpanded = v),
            children: [_buildFilterRow(context, state, notifier)],
          ),

        // List
        Expanded(
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : filteredGroups.isEmpty
                  ? const Center(
                      child: Text('Belum ada penugasan guru.'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredGroups.length,
                      itemBuilder: (_, i) => TeacherAssignmentCard(
                          teacherGroup: filteredGroups[i]),
                    ),
        ),
      ],
    );
  }

  Widget _buildFilterRow(BuildContext context, TeacherAssignmentState state,
      TeacherAssignmentNotifier notifier) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          // Filter Guru
          DropdownButton<String?>(
            value: state.filterTeacherId,
            hint: const Text('Semua Guru'),
            items: [
              const DropdownMenuItem<String?>(
                  value: null, child: Text('Semua Guru')),
              ...state.allTeachers.map((t) => DropdownMenuItem<String?>(
                    value: (t['id'] as String?) ?? '',
                    child: Text((t['full_name'] as String?) ?? '(tanpa nama)'),
                  )),
            ],
            onChanged: notifier.setFilterTeacher,
          ),
          // Filter Kelas
          DropdownButton<String?>(
            value: state.filterClassId,
            hint: const Text('Semua Kelas'),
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
          // Filter Mapel
          DropdownButton<String?>(
            value: state.filterSubjectId,
            hint: const Text('Semua Mapel'),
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
          if (state.filterTeacherId != null ||
              state.filterClassId != null ||
              state.filterSubjectId != null)
            TextButton(
              onPressed: notifier.clearFilters,
              child: const Text('Reset Filter'),
            ),
        ],
      ),
    );
  }
}
