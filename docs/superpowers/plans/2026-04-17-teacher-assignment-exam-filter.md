# Teacher Assignment + Exam Filtering Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

> **Prerequisite:** Plan A (2026-04-17-jurusan-paket-mapel.md) must be fully executed first. This plan depends on `jurusan_id` existing on `classes` and `jurusan_subjects` table existing.

**Goal:** Layar admin untuk mengelola penugasan guru (teacher_courses), dan filter dropdown di exam creation/edit berdasarkan penugasan guru tersebut.

**Architecture:** `teacher_courses` table already exists with `(teacher_id, class_id, subject_id)` UNIQUE. New admin service + notifier + responsive screen for assignment management. `TeacherExamService.getFilterOptions()` updated to filter by teacher's assignments + return `classes_by_subject` map for cascading dropdowns. Exam creation and edit UI updated with cascading subject→class dropdowns.

**Tech Stack:** Flutter + Riverpod (StateNotifier) + Supabase + go_router, ResponsiveLayoutWrapper (breakpoint 768px), AdminBottomNavigation (5 items), AppSidebar

---

## File Map

**Create:**
- `lib/services/admin/admin_teacher_assignment_service.dart` — fetch + add + remove assignments
- `lib/screens/admin/teacher_assignment/teacher_assignment_notifier.dart` — StateNotifier + provider
- `lib/screens/admin/teacher_assignment/teacher_assignment_screen.dart` — responsive screen grouped by teacher
- `lib/screens/admin/teacher_assignment/sections/teacher_assignment_card.dart` — card per guru
- `lib/screens/admin/teacher_assignment/sections/add_assignment_sheet.dart` — bottom sheet tambah penugasan
- `lib/screens/admin/teacher_assignment/sections/edit_assignment_sheet.dart` — bottom sheet edit per guru

**Modify:**
- `lib/services/teacher/teacher_exam_service.dart` — `getFilterOptions()` filter by teacher_courses + `classes_by_subject`
- `lib/screens/teacher/exam_creation/exam_creation_notifier.dart` — tambah `classesBySubject` map + `filteredClasses` state
- `lib/screens/teacher/exam_creation/sections/config_section.dart` — cascading dropdown subject→class + empty assignment warning
- `lib/screens/teacher/exam_edit/exam_edit_notifier.dart` — sama dengan exam_creation_notifier + out-of-assignment warning state
- `lib/screens/teacher/exam_edit/sections/config_section.dart` (atau equivalent) — cascading dropdown + ⚠ label
- `lib/app_router.dart` — tambah route `/admin/teacher-assignment`
- `lib/widgets/app_sidebar.dart` — tambah item Penugasan Guru di admin menu

---

### Task 1: AdminTeacherAssignmentService

**Files:**
- Create: `lib/services/admin/admin_teacher_assignment_service.dart`

- [ ] **Step 1: Tulis service**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : admin_teacher_assignment_service.dart
// DOMAIN : Admin — manajemen penugasan guru (teacher_courses)
// Methods: getTeacherAssignments, getTeachersForDropdown,
//          getClassesForDropdown, getSubjectsForClass,
//          addAssignments, removeAssignment
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminTeacherAssignmentService {
  static final _supabase = Supabase.instance.client;

  // Fetch semua teacher_courses JOIN users, classes, subjects
  // Return: List of raw rows (dikelompokkan di notifier)
  static Future<List<Map<String, dynamic>>> getTeacherAssignments() async {
    debugPrint('[AdminTeacherAssignmentService] getTeacherAssignments');
    final result = await _supabase
        .from('teacher_courses')
        .select('''
          id,
          teacher_id,
          class_id,
          subject_id,
          users!teacher_id(id, full_name, email),
          classes(id, name, grade_level, jurusan_id, jurusan:jurusan_id(name)),
          subjects(id, name)
        ''')
        .order('teacher_id');
    return List<Map<String, dynamic>>.from(result);
  }

  // Fetch users dengan role Teacher untuk dropdown
  static Future<List<Map<String, dynamic>>> getTeachersForDropdown() async {
    final result = await _supabase
        .from('users')
        .select('id, full_name, email')
        .eq('role', 'Teacher')
        .order('full_name');
    return List<Map<String, dynamic>>.from(result);
  }

  // Fetch semua kelas beserta jurusan untuk dropdown
  static Future<List<Map<String, dynamic>>> getClassesForDropdown() async {
    final result = await _supabase
        .from('classes')
        .select('id, name, grade_level, jurusan_id, jurusan:jurusan_id(name)')
        .order('grade_level, name');
    return List<Map<String, dynamic>>.from(result);
  }

  // Fetch subjects berdasarkan jurusan kelas:
  // - Jika kelas punya jurusan → fetch subjects IN jurusan_subjects WHERE jurusan_id = X
  // - Jika kelas tidak punya jurusan → fetch semua subjects
  static Future<List<Map<String, dynamic>>> getSubjectsForClass(
      String classId) async {
    // Ambil jurusan_id kelas
    final cls = await _supabase
        .from('classes')
        .select('jurusan_id')
        .eq('id', classId)
        .single();

    final jurusanId = cls['jurusan_id'] as String?;

    if (jurusanId != null) {
      // Fetch subjects yang ada di paket jurusan ini
      final rows = await _supabase
          .from('jurusan_subjects')
          .select('subjects(id, name)')
          .eq('jurusan_id', jurusanId);
      return (rows as List)
          .map((r) => r['subjects'] as Map<String, dynamic>)
          .toList();
    } else {
      // Kelas tanpa jurusan → semua subjects
      final result = await _supabase
          .from('subjects')
          .select('id, name')
          .order('name');
      return List<Map<String, dynamic>>.from(result);
    }
  }

  // Batch insert penugasan — skip duplikat via ON CONFLICT DO NOTHING
  static Future<void> addAssignments({
    required String teacherId,
    required String classId,
    required List<String> subjectIds,
  }) async {
    debugPrint('[AdminTeacherAssignmentService] addAssignments: $teacherId + $classId');
    await _supabase.from('teacher_courses').upsert(
      subjectIds
          .map((subjectId) => {
                'teacher_id': teacherId,
                'class_id': classId,
                'subject_id': subjectId,
              })
          .toList(),
      onConflict: 'teacher_id,class_id,subject_id',
      ignoreDuplicates: true,
    );
  }

  // Hapus satu penugasan
  static Future<void> removeAssignment({
    required String teacherId,
    required String classId,
    required String subjectId,
  }) async {
    debugPrint('[AdminTeacherAssignmentService] removeAssignment');
    await _supabase
        .from('teacher_courses')
        .delete()
        .eq('teacher_id', teacherId)
        .eq('class_id', classId)
        .eq('subject_id', subjectId);
  }
}
```

- [ ] **Step 2: Verifikasi kompilasi**

```bash
flutter analyze lib/services/admin/admin_teacher_assignment_service.dart
```
Expected: No errors.

- [ ] **Step 3: Commit**

```bash
git add lib/services/admin/admin_teacher_assignment_service.dart
git commit -m "feat: add AdminTeacherAssignmentService with CRUD operations"
```

---

### Task 2: TeacherAssignmentNotifier

**Files:**
- Create: `lib/screens/admin/teacher_assignment/teacher_assignment_notifier.dart`

- [ ] **Step 1: Tulis notifier**

Data dikelompokkan per guru di notifier (bukan di service) agar service tetap sederhana.

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : teacher_assignment_notifier.dart
// Fungsi : State management untuk TeacherAssignmentScreen
// Provider: teacherAssignmentProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/admin/admin_teacher_assignment_service.dart';

class TeacherAssignmentState {
  // Grouped: teacher_id → { teacher data, assignments: [...] }
  final List<Map<String, dynamic>> groupedAssignments;
  final List<Map<String, dynamic>> allTeachers;
  final List<Map<String, dynamic>> allClasses;
  // Filter state
  final String? filterTeacherId;
  final String? filterClassId;
  final String? filterSubjectId;
  final bool isLoading;

  const TeacherAssignmentState({
    this.groupedAssignments = const [],
    this.allTeachers = const [],
    this.allClasses = const [],
    this.filterTeacherId,
    this.filterClassId,
    this.filterSubjectId,
    this.isLoading = false,
  });

  // Filtered view berdasarkan aktif filter
  List<Map<String, dynamic>> get filteredGroups {
    if (filterTeacherId == null && filterClassId == null && filterSubjectId == null) {
      return groupedAssignments;
    }
    return groupedAssignments.where((group) {
      if (filterTeacherId != null && group['teacher_id'] != filterTeacherId) {
        return false;
      }
      final assignments = group['assignments'] as List<Map<String, dynamic>>;
      return assignments.any((a) {
        if (filterClassId != null && a['class_id'] != filterClassId) return false;
        if (filterSubjectId != null && a['subject_id'] != filterSubjectId) return false;
        return true;
      });
    }).toList();
  }

  // Unique subjects across all assignments (untuk filter dropdown)
  List<Map<String, dynamic>> get allSubjectsInAssignments {
    final seen = <String>{};
    final result = <Map<String, dynamic>>[];
    for (final group in groupedAssignments) {
      for (final a in (group['assignments'] as List<Map<String, dynamic>>)) {
        final id = a['subject_id'] as String;
        if (seen.add(id)) {
          result.add(a['subjects'] as Map<String, dynamic>);
        }
      }
    }
    return result;
  }

  TeacherAssignmentState copyWith({
    List<Map<String, dynamic>>? groupedAssignments,
    List<Map<String, dynamic>>? allTeachers,
    List<Map<String, dynamic>>? allClasses,
    Object? filterTeacherId = _keep,
    Object? filterClassId = _keep,
    Object? filterSubjectId = _keep,
    bool? isLoading,
  }) {
    return TeacherAssignmentState(
      groupedAssignments: groupedAssignments ?? this.groupedAssignments,
      allTeachers: allTeachers ?? this.allTeachers,
      allClasses: allClasses ?? this.allClasses,
      filterTeacherId: filterTeacherId == _keep
          ? this.filterTeacherId
          : filterTeacherId as String?,
      filterClassId: filterClassId == _keep
          ? this.filterClassId
          : filterClassId as String?,
      filterSubjectId: filterSubjectId == _keep
          ? this.filterSubjectId
          : filterSubjectId as String?,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  static const Object _keep = Object();
}

class TeacherAssignmentNotifier
    extends StateNotifier<TeacherAssignmentState> {
  final Ref _ref;

  TeacherAssignmentNotifier(this._ref)
      : super(const TeacherAssignmentState()) {
    loadData();
  }

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true);
    try {
      final results = await Future.wait([
        AdminTeacherAssignmentService.getTeacherAssignments(),
        AdminTeacherAssignmentService.getTeachersForDropdown(),
        AdminTeacherAssignmentService.getClassesForDropdown(),
      ]);
      state = state.copyWith(
        groupedAssignments: _group(results[0]),
        allTeachers: results[1],
        allClasses: results[2],
        isLoading: false,
      );
    } catch (e, st) {
      debugPrint('[TeacherAssignment] ERROR loadData: $e\n$st');
      state = state.copyWith(isLoading: false);
      _ref
          .read(notificationProvider.notifier)
          .showError('Gagal memuat data penugasan: $e');
    }
  }

  // Group flat rows by teacher_id
  List<Map<String, dynamic>> _group(List<Map<String, dynamic>> rows) {
    final map = <String, Map<String, dynamic>>{};
    for (final row in rows) {
      final teacherId = row['teacher_id'] as String;
      if (!map.containsKey(teacherId)) {
        map[teacherId] = {
          'teacher_id': teacherId,
          'teacher': row['users'] as Map<String, dynamic>,
          'assignments': <Map<String, dynamic>>[],
        };
      }
      (map[teacherId]!['assignments'] as List<Map<String, dynamic>>).add({
        'id': row['id'],
        'class_id': row['class_id'],
        'subject_id': row['subject_id'],
        'classes': row['classes'],
        'subjects': row['subjects'],
      });
    }
    return map.values.toList()
      ..sort((a, b) {
        final nameA =
            (a['teacher'] as Map)['full_name'] as String? ?? '';
        final nameB =
            (b['teacher'] as Map)['full_name'] as String? ?? '';
        return nameA.compareTo(nameB);
      });
  }

  Future<List<Map<String, dynamic>>> getSubjectsForClass(
      String classId) async {
    return AdminTeacherAssignmentService.getSubjectsForClass(classId);
  }

  Future<bool> addAssignments({
    required String teacherId,
    required String classId,
    required List<String> subjectIds,
  }) async {
    try {
      await AdminTeacherAssignmentService.addAssignments(
        teacherId: teacherId,
        classId: classId,
        subjectIds: subjectIds,
      );
      _ref
          .read(notificationProvider.notifier)
          .showSuccess('Penugasan berhasil ditambahkan');
      await loadData();
      return true;
    } catch (e, st) {
      debugPrint('[TeacherAssignment] ERROR addAssignments: $e\n$st');
      _ref
          .read(notificationProvider.notifier)
          .showError('Gagal menambahkan penugasan: $e');
      return false;
    }
  }

  Future<bool> removeAssignment({
    required String teacherId,
    required String classId,
    required String subjectId,
  }) async {
    try {
      await AdminTeacherAssignmentService.removeAssignment(
        teacherId: teacherId,
        classId: classId,
        subjectId: subjectId,
      );
      _ref
          .read(notificationProvider.notifier)
          .showSuccess('Penugasan berhasil dihapus');
      await loadData();
      return true;
    } catch (e, st) {
      debugPrint('[TeacherAssignment] ERROR removeAssignment: $e\n$st');
      _ref
          .read(notificationProvider.notifier)
          .showError('Gagal menghapus penugasan: $e');
      return false;
    }
  }

  void setFilterTeacher(String? teacherId) =>
      state = state.copyWith(filterTeacherId: teacherId);
  void setFilterClass(String? classId) =>
      state = state.copyWith(filterClassId: classId);
  void setFilterSubject(String? subjectId) =>
      state = state.copyWith(filterSubjectId: subjectId);
  void clearFilters() => state = state.copyWith(
        filterTeacherId: null,
        filterClassId: null,
        filterSubjectId: null,
      );
}

final teacherAssignmentProvider = StateNotifierProvider
    .autoDispose<TeacherAssignmentNotifier, TeacherAssignmentState>(
  (ref) => TeacherAssignmentNotifier(ref),
);
```

- [ ] **Step 2: Verifikasi kompilasi**

```bash
flutter analyze lib/screens/admin/teacher_assignment/teacher_assignment_notifier.dart
```
Expected: No errors.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/admin/teacher_assignment/teacher_assignment_notifier.dart
git commit -m "feat: add TeacherAssignmentNotifier with grouping, filtering, CRUD"
```

---

### Task 3: Add/Edit Assignment Bottom Sheets

**Files:**
- Create: `lib/screens/admin/teacher_assignment/sections/add_assignment_sheet.dart`
- Create: `lib/screens/admin/teacher_assignment/sections/edit_assignment_sheet.dart`

- [ ] **Step 1: Tulis AddAssignmentSheet**

Bottom sheet step-by-step: pilih guru → pilih kelas → pilih subjects.

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : add_assignment_sheet.dart
// Fungsi : Bottom sheet tambah penugasan baru
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../teacher_assignment_notifier.dart';

class AddAssignmentSheet extends ConsumerStatefulWidget {
  // preFilledTeacherId: set ketika dibuka dari tombol "Tambah" di edit sheet
  final String? preFilledTeacherId;

  const AddAssignmentSheet({super.key, this.preFilledTeacherId});

  @override
  ConsumerState<AddAssignmentSheet> createState() =>
      _AddAssignmentSheetState();
}

class _AddAssignmentSheetState extends ConsumerState<AddAssignmentSheet> {
  String? _selectedTeacherId;
  String? _selectedClassId;
  List<Map<String, dynamic>> _availableSubjects = [];
  Set<String> _selectedSubjectIds = {};
  bool _loadingSubjects = false;

  @override
  void initState() {
    super.initState();
    if (widget.preFilledTeacherId != null) {
      _selectedTeacherId = widget.preFilledTeacherId;
    }
  }

  Future<void> _onClassChanged(String? classId) async {
    setState(() {
      _selectedClassId = classId;
      _availableSubjects = [];
      _selectedSubjectIds = {};
      _loadingSubjects = classId != null;
    });
    if (classId == null) return;

    final subjects = await ref
        .read(teacherAssignmentProvider.notifier)
        .getSubjectsForClass(classId);
    if (mounted) {
      setState(() {
        _availableSubjects = subjects;
        _loadingSubjects = false;
      });
    }
  }

  Future<void> _submit() async {
    if (_selectedTeacherId == null ||
        _selectedClassId == null ||
        _selectedSubjectIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Pilih guru, kelas, dan minimal 1 mata pelajaran'),
        ),
      );
      return;
    }

    final success = await ref
        .read(teacherAssignmentProvider.notifier)
        .addAssignments(
          teacherId: _selectedTeacherId!,
          classId: _selectedClassId!,
          subjectIds: _selectedSubjectIds.toList(),
        );

    if (success && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(teacherAssignmentProvider);

    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tambah Penugasan',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),

            // 1. Pilih Guru
            DropdownButtonFormField<String>(
              value: _selectedTeacherId,
              decoration: const InputDecoration(
                labelText: 'Pilih Guru *',
                border: OutlineInputBorder(),
              ),
              items: state.allTeachers
                  .map((t) => DropdownMenuItem<String>(
                        value: t['id'] as String,
                        child: Text(t['full_name'] as String),
                      ))
                  .toList(),
              onChanged: widget.preFilledTeacherId != null
                  ? null // locked jika pre-filled
                  : (v) => setState(() {
                        _selectedTeacherId = v;
                        _selectedClassId = null;
                        _availableSubjects = [];
                        _selectedSubjectIds = {};
                      }),
            ),
            const SizedBox(height: 16),

            // 2. Pilih Kelas
            DropdownButtonFormField<String>(
              value: _selectedClassId,
              decoration: const InputDecoration(
                labelText: 'Pilih Kelas *',
                border: OutlineInputBorder(),
              ),
              items: state.allClasses
                  .map((c) => DropdownMenuItem<String>(
                        value: c['id'] as String,
                        child: Row(
                          children: [
                            Text(
                                '${c['grade_level']} ${c['name']}'),
                            if (c['jurusan'] != null) ...[
                              const SizedBox(width: 8),
                              Chip(
                                label: Text(
                                    c['jurusan']['name'] as String,
                                    style: const TextStyle(
                                        fontSize: 10)),
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                            ],
                          ],
                        ),
                      ))
                  .toList(),
              onChanged: _selectedTeacherId == null
                  ? null
                  : _onClassChanged,
            ),
            const SizedBox(height: 16),

            // 3. Pilih Mata Pelajaran (multi-select)
            Text('Mata Pelajaran *',
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            if (_loadingSubjects)
              const Center(
                  child: Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(),
              ))
            else if (_selectedClassId == null)
              Text('Pilih kelas terlebih dahulu',
                  style: Theme.of(context).textTheme.bodySmall)
            else if (_availableSubjects.isEmpty)
              Text('Tidak ada mata pelajaran tersedia',
                  style: Theme.of(context).textTheme.bodySmall)
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _availableSubjects.length,
                  itemBuilder: (_, i) {
                    final s = _availableSubjects[i];
                    final id = s['id'] as String;
                    return CheckboxListTile(
                      dense: true,
                      title: Text(s['name'] as String),
                      value: _selectedSubjectIds.contains(id),
                      onChanged: (checked) => setState(() {
                        if (checked == true) {
                          _selectedSubjectIds.add(id);
                        } else {
                          _selectedSubjectIds.remove(id);
                        }
                      }),
                    );
                  },
                ),
              ),

            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submit,
                child: const Text('Tambah Penugasan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Tulis EditAssignmentSheet**

Bottom sheet untuk edit assignment guru tertentu: list chips yang bisa dihapus + tombol Tambah.

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : edit_assignment_sheet.dart
// Fungsi : Bottom sheet edit assignment per guru
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../teacher_assignment_notifier.dart';
import 'add_assignment_sheet.dart';

class EditAssignmentSheet extends ConsumerWidget {
  final Map<String, dynamic> teacherGroup;

  const EditAssignmentSheet({super.key, required this.teacherGroup});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teacherName =
        (teacherGroup['teacher'] as Map)['full_name'] as String? ??
            'Guru';
    final teacherId = teacherGroup['teacher_id'] as String;
    final assignments = teacherGroup['assignments'] as List<Map<String, dynamic>>;

    // Group assignments by subject for display
    final bySubject = <String, List<Map<String, dynamic>>>{};
    for (final a in assignments) {
      final subjectId = a['subject_id'] as String;
      bySubject.putIfAbsent(subjectId, () => []).add(a);
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Penugasan: $teacherName',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (assignments.isEmpty)
              const Text('Belum ada penugasan untuk guru ini.')
            else
              ...bySubject.entries.map((entry) {
                final subjectName = (bySubject[entry.key]!.first['subjects']
                        as Map)['name'] as String? ??
                    '';
                final classes = entry.value;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(subjectName,
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: classes
                          .map((a) => Chip(
                                label: Text(
                                  '${(a['classes'] as Map)['name']}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                deleteIcon:
                                    const Icon(Icons.close, size: 14),
                                onDeleted: () async {
                                  final confirmed =
                                      await showDialog<bool>(
                                    context: context,
                                    builder: (_) => AlertDialog(
                                      title: const Text(
                                          'Hapus Penugasan'),
                                      content: Text(
                                          'Hapus "$subjectName — ${(a['classes'] as Map)['name']}" dari penugasan $teacherName?'),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(
                                                  context, false),
                                          child: const Text('Batal'),
                                        ),
                                        ElevatedButton(
                                          style: ElevatedButton
                                              .styleFrom(
                                            backgroundColor:
                                                AppTheme.materialRed,
                                            foregroundColor:
                                                AppTheme.pureWhite,
                                          ),
                                          onPressed: () =>
                                              Navigator.pop(
                                                  context, true),
                                          child: const Text('Hapus'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirmed == true &&
                                      context.mounted) {
                                    await ref
                                        .read(teacherAssignmentProvider
                                            .notifier)
                                        .removeAssignment(
                                          teacherId: teacherId,
                                          classId:
                                              a['class_id'] as String,
                                          subjectId:
                                              a['subject_id'] as String,
                                        );
                                    if (context.mounted) {
                                      Navigator.of(context).pop();
                                    }
                                  }
                                },
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                  ],
                );
              }),
            const Divider(),
            TextButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Tambah Penugasan'),
              onPressed: () {
                Navigator.of(context).pop();
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => AddAssignmentSheet(
                    preFilledTeacherId: teacherId,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: Verifikasi kompilasi**

```bash
flutter analyze lib/screens/admin/teacher_assignment/sections/
```
Expected: No errors.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/admin/teacher_assignment/sections/
git commit -m "feat: add AddAssignmentSheet + EditAssignmentSheet"
```

---

### Task 4: TeacherAssignmentCard + TeacherAssignmentScreen

**Files:**
- Create: `lib/screens/admin/teacher_assignment/sections/teacher_assignment_card.dart`
- Create: `lib/screens/admin/teacher_assignment/teacher_assignment_screen.dart`

- [ ] **Step 1: Tulis TeacherAssignmentCard**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : teacher_assignment_card.dart
// Fungsi : Card untuk satu guru dengan daftar penugasannya
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../teacher_assignment_notifier.dart';
import 'edit_assignment_sheet.dart';

class TeacherAssignmentCard extends ConsumerWidget {
  final Map<String, dynamic> teacherGroup;

  const TeacherAssignmentCard({super.key, required this.teacherGroup});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teacher = teacherGroup['teacher'] as Map<String, dynamic>;
    final teacherName = teacher['full_name'] as String? ?? 'Guru';
    final assignments =
        teacherGroup['assignments'] as List<Map<String, dynamic>>;

    // Group assignments by subject_id for display
    final bySubject = <String, Map<String, dynamic>>{};
    final classesBySubject = <String, List<String>>{};
    for (final a in assignments) {
      final subjectId = a['subject_id'] as String;
      if (!bySubject.containsKey(subjectId)) {
        bySubject[subjectId] = a['subjects'] as Map<String, dynamic>;
        classesBySubject[subjectId] = [];
      }
      classesBySubject[subjectId]!
          .add((a['classes'] as Map)['name'] as String? ?? '');
    }

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                    child: Icon(Icons.person_outline)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    teacherName,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => EditAssignmentSheet(
                        teacherGroup: teacherGroup),
                  ),
                  child: const Text('Edit'),
                ),
              ],
            ),
            if (assignments.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Belum ada penugasan',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(fontStyle: FontStyle.italic),
                ),
              )
            else ...[
              const SizedBox(height: 12),
              ...bySubject.entries.map((entry) {
                final subjectName =
                    entry.value['name'] as String? ?? '';
                final classNames =
                    classesBySubject[entry.key] ?? [];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(subjectName,
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: classNames
                            .map((name) => Chip(
                                  label: Text(name,
                                      style: const TextStyle(
                                          fontSize: 11)),
                                  visualDensity:
                                      VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize
                                          .shrinkWrap,
                                ))
                            .toList(),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Tulis TeacherAssignmentScreen**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : teacher_assignment_screen.dart
// Route  : /admin/teacher-assignment
// Layout : ResponsiveLayoutWrapper — mobile card list, web sidebar
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        appBar: AppBar(title: const Text('Penugasan Guru')),
        body: body,
        floatingActionButton: FloatingActionButton(
          onPressed: () => showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (_) => const AddAssignmentSheet(),
          ),
          child: const Icon(Icons.add),
        ),
        bottomNavigationBar: const AdminBottomNavigation(currentIndex: 2),
      ),
      webChild: Scaffold(
        appBar: AppBar(
          title: const Text('Penugasan Guru'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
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
                    value: t['id'] as String,
                    child: Text(t['full_name'] as String),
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
                    value: c['id'] as String,
                    child: Text(
                        '${c['grade_level']} ${c['name']}'),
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
                        value: s['id'] as String,
                        child: Text(s['name'] as String),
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
```

- [ ] **Step 3: Verifikasi kompilasi**

```bash
flutter analyze lib/screens/admin/teacher_assignment/
```
Expected: No errors.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/admin/teacher_assignment/
git commit -m "feat: add TeacherAssignmentScreen with responsive layout + filter bar"
```

---

### Task 5: Routes + Navigation (Teacher Assignment)

**Files:**
- Modify: `lib/app_router.dart`
- Modify: `lib/widgets/app_sidebar.dart`

- [ ] **Step 1: Baca files**

Baca `lib/app_router.dart` dan `lib/widgets/app_sidebar.dart`.

- [ ] **Step 2: Tambah route `/admin/teacher-assignment`**

Tambah import:
```dart
import 'screens/admin/teacher_assignment/teacher_assignment_screen.dart';
```

Di dalam admin routes section, setelah route `jurusan`:
```dart
GoRoute(
  path: 'teacher-assignment',
  name: 'admin_teacher_assignment',
  builder: (context, state) => const TeacherAssignmentScreen(),
),
```

- [ ] **Step 3: Tambah item sidebar**

Di `case UserRole.admin:`, setelah item `Jurusan`:
```dart
_SidebarMenuItem(
  icon: Icons.assignment_ind_outlined,
  label: 'Penugasan Guru',
  route: '/admin/teacher-assignment',
),
```

- [ ] **Step 4: Verifikasi kompilasi**

```bash
flutter analyze lib/app_router.dart lib/widgets/app_sidebar.dart
```
Expected: No errors.

- [ ] **Step 5: Commit**

```bash
git add lib/app_router.dart lib/widgets/app_sidebar.dart
git commit -m "feat: add /admin/teacher-assignment route + sidebar item"
```

---

### Task 6: Update TeacherExamService.getFilterOptions()

**Files:**
- Modify: `lib/services/teacher/teacher_exam_service.dart`

- [ ] **Step 1: Baca file**

Baca `lib/services/teacher/teacher_exam_service.dart` untuk memastikan versi terkini.

- [ ] **Step 2: Ubah `getFilterOptions()` — filter by teacher_courses + classes_by_subject**

Ganti implementasi `getFilterOptions()` yang saat ini fetch semua subjects + semua classes menjadi:

```dart
  // Fetch dropdown options — hanya mapel dan kelas sesuai penugasan guru ini
  // Return: subjects, classes, exam_types, classes_by_subject (map untuk cascading)
  static Future<Map<String, dynamic>> getFilterOptions() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      // Fetch teacher_courses untuk guru ini
      final courseRows = await _supabase
          .from('teacher_courses')
          .select('subject_id, class_id, subjects(id, name), classes(id, name, grade_level)')
          .eq('teacher_id', userId);

      // Fetch exam_types (tidak berubah)
      final examTypesRaw = await _supabase
          .from('exam_types')
          .select('id, name, duration_minutes')
          .order('name');

      // Deduplicate subjects
      final subjectMap = <String, Map<String, dynamic>>{};
      // Deduplicate classes
      final classMap = <String, Map<String, dynamic>>{};
      // classesBySubject: subject_id → list of class_id
      final classesBySubject = <String, List<String>>{};

      for (final row in (courseRows as List)) {
        final subjectId = row['subject_id'] as String;
        final classId = row['class_id'] as String;

        subjectMap.putIfAbsent(
            subjectId, () => row['subjects'] as Map<String, dynamic>);
        classMap.putIfAbsent(
            classId, () => row['classes'] as Map<String, dynamic>);
        classesBySubject.putIfAbsent(subjectId, () => []);
        if (!classesBySubject[subjectId]!.contains(classId)) {
          classesBySubject[subjectId]!.add(classId);
        }
      }

      final subjects = subjectMap.values.toList()
        ..sort((a, b) =>
            (a['name'] as String).compareTo(b['name'] as String));
      final classes = classMap.values.toList()
        ..sort((a, b) {
          final gradeComp = (a['grade_level'] as int)
              .compareTo(b['grade_level'] as int);
          if (gradeComp != 0) return gradeComp;
          return (a['name'] as String).compareTo(b['name'] as String);
        });

      return {
        'subjects': subjects,
        'classes': classes,
        'classes_by_subject': classesBySubject,
        'exam_types':
            List<Map<String, dynamic>>.from(examTypesRaw as List),
      };
    } catch (e) {
      debugPrint('Error getting filter options: $e');
      throw Exception('Gagal memuat data dropdown');
    }
  }
```

**Catatan:** Return type berubah dari `Map<String, List<Map<String, dynamic>>>` menjadi `Map<String, dynamic>` karena `classes_by_subject` bertipe `Map<String, List<String>>`. Update type annotation method.

- [ ] **Step 3: Verifikasi kompilasi**

```bash
flutter analyze lib/services/teacher/teacher_exam_service.dart
```
Expected: No errors.

- [ ] **Step 4: Commit**

```bash
git add lib/services/teacher/teacher_exam_service.dart
git commit -m "feat: update getFilterOptions() to filter by teacher assignments + classes_by_subject"
```

---

### Task 7: Update ExamCreationNotifier — cascading state

**Files:**
- Modify: `lib/screens/teacher/exam_creation/exam_creation_notifier.dart`

- [ ] **Step 1: Baca file**

Baca `lib/screens/teacher/exam_creation/exam_creation_notifier.dart`.

- [ ] **Step 2: Tambah `classesBySubject` + `filteredClasses` ke state**

Di `ExamCreationState`, tambah dua field baru:
```dart
  // ── Filter data dari teacher_courses ────────────────────────
  final Map<String, List<String>> classesBySubject;  // subject_id → [class_id]
  final List<Map<String, dynamic>> filteredClasses;  // kelas tersedia setelah pilih subject
```

Tambah defaults di constructor:
```dart
    this.classesBySubject = const {},
    this.filteredClasses = const [],
```

Tambah ke `copyWith`:
```dart
    Map<String, List<String>>? classesBySubject,
    List<Map<String, dynamic>>? filteredClasses,
```

Dan di return statement:
```dart
      classesBySubject: classesBySubject ?? this.classesBySubject,
      filteredClasses: filteredClasses ?? this.filteredClasses,
```

- [ ] **Step 3: Update `loadInitialData()` di notifier**

Cari method `loadInitialData()` (atau yang memanggil `getFilterOptions()`). Update untuk mengambil `classesBySubject` dan set `filteredClasses = classes` (semua) saat awal:

```dart
  Future<void> loadInitialData() async {
    state = state.copyWith(isLoading: true);
    try {
      final options = await TeacherExamService.getFilterOptions();
      final subjects =
          List<Map<String, dynamic>>.from(options['subjects'] as List);
      final classes =
          List<Map<String, dynamic>>.from(options['classes'] as List);
      final examTypes =
          List<Map<String, dynamic>>.from(options['exam_types'] as List);
      final classesBySubject =
          (options['classes_by_subject'] as Map<String, dynamic>? ?? {})
              .map((k, v) => MapEntry(k, List<String>.from(v as List)));

      state = state.copyWith(
        subjects: subjects,
        classes: classes,
        filteredClasses: classes,  // default: semua kelas guru ini
        classesBySubject: classesBySubject,
        examTypes: examTypes,
        isLoading: false,
      );
    } catch (e) {
      debugPrint('loadInitialData error: $e');
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }
```

- [ ] **Step 4: Update `selectSubject()` — cascade ke filteredClasses**

Cari method `selectSubject`. Update agar saat subject dipilih, `filteredClasses` difilter dan `selectedClassId` di-reset:

```dart
  void selectSubject(String? subjectId) {
    // Reset class selection dan soal saat subject berubah (existing behavior)
    if (subjectId != null) {
      final classIds = state.classesBySubject[subjectId] ?? [];
      final filtered = classIds.isEmpty
          ? state.classes  // fallback: tampilkan semua jika tidak ada mapping
          : state.classes
              .where((c) => classIds.contains(c['id'] as String))
              .toList();
      state = state.copyWith(
        selectedSubjectId: subjectId,
        selectedClassId: null,  // reset class
        filteredClasses: filtered,
        mcQuestions: const [],
        essayQuestions: const [],
      );
    } else {
      state = state.copyWith(
        selectedSubjectId: null,
        selectedClassId: null,
        filteredClasses: state.classes,  // semua kelas guru saat reset
        mcQuestions: const [],
        essayQuestions: const [],
      );
    }
  }
```

**Catatan:** Cari implementasi `selectSubject` yang sudah ada dan replace dengan versi di atas. Jangan buat method baru.

- [ ] **Step 5: Verifikasi kompilasi**

```bash
flutter analyze lib/screens/teacher/exam_creation/exam_creation_notifier.dart
```
Expected: No errors.

- [ ] **Step 6: Commit**

```bash
git add lib/screens/teacher/exam_creation/exam_creation_notifier.dart
git commit -m "feat: add classesBySubject + filteredClasses to ExamCreationState with cascading"
```

---

### Task 8: Update config_section.dart — Cascading Dropdown + Empty Warning

**Files:**
- Modify: `lib/screens/teacher/exam_creation/sections/config_section.dart`

- [ ] **Step 1: Baca file**

Baca `lib/screens/teacher/exam_creation/sections/config_section.dart`.

- [ ] **Step 2: Update dropdown Mata Pelajaran — pakai `state.subjects`**

Dropdown subjects sudah menggunakan `state.subjects` (tidak berubah karena sudah pakai dari state). Verifikasi ini benar.

Tambah warning di atas dropdown subjects jika `state.subjects.isEmpty && !state.isLoading`:

```dart
if (state.subjects.isEmpty && !state.isLoading)
  Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      children: [
        Icon(Icons.info_outline,
            color: Theme.of(context).colorScheme.onErrorContainer),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Anda belum ditugaskan ke mata pelajaran apapun. Hubungi admin.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onErrorContainer,
            ),
          ),
        ),
      ],
    ),
  ),
```

- [ ] **Step 3: Update dropdown Kelas — pakai `state.filteredClasses`**

Cari `DropdownButtonFormField` untuk kelas. Ubah items source dari `state.classes` menjadi `state.filteredClasses`:

```dart
// SEBELUM:
items: state.classes.map((c) => DropdownMenuItem(...)).toList(),

// SESUDAH:
items: state.filteredClasses.map((c) => DropdownMenuItem(...)).toList(),
```

Juga pastikan hint text menyesuaikan:
- Jika subject belum dipilih: hint `'Pilih mata pelajaran dulu'`
- Jika subject sudah dipilih tapi tidak ada kelas: `'Tidak ada kelas tersedia'`
- Normal: `'Pilih Kelas'`

```dart
DropdownButtonFormField<String>(
  value: state.selectedClassId,
  decoration: InputDecoration(
    labelText: 'Kelas *',
    border: const OutlineInputBorder(),
    hintText: state.selectedSubjectId == null
        ? 'Pilih mata pelajaran dulu'
        : state.filteredClasses.isEmpty
            ? 'Tidak ada kelas tersedia'
            : 'Pilih Kelas',
  ),
  items: state.filteredClasses
      .map((c) => DropdownMenuItem<String>(
            value: c['id'] as String,
            child: Text('${c['grade_level']} ${c['name']}'),
          ))
      .toList(),
  onChanged: state.selectedSubjectId == null
      ? null  // disabled sampai subject dipilih
      : (v) => ref
          .read(examCreationProvider.notifier)
          .selectClass(v!),
),
```

- [ ] **Step 4: Verifikasi kompilasi**

```bash
flutter analyze lib/screens/teacher/exam_creation/sections/config_section.dart
```
Expected: No errors.

- [ ] **Step 5: Commit**

```bash
git add lib/screens/teacher/exam_creation/sections/config_section.dart
git commit -m "feat: cascading subject→class dropdown + empty assignment warning in exam creation"
```

---

### Task 9: Update Exam Edit — Cascading Dropdown + ⚠ Out-of-Assignment Warning

**Files:**
- Modify: `lib/screens/teacher/exam_edit/exam_edit_notifier.dart`
- Modify: relevant config/form section in `lib/screens/teacher/exam_edit/`

- [ ] **Step 1: Baca files**

Baca `lib/screens/teacher/exam_edit/exam_edit_notifier.dart` dan list file di `lib/screens/teacher/exam_edit/sections/` atau `lib/screens/teacher/exam_edit/`.

- [ ] **Step 2: Update ExamEditNotifier — tambah classesBySubject + filteredClasses + out-of-assignment flags**

Di `ExamEditState` (atau state class yang ada di exam_edit_notifier.dart), tambah:
```dart
  final Map<String, List<String>> classesBySubject;
  final List<Map<String, dynamic>> filteredClasses;
  final bool subjectOutOfAssignment;  // true jika subject ujian tidak ada di penugasan
  final bool classOutOfAssignment;    // true jika class ujian tidak ada di penugasan
```

Di `loadInitialData()` (atau method yang fetch filter options), update untuk pakai `getFilterOptions()` baru dan set state dengan `classesBySubject`, `filteredClasses`, dan out-of-assignment flags:

```dart
// Setelah fetch filterOptions dan load exam data:
final classesBySubject = (options['classes_by_subject'] as Map<String, dynamic>? ?? {})
    .map((k, v) => MapEntry(k, List<String>.from(v as List)));

final currentSubjectId = examData['subject_id'] as String?;
final currentClassId = examData['class_id'] as String?;

// Check apakah subject/class yang ada di ujian masih dalam penugasan
final subjectIds = (options['subjects'] as List)
    .map((s) => s['id'] as String)
    .toList();
final classIds = (options['classes'] as List)
    .map((c) => c['id'] as String)
    .toList();

final subjectOutOfAssignment =
    currentSubjectId != null && !subjectIds.contains(currentSubjectId);
final classOutOfAssignment =
    currentClassId != null && !classIds.contains(currentClassId);

// filteredClasses: filter berdasarkan subject yang sedang dipilih
List<Map<String, dynamic>> filteredClasses;
if (currentSubjectId != null && classesBySubject.containsKey(currentSubjectId)) {
  final allowedClassIds = classesBySubject[currentSubjectId]!;
  filteredClasses = (options['classes'] as List<Map<String, dynamic>>)
      .where((c) => allowedClassIds.contains(c['id'] as String))
      .toList();
} else {
  filteredClasses = List<Map<String, dynamic>>.from(options['classes'] as List);
}

state = state.copyWith(
  // ... existing fields ...
  classesBySubject: classesBySubject,
  filteredClasses: filteredClasses,
  subjectOutOfAssignment: subjectOutOfAssignment,
  classOutOfAssignment: classOutOfAssignment,
);
```

Di method `selectSubject()` di exam edit notifier, tambah cascade yang sama seperti ExamCreationNotifier (ubah filteredClasses saat subject dipilih).

- [ ] **Step 3: Update UI exam edit config section**

Baca file form/config section exam edit. Terapkan perubahan yang sama seperti Task 8:
- Dropdown kelas gunakan `state.filteredClasses`
- Dropdown kelas disabled saat subject belum dipilih

Tambah warning label ⚠ untuk out-of-assignment:

```dart
// Setelah dropdown Subject, jika subject out of assignment:
if (state.subjectOutOfAssignment)
  Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      children: [
        const Icon(Icons.warning_amber_rounded, size: 14, color: Colors.orange),
        const SizedBox(width: 4),
        Text(
          '⚠ Di luar penugasan',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.orange,
          ),
        ),
      ],
    ),
  ),

// Setelah dropdown Kelas, jika class out of assignment:
if (state.classOutOfAssignment)
  Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      children: [
        const Icon(Icons.warning_amber_rounded, size: 14, color: Colors.orange),
        const SizedBox(width: 4),
        Text(
          '⚠ Di luar penugasan',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.orange,
          ),
        ),
      ],
    ),
  ),
```

- [ ] **Step 4: Verifikasi kompilasi**

```bash
flutter analyze lib/screens/teacher/exam_edit/
```
Expected: No errors.

- [ ] **Step 5: Commit**

```bash
git add lib/screens/teacher/exam_edit/
git commit -m "feat: cascading dropdowns + out-of-assignment warning in exam edit"
```

---

### Task 10: Full Flutter Analyze + Smoke Test

- [ ] **Step 1: Run full analyze**

```bash
flutter analyze lib/
```
Expected: No errors.

- [ ] **Step 2: Test manual (smoke test)**

Jalankan app, navigasi ke:

**Admin — Teacher Assignment:**
- `/admin/teacher-assignment` tampil dengan list kosong atau existing assignments
- FAB/tombol Tambah Penugasan → bottom sheet terbuka
- Pilih guru → pilih kelas → subjects muncul sesuai jurusan kelas (atau semua jika tidak ada jurusan)
- Submit → assignment tersimpan dan muncul di card
- Tombol Edit di card → edit sheet terbuka dengan chip assignments
- Delete chip → konfirmasi dialog → hapus
- Filter bar berfungsi (filter by guru, kelas, mapel)

**Teacher — Exam Creation:**
- Navigasi ke buat ujian sebagai guru yang punya assignments
- Dropdown Mata Pelajaran hanya menampilkan mapel yang ditugaskan
- Pilih subject → dropdown Kelas difilter ke kelas yang ditugaskan untuk subject itu
- Reset subject → dropdown Kelas reset dan tampilkan semua kelas guru tersebut
- Guru tanpa assignment → warning info "Anda belum ditugaskan..." muncul

**Teacher — Exam Edit:**
- Edit ujian yang sudah ada
- Subject/class dropdown menggunakan filteredClasses
- Jika subject/class ujian tidak lagi dalam penugasan → ⚠ label muncul

- [ ] **Step 3: Commit final**

```bash
git add .
git commit -m "feat: complete Teacher Assignment + Exam Filtering subsystem"
```
