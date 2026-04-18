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
  final List<Map<String, dynamic>> allTeachers; // dipakai oleh add sheet
  final List<Map<String, dynamic>> allClasses;
  // Filter state
  final String searchQuery;
  final String? filterClassId;
  final String? filterSubjectId;
  final bool isLoading;

  const TeacherAssignmentState({
    this.groupedAssignments = const [],
    this.allTeachers = const [],
    this.allClasses = const [],
    this.searchQuery = '',
    this.filterClassId,
    this.filterSubjectId,
    this.isLoading = false,
  });

  // Filtered view berdasarkan aktif filter
  List<Map<String, dynamic>> get filteredGroups {
    final q = searchQuery.toLowerCase();
    final hasFilter =
        q.isNotEmpty || filterClassId != null || filterSubjectId != null;
    if (!hasFilter) return groupedAssignments;

    return groupedAssignments.where((group) {
      // Filter by teacher name search
      if (q.isNotEmpty) {
        final name = ((group['teacher'] as Map?)?['full_name'] as String? ?? '')
            .toLowerCase();
        if (!name.contains(q)) return false;
      }
      // Filter by class / subject
      if (filterClassId == null && filterSubjectId == null) return true;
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
        final id = a['subject_id'] as String?;
        if (id == null) continue;
        if (seen.add(id)) {
          final subject = a['subjects'];
          if (subject == null) continue;
          result.add(subject as Map<String, dynamic>);
        }
      }
    }
    return result;
  }

  TeacherAssignmentState copyWith({
    List<Map<String, dynamic>>? groupedAssignments,
    List<Map<String, dynamic>>? allTeachers,
    List<Map<String, dynamic>>? allClasses,
    String? searchQuery,
    Object? filterClassId = _keep,
    Object? filterSubjectId = _keep,
    bool? isLoading,
  }) {
    return TeacherAssignmentState(
      groupedAssignments: groupedAssignments ?? this.groupedAssignments,
      allTeachers: allTeachers ?? this.allTeachers,
      allClasses: allClasses ?? this.allClasses,
      searchQuery: searchQuery ?? this.searchQuery,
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
        final teacher = row['users'];
        if (teacher == null) continue;
        map[teacherId] = {
          'teacher_id': teacherId,
          'teacher': teacher as Map<String, dynamic>,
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

  void updateSearch(String query) =>
      state = state.copyWith(searchQuery: query);
  void setFilterClass(String? classId) =>
      state = state.copyWith(filterClassId: classId);
  void setFilterSubject(String? subjectId) =>
      state = state.copyWith(filterSubjectId: subjectId);
  void clearFilters() => state = state.copyWith(
        searchQuery: '',
        filterClassId: null,
        filterSubjectId: null,
      );
}

final teacherAssignmentProvider = StateNotifierProvider
    .autoDispose<TeacherAssignmentNotifier, TeacherAssignmentState>(
  (ref) => TeacherAssignmentNotifier(ref),
);
