// ══════════════════════════════════════════════════════════════
// FILE   : admin_class_service.dart
// DOMAIN : Admin — manajemen kelas
// Methods: fetchAllClasses, getClassDetail, getClassStudents,
//          createClass, updateClass, deleteClass,
//          fetchJurusanForDropdown
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminClassService {
  static final _supabase = Supabase.instance.client;

  // Fetch semua kelas via RPC, fallback ke direct query jika RPC gagal
  static Future<List<Map<String, dynamic>>> fetchAllClasses() async {
    try {
      final result = await _supabase.rpc('get_all_classes_for_admin');
      return List<Map<String, dynamic>>.from(result);
    } catch (_) {
      // Fallback ke direct query dengan student count manual
      final result = await _supabase
          .from('classes')
          .select('id, name, description, grade_level, jurusan_id, jurusan:jurusan_id(name), created_at, updated_at')
          .order('grade_level', ascending: true)
          .order('name', ascending: true);

      final classesWithCount = <Map<String, dynamic>>[];
      for (final cls in result) {
        final studentCount = await _supabase
            .from('students')
            .select('id')
            .eq('class_id', cls['id'])
            .count();
        final updated = Map<String, dynamic>.from(cls);
        updated['student_count'] = studentCount.count;
        classesWithCount.add(updated);
      }
      return classesWithCount;
    }
  }

  // Fetch detail satu kelas
  static Future<Map<String, dynamic>> getClassDetail(String classId) async {
    final result = await _supabase
        .from('classes')
        .select('*')
        .eq('id', classId)
        .single();
    return Map<String, dynamic>.from(result);
  }

  // Fetch daftar siswa dalam kelas beserta data user
  static Future<List<Map<String, dynamic>>> getClassStudents(
      String classId) async {
    final result = await _supabase
        .from('students')
        .select('''
          *,
          users!inner(
            id,
            full_name,
            email,
            phone,
            role,
            created_at,
            updated_at
          )
        ''')
        .eq('class_id', classId)
        .order('student_number', ascending: true);
    return List<Map<String, dynamic>>.from(result);
  }

  // Membuat kelas baru via RPC
  static Future<void> createClass({
    required String name,
    required int gradeLevel,
    String? description,
    String? jurusanId,
  }) async {
    debugPrint('[AdminClassService] createClass: $name');
    await _supabase.rpc('create_class_for_admin', params: {
      'p_name': name,
      'p_grade_level': gradeLevel,
      'p_description': description?.isEmpty == true ? null : description,
      'p_jurusan_id': jurusanId,
    });
  }

  // Memperbarui kelas via RPC — throws jika RPC return false
  static Future<void> updateClass({
    required String classId,
    required String name,
    required int gradeLevel,
    String? description,
    String? jurusanId,
  }) async {
    debugPrint('[AdminClassService] updateClass: $classId');
    final success = await _supabase.rpc('update_class_for_admin', params: {
      'p_class_id': classId,
      'p_name': name,
      'p_grade_level': gradeLevel,
      'p_description': description?.isEmpty == true ? null : description,
      'p_jurusan_id': jurusanId,
    });
    if (success != true) throw Exception('Update kelas gagal');
  }

  // Menghapus kelas via RPC — throws jika RPC return false
  static Future<void> deleteClass(String classId) async {
    debugPrint('[AdminClassService] deleteClass: $classId');
    final success = await _supabase.rpc('delete_class_for_admin', params: {
      'p_class_id': classId,
    });
    if (success != true) throw Exception('Delete kelas gagal');
  }

  // Fetch semua jurusan untuk dropdown di class dialogs
  static Future<List<Map<String, dynamic>>> fetchJurusanForDropdown() async {
    final result = await _supabase
        .from('jurusan')
        .select('id, name, jurusan_subjects(subject_id, subjects(name))')
        .order('name');
    return List<Map<String, dynamic>>.from(result);
  }
}
