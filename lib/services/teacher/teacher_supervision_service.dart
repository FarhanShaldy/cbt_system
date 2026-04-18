// ══════════════════════════════════════════════════════════════
// FILE   : teacher_supervision_service.dart
// DOMAIN : Teacher — pengawas (supervisor) ujian UAS/UTS
// Methods: getAvailableExamsForSupervision, getMySupervisedExams,
//          registerAsSupervisor, unregisterAsSupervisor,
//          getSupervisorsForExam (admin), addSupervisor, removeSupervisor
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TeacherSupervisionService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Ambil ujian UAS/UTS yang bisa diawasi oleh teacher login
  // Kriteria:
  //   1. exam_type = UAS atau UTS
  //   2. status bukan 'Archived'
  //   3. Belum didaftarkan oleh teacher ini
  //   4. Tidak konflik waktu dengan ujian yang sudah diawasi
  // Dipakai oleh: supervision_notifier
  static Future<List<Map<String, dynamic>>> getAvailableExamsForSupervision() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      // Ambil ujian UAS/UTS
      final exams = await _supabase
          .from('exams')
          .select('''
            id,
            title,
            start_time,
            end_time,
            status,
            subjects(name),
            classes(name, grade_level),
            exam_types(name)
          ''')
          .inFilter('status', ['Active', 'Scheduled'])
          .order('start_time', ascending: true);

      final allExams = List<Map<String, dynamic>>.from(exams);

      // Filter hanya UAS/UTS
      final uasUtsExams = allExams.where((e) {
        final typeName = (e['exam_types']?['name'] as String? ?? '').toUpperCase();
        return typeName == 'UAS' || typeName == 'UTS';
      }).toList();

      if (uasUtsExams.isEmpty) return [];

      // Ambil ujian yang sudah diawasi teacher ini
      final supervisedResponse = await _supabase
          .from('exam_supervisors')
          .select('exam_id, exams(start_time, end_time)')
          .eq('teacher_id', userId);

      final supervisedExamIds = Set<String>.from(
        List<Map<String, dynamic>>.from(supervisedResponse)
            .map((s) => s['exam_id'] as String),
      );

      // Kumpulkan rentang waktu ujian yang sudah diawasi
      final supervisedRanges = List<Map<String, dynamic>>.from(supervisedResponse)
          .where((s) => s['exams'] != null)
          .map((s) {
            final examData = s['exams'] as Map<String, dynamic>;
            return {
              'start': examData['start_time'],
              'end': examData['end_time'],
            };
          })
          .toList();

      // Filter: buang yang sudah diawasi atau konflik waktu
      return uasUtsExams.where((exam) {
        // Sudah terdaftar sebagai pengawas?
        if (supervisedExamIds.contains(exam['id'] as String)) return false;

        // Cek konflik waktu
        final start = exam['start_time'] as String?;
        final end = exam['end_time'] as String?;
        if (start == null || end == null) return true;

        final examStart = DateTime.tryParse(start);
        final examEnd = DateTime.tryParse(end);
        if (examStart == null || examEnd == null) return true;

        for (final range in supervisedRanges) {
          final rStart = range['start'] as String?;
          final rEnd = range['end'] as String?;
          if (rStart == null || rEnd == null) continue;
          final rangeStart = DateTime.tryParse(rStart);
          final rangeEnd = DateTime.tryParse(rEnd);
          if (rangeStart == null || rangeEnd == null) continue;

          // Overlap: A.start < B.end && A.end > B.start
          if (examStart.isBefore(rangeEnd) && examEnd.isAfter(rangeStart)) {
            return false;
          }
        }

        return true;
      }).toList();
    } catch (e) {
      debugPrint('Error getAvailableExamsForSupervision: $e');
      throw Exception('Gagal memuat daftar ujian tersedia');
    }
  }

  // Ambil ujian yang sedang/sudah diawasi oleh teacher login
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

  // Daftarkan teacher login sebagai pengawas ujian
  // Dipakai oleh: supervision_notifier
  static Future<void> registerAsSupervisor(String examId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      await _supabase.from('exam_supervisors').insert({
        'exam_id': examId,
        'teacher_id': userId,
        'assigned_by': userId,
      });
    } catch (e) {
      debugPrint('Error registerAsSupervisor: $e');
      throw Exception('Gagal mendaftar sebagai pengawas');
    }
  }

  // Batalkan pendaftaran pengawas (oleh teacher sendiri)
  // Dipakai oleh: supervision_notifier
  static Future<void> unregisterAsSupervisor(String examId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      await _supabase
          .from('exam_supervisors')
          .delete()
          .eq('exam_id', examId)
          .eq('teacher_id', userId);
    } catch (e) {
      debugPrint('Error unregisterAsSupervisor: $e');
      throw Exception('Gagal membatalkan pendaftaran pengawas');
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
  // Dipakai oleh: admin exam detail supervisor section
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
  // Dipakai oleh: admin exam detail
  static Future<void> addSupervisor(
      {required String examId, required String teacherId}) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      await _supabase.from('exam_supervisors').insert({
        'exam_id': examId,
        'teacher_id': teacherId,
        'assigned_by': userId,
      });
    } catch (e) {
      debugPrint('Error addSupervisor: $e');
      throw Exception('Gagal menambahkan pengawas');
    }
  }

  // Hapus pengawas oleh admin (berdasarkan supervisor record id)
  // Dipakai oleh: admin exam detail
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
