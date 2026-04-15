// ══════════════════════════════════════════════════════════════
// FILE   : class_management_notifier.dart
// Fungsi : State management dan business logic untuk ClassManagementScreen
// Provider: classManagementProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../providers/notification_provider.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class ClassManagementState {
  final List<Map<String, dynamic>> allClasses;
  final List<Map<String, dynamic>> filteredClasses;
  final String searchQuery;
  final bool isLoading;

  const ClassManagementState({
    this.allClasses = const [],
    this.filteredClasses = const [],
    this.searchQuery = '',
    this.isLoading = false,
  });

  bool get isEmpty => allClasses.isEmpty;

  ClassManagementState copyWith({
    List<Map<String, dynamic>>? allClasses,
    List<Map<String, dynamic>>? filteredClasses,
    String? searchQuery,
    bool? isLoading,
  }) {
    return ClassManagementState(
      allClasses: allClasses ?? this.allClasses,
      filteredClasses: filteredClasses ?? this.filteredClasses,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class ClassManagementNotifier extends StateNotifier<ClassManagementState> {
  final Ref _ref;
  static final _supabase = Supabase.instance.client;

  ClassManagementNotifier(this._ref) : super(const ClassManagementState()) {
    loadClasses();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat semua kelas dari Supabase (via RPC, fallback ke direct query)
  // Dipanggil otomatis saat notifier dibuat dan saat tombol Refresh ditekan
  Future<void> loadClasses() async {
    debugPrint('=== [ClassManagement] loadClasses() dipanggil ===');
    state = state.copyWith(isLoading: true);
    try {
      final classes = await _fetchAllClasses();
      state = state.copyWith(
        allClasses: classes,
        filteredClasses: classes,
        isLoading: false,
      );
      debugPrint('[ClassManagement] ${classes.length} kelas berhasil dimuat');
    } catch (e, st) {
      debugPrint('[ClassManagement] ERROR loadClasses: $e');
      debugPrint('[ClassManagement] StackTrace: $st');
      state = state.copyWith(isLoading: false);
      _ref.read(notificationProvider.notifier).showError('Gagal memuat data kelas: $e');
    }
  }

  // Fetch data kelas via RPC, fallback ke direct query jika RPC gagal
  Future<List<Map<String, dynamic>>> _fetchAllClasses() async {
    try {
      final result = await _supabase.rpc('get_all_classes_for_admin');
      return List<Map<String, dynamic>>.from(result);
    } catch (_) {
      // Fallback ke direct query
      final result = await _supabase
          .from('classes')
          .select('id, name, description, grade_level, created_at, updated_at')
          .order('grade_level', ascending: true)
          .order('name', ascending: true);

      final classesWithCount = <Map<String, dynamic>>[];
      for (var cls in result) {
        final studentCount = await _supabase
            .from('students')
            .select('id')
            .eq('class_id', cls['id'])
            .count();
        cls['student_count'] = studentCount.count;
        classesWithCount.add(cls);
      }
      return classesWithCount;
    }
  }

  // ========= GROUP: Filter & Search =========

  // Memperbarui teks pencarian dan menjalankan filter ulang
  // Dipanggil oleh: search_section.dart → TextField onChanged
  void updateSearch(String query) {
    final filtered = state.allClasses.where((cls) {
      final q = query.toLowerCase();
      return cls['name']?.toString().toLowerCase().contains(q) == true ||
          cls['description']?.toString().toLowerCase().contains(q) == true ||
          cls['grade_level']?.toString().contains(q) == true;
    }).toList();

    state = state.copyWith(
      searchQuery: query,
      filteredClasses: filtered,
    );
  }

  // ========= GROUP: CRUD Kelas =========

  // Membuat kelas baru via RPC
  // Dipanggil oleh: add_class_dialog.dart → tombol Tambah
  // Return: true jika berhasil, false jika gagal
  Future<bool> createClass({
    required String name,
    required String description,
    required int gradeLevel,
  }) async {
    debugPrint('=== [ClassManagement] createClass() dipanggil ===');
    try {
      await _supabase.rpc('create_class_for_admin', params: {
        'p_name': name,
        'p_grade_level': gradeLevel,
        'p_description': description.isEmpty ? null : description,
      });
      _ref.read(notificationProvider.notifier).showSuccess('Kelas berhasil ditambahkan');
      debugPrint('=== [ClassManagement] createClass() SELESAI ===');
      await loadClasses();
      return true;
    } catch (e, st) {
      debugPrint('[ClassManagement] ERROR createClass: $e');
      debugPrint('[ClassManagement] StackTrace: $st');
      _ref.read(notificationProvider.notifier).showError('Gagal menambahkan kelas: $e');
      return false;
    }
  }

  // Memperbarui data kelas via RPC
  // Dipanggil oleh: edit_class_dialog.dart → tombol Simpan
  // Return: true jika berhasil, false jika gagal
  Future<bool> updateClass({
    required String classId,
    required String name,
    required String description,
    required int gradeLevel,
  }) async {
    debugPrint('=== [ClassManagement] updateClass() dipanggil ===');
    try {
      final success = await _supabase.rpc('update_class_for_admin', params: {
        'p_class_id': classId,
        'p_name': name,
        'p_grade_level': gradeLevel,
        'p_description': description.isEmpty ? null : description,
      });
      if (success != true) throw Exception('Update kelas gagal');
      _ref.read(notificationProvider.notifier).showSuccess('Kelas berhasil diperbarui');
      debugPrint('=== [ClassManagement] updateClass() SELESAI ===');
      await loadClasses();
      return true;
    } catch (e, st) {
      debugPrint('[ClassManagement] ERROR updateClass: $e');
      debugPrint('[ClassManagement] StackTrace: $st');
      _ref.read(notificationProvider.notifier).showError('Gagal memperbarui kelas: $e');
      return false;
    }
  }

  // Menghapus kelas via RPC
  // Dipanggil oleh: class_list_section.dart → setelah dialog konfirmasi
  // Return: true jika berhasil, false jika gagal
  Future<bool> deleteClass(String classId) async {
    debugPrint('=== [ClassManagement] deleteClass() dipanggil ===');
    try {
      final success = await _supabase.rpc('delete_class_for_admin', params: {
        'p_class_id': classId,
      });
      if (success != true) throw Exception('Delete kelas gagal');
      _ref.read(notificationProvider.notifier).showSuccess('Kelas berhasil dihapus');
      debugPrint('=== [ClassManagement] deleteClass() SELESAI ===');
      await loadClasses();
      return true;
    } catch (e, st) {
      debugPrint('[ClassManagement] ERROR deleteClass: $e');
      debugPrint('[ClassManagement] StackTrace: $st');
      _ref.read(notificationProvider.notifier).showError('Gagal menghapus kelas: $e');
      return false;
    }
  }
}

// ══════════════════════════════════════════════════════════════
// PROVIDER
// ══════════════════════════════════════════════════════════════

final classManagementProvider = StateNotifierProvider
    .autoDispose<ClassManagementNotifier, ClassManagementState>(
  (ref) => ClassManagementNotifier(ref),
);
