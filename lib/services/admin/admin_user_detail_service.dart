// ══════════════════════════════════════════════════════════════
// FILE   : admin_user_detail_service.dart
// DOMAIN : Admin — detail user & profil siswa
// Methods: getUserDetail, getStudentData, loadClassesForDropdown,
//          updateUserProfile, createStudentProfile,
//          updateStudent, deleteUserWithProfile
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminUserDetailService {
  static final _supabase = Supabase.instance.client;

  // Fetch detail user via RPC get_user_detail_for_admin
  // Return: List dari RPC (bisa kosong)
  static Future<List<Map<String, dynamic>>> getUserDetail(
      String userId) async {
    debugPrint('[AdminUserDetailService] getUserDetail: $userId');
    final result = await _supabase.rpc(
      'get_user_detail_for_admin',
      params: {'p_user_id': userId},
    );
    if (result == null || result.isEmpty) {
      throw Exception('User tidak ditemukan');
    }
    return List<Map<String, dynamic>>.from(result);
  }

  // Fetch data siswa beserta kelas (hanya untuk role Student)
  // Return: null jika belum ada profil siswa
  static Future<Map<String, dynamic>?> getStudentData(String userId) async {
    final result = await _supabase
        .from('students')
        .select('*, classes!inner(name, description, grade_level)')
        .eq('user_id', userId)
        .maybeSingle();
    return result != null ? Map<String, dynamic>.from(result) : null;
  }

  // Fetch daftar kelas untuk dropdown di dialog
  static Future<List<Map<String, dynamic>>> loadClassesForDropdown() async {
    final result = await _supabase
        .from('classes')
        .select('id, name, grade_level')
        .order('grade_level', ascending: true)
        .order('name', ascending: true);
    return List<Map<String, dynamic>>.from(result);
  }

  // Update profil user (nama, telepon, role)
  static Future<void> updateUserProfile({
    required String userId,
    required String fullName,
    required String phone,
    required String role,
  }) async {
    debugPrint('[AdminUserDetailService] updateUserProfile: $userId');
    await _supabase.from('users').update({
      'full_name': fullName,
      'phone': phone.isEmpty ? null : phone,
      'role': role,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', userId);
  }

  // Insert profil siswa baru untuk user yang sudah ada
  static Future<void> createStudentProfile({
    required String userId,
    required String classId,
    required String studentNumber,
  }) async {
    debugPrint('[AdminUserDetailService] createStudentProfile: $userId');
    await _supabase.from('students').insert({
      'user_id': userId,
      'class_id': classId,
      'student_number': studentNumber,
      'enrolled_at': DateTime.now().toIso8601String(),
    });
  }

  // Update kelas siswa
  static Future<void> updateStudent({
    required String userId,
    required String classId,
  }) async {
    debugPrint('[AdminUserDetailService] updateStudent: $userId');
    await _supabase.from('students').update({
      'class_id': classId,
      'enrolled_at': DateTime.now().toIso8601String(),
    }).eq('user_id', userId);
  }

  // Hapus profil siswa (jika ada) lalu hapus user
  static Future<void> deleteUserWithProfile({
    required String userId,
    required bool hasStudentProfile,
  }) async {
    debugPrint('[AdminUserDetailService] deleteUserWithProfile: $userId');
    if (hasStudentProfile) {
      await _supabase.from('students').delete().eq('user_id', userId);
    }
    await _supabase.from('users').delete().eq('id', userId);
  }

  // Menghitung jumlah kelas yang diampu guru (jika role Teacher)
  static Future<int> countTeachingClasses(String userId) async {
    final result = await _supabase
        .from('teacher_courses')
        .select('id')
        .eq('teacher_id', userId);
    return result.length; // Jumlah row = jumlah kelas yang diampu
  }
}
