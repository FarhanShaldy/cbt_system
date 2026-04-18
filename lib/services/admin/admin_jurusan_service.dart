// ══════════════════════════════════════════════════════════════
// FILE   : admin_jurusan_service.dart
// DOMAIN : Admin — manajemen jurusan + paket mata pelajaran
// Methods: fetchAllJurusan, createJurusan, updateJurusan, deleteJurusan,
//          fetchAllSubjects
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminJurusanService {
  static final _supabase = Supabase.instance.client;

  // Throws on network/RLS errors — caller (notifier) is responsible for catching.
  static Future<List<Map<String, dynamic>>> fetchAllJurusan() async {
    debugPrint('[AdminJurusanService] fetchAllJurusan');
    final result = await _supabase
        .from('jurusan')
        .select('''
          id,
          name,
          description,
          created_at,
          jurusan_subjects(
            subject_id,
            subjects(id, name)
          )
        ''')
        .order('name');
    return List<Map<String, dynamic>>.from(result);
  }

  // Fetch semua subjects untuk multi-select di dialog
  static Future<List<Map<String, dynamic>>> fetchAllSubjects() async {
    debugPrint('[AdminJurusanService] fetchAllSubjects');
    final result = await _supabase
        .from('subjects')
        .select('id, name')
        .order('name');
    return List<Map<String, dynamic>>.from(result);
  }

  // Buat jurusan baru + insert subject package sekaligus
  static Future<void> createJurusan({
    required String name,
    String? description,
    required List<String> subjectIds,
  }) async {
    debugPrint('[AdminJurusanService] createJurusan: $name');
    final created = await _supabase
        .from('jurusan')
        .insert({
          'name': name,
          'description': description?.isEmpty == true ? null : description,
        })
        .select()
        .single();

    if (subjectIds.isNotEmpty) {
      await _supabase.from('jurusan_subjects').insert(
        subjectIds.map((id) => {
          'jurusan_id': created['id'],
          'subject_id': id,
        }).toList(),
      );
    }
  }

  // Update jurusan: update name/description + replace seluruh subject package
  static Future<void> updateJurusan({
    required String jurusanId,
    required String name,
    String? description,
    required List<String> subjectIds,
  }) async {
    debugPrint('[AdminJurusanService] updateJurusan: $jurusanId');
    await _supabase.from('jurusan').update({
      'name': name,
      'description': description?.isEmpty == true ? null : description,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', jurusanId);

    // Replace package: hapus semua lama, insert semua baru
    // Note: not atomic — if insert fails after delete, package will be empty.
    // rethrow ensures the notifier sees the failure.
    await _supabase.from('jurusan_subjects').delete().eq('jurusan_id', jurusanId);
    try {
      if (subjectIds.isNotEmpty) {
        await _supabase.from('jurusan_subjects').insert(
          subjectIds.map((id) => {
            'jurusan_id': jurusanId,
            'subject_id': id,
          }).toList(),
        );
      }
    } catch (e) {
      debugPrint('[AdminJurusanService] updateJurusan insert failed after delete: $e');
      rethrow;
    }
  }

  // Hapus jurusan — ON DELETE CASCADE handles jurusan_subjects,
  // ON DELETE SET NULL handles classes.jurusan_id
  static Future<void> deleteJurusan(String jurusanId) async {
    debugPrint('[AdminJurusanService] deleteJurusan: $jurusanId');
    await _supabase.from('jurusan').delete().eq('id', jurusanId);
  }
}
