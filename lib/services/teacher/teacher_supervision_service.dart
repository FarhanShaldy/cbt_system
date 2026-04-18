// ══════════════════════════════════════════════════════════════
// FILE   : teacher_supervision_service.dart
// DOMAIN : Teacher — pengawas (supervisor) ujian UAS/UTS
// Methods: getMySupervisedExams, isSupervisor,
//          getSupervisorsForExam (admin), addSupervisor, removeSupervisorById
//
// Catatan: Pengawas ditentukan otomatis oleh DB trigger saat ujian UAS/UTS
//          dibuat (creator → exam_supervisors). Admin bisa tambah/hapus manual.
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TeacherSupervisionService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Ambil ujian UAS/UTS yang ditugaskan kepada teacher login sebagai pengawas
  // Dipakai oleh: supervision_notifier
  static Future<List<Map<String, dynamic>>> getMySupervisedExams() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('exam_supervisors')
          .select('''
            id,
            assigned_at,
            exams(
              id,
              title,
              start_time,
              end_time,
              status,
              subjects(name),
              classes(name, grade_level),
              exam_types(name)
            )
          ''')
          .eq('teacher_id', userId)
          .order('assigned_at', ascending: false);

      return List<Map<String, dynamic>>.from(response)
          .where((s) => s['exams'] != null)
          .map((s) {
            final exam = Map<String, dynamic>.from(s['exams'] as Map);
            exam['supervisor_record_id'] = s['id'];
            exam['assigned_at'] = s['assigned_at'];
            return exam;
          })
          .toList();
    } catch (e) {
      debugPrint('Error getMySupervisedExams: $e');
      throw Exception('Gagal memuat daftar ujian yang diawasi');
    }
  }

  // Cek apakah teacher login adalah pengawas ujian tertentu
  // Dipakai oleh: exam_monitor_notifier / exam_monitor_screen
  static Future<bool> isSupervisor(String examId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;

      final response = await _supabase
          .from('exam_supervisors')
          .select('id')
          .eq('exam_id', examId)
          .eq('teacher_id', userId)
          .maybeSingle();

      return response != null;
    } catch (e) {
      debugPrint('Error isSupervisor: $e');
      return false;
    }
  }

  // ═══ ADMIN METHODS ═══

  // Ambil semua pengawas untuk ujian tertentu (admin)
  // Dipakai oleh: admin exam detail supervisors section
  static Future<List<Map<String, dynamic>>> getSupervisorsForExam(
      String examId) async {
    try {
      final response = await _supabase
          .from('exam_supervisors')
          .select('''
            id,
            assigned_at,
            assigned_by,
            teacher_id,
            users!exam_supervisors_teacher_id_fkey(full_name, email)
          ''')
          .eq('exam_id', examId)
          .order('assigned_at', ascending: true);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getSupervisorsForExam: $e');
      throw Exception('Gagal memuat daftar pengawas');
    }
  }

  // Tambah pengawas oleh admin
  // Dipakai oleh: admin exam detail supervisors section
  static Future<void> addSupervisor(
      {required String examId, required String teacherId}) async {
    try {
      final userId = _supabase.auth.currentUser?.id;

      // Ambil start_time & end_time ujian target
      final targetExam = await _supabase
          .from('exams')
          .select('start_time, end_time, title')
          .eq('id', examId)
          .single();

      final targetStart = targetExam['start_time'] as String?;
      final targetEnd = targetExam['end_time'] as String?;

      // Cek konflik hanya jika ujian memiliki waktu yang valid
      if (targetStart != null && targetEnd != null) {
        final conflicts = await _supabase
            .from('exam_supervisors')
            .select('exams(title, start_time, end_time)')
            .eq('teacher_id', teacherId)
            .neq('exam_id', examId);

        for (final s in List<Map<String, dynamic>>.from(conflicts)) {
          final exam = s['exams'] as Map<String, dynamic>?;
          if (exam == null) continue;
          final otherStart = exam['start_time'] as String?;
          final otherEnd = exam['end_time'] as String?;
          if (otherStart == null || otherEnd == null) continue;

          // Overlap: A.start < B.end AND A.end > B.start
          if (DateTime.parse(targetStart).isBefore(DateTime.parse(otherEnd)) &&
              DateTime.parse(targetEnd).isAfter(DateTime.parse(otherStart))) {
            final otherTitle = exam['title'] as String? ?? 'ujian lain';
            throw Exception(
                'Guru ini sudah menjadi pengawas untuk "$otherTitle" di waktu yang sama');
          }
        }
      }

      await _supabase.from('exam_supervisors').insert({
        'exam_id': examId,
        'teacher_id': teacherId,
        'assigned_by': userId,
      });
    } on Exception {
      rethrow;
    } catch (e) {
      debugPrint('Error addSupervisor: $e');
      throw Exception('Gagal menambahkan pengawas');
    }
  }

  // Hapus pengawas oleh admin (berdasarkan supervisor record id)
  // Dipakai oleh: admin exam detail supervisors section
  static Future<void> removeSupervisorById(String supervisorId) async {
    try {
      await _supabase
          .from('exam_supervisors')
          .delete()
          .eq('id', supervisorId);
    } catch (e) {
      debugPrint('Error removeSupervisorById: $e');
      throw Exception('Gagal menghapus pengawas');
    }
  }
}
