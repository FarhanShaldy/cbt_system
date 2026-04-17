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
    debugPrint('[AdminTeacherAssignmentService] getTeachersForDropdown');
    final result = await _supabase
        .from('users')
        .select('id, full_name, email')
        .eq('role', 'Teacher')
        .order('full_name');
    return List<Map<String, dynamic>>.from(result);
  }

  // Fetch semua kelas beserta jurusan untuk dropdown
  static Future<List<Map<String, dynamic>>> getClassesForDropdown() async {
    debugPrint('[AdminTeacherAssignmentService] getClassesForDropdown');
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
    debugPrint('[AdminTeacherAssignmentService] getSubjectsForClass: $classId');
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
      final subjects = (rows as List)
          .map((r) => r['subjects'] as Map<String, dynamic>)
          .toList();
      subjects.sort((a, b) =>
          (a['name'] as String).compareTo(b['name'] as String));
      return subjects;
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
