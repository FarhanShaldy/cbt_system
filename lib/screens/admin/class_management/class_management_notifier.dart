// ══════════════════════════════════════════════════════════════
// FILE   : class_management_notifier.dart
// Fungsi : State management dan business logic untuk ClassManagementScreen
// Provider: classManagementProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/admin/admin_class_service.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class ClassManagementState {
  final List<Map<String, dynamic>> allClasses;
  final List<Map<String, dynamic>> filteredClasses;
  final List<Map<String, dynamic>> allJurusan;
  final String searchQuery;
  final bool isLoading;

  const ClassManagementState({
    this.allClasses = const [],
    this.filteredClasses = const [],
    this.allJurusan = const [],
    this.searchQuery = '',
    this.isLoading = false,
  });

  bool get isEmpty => allClasses.isEmpty;

  ClassManagementState copyWith({
    List<Map<String, dynamic>>? allClasses,
    List<Map<String, dynamic>>? filteredClasses,
    List<Map<String, dynamic>>? allJurusan,
    String? searchQuery,
    bool? isLoading,
  }) {
    return ClassManagementState(
      allClasses: allClasses ?? this.allClasses,
      filteredClasses: filteredClasses ?? this.filteredClasses,
      allJurusan: allJurusan ?? this.allJurusan,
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

  ClassManagementNotifier(this._ref) : super(const ClassManagementState()) {
    loadClasses();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat semua kelas (via AdminClassService — RPC + fallback)
  // Dipanggil otomatis saat notifier dibuat dan saat tombol Refresh ditekan
  Future<void> loadClasses() async {
    debugPrint('=== [ClassManagement] loadClasses() dipanggil ===');
    state = state.copyWith(isLoading: true);
    try {
      final results = await Future.wait([
        AdminClassService.fetchAllClasses(),
        AdminClassService.fetchJurusanForDropdown(),
      ]);
      final classes = results[0];
      final jurusan = results[1];
      state = state.copyWith(
        allClasses: classes,
        filteredClasses: classes,
        allJurusan: jurusan,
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

  // Membuat kelas baru via AdminClassService
  // Dipanggil oleh: add_class_dialog.dart → tombol Tambah
  // Return: true jika berhasil, false jika gagal
  Future<bool> createClass({
    required String name,
    required String description,
    required int gradeLevel,
    String? jurusanId,
  }) async {
    debugPrint('=== [ClassManagement] createClass() dipanggil ===');
    try {
      await AdminClassService.createClass(
        name: name,
        gradeLevel: gradeLevel,
        description: description.isEmpty ? null : description,
        jurusanId: jurusanId,
      );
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

  // Memperbarui data kelas via AdminClassService
  // Dipanggil oleh: edit_class_dialog.dart → tombol Simpan
  // Return: true jika berhasil, false jika gagal
  Future<bool> updateClass({
    required String classId,
    required String name,
    required String description,
    required int gradeLevel,
    String? jurusanId,
  }) async {
    debugPrint('=== [ClassManagement] updateClass() dipanggil ===');
    try {
      await AdminClassService.updateClass(
        classId: classId,
        name: name,
        gradeLevel: gradeLevel,
        description: description.isEmpty ? null : description,
        jurusanId: jurusanId,
      );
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

  // Menghapus kelas via AdminClassService
  // Dipanggil oleh: class_list_section.dart → setelah dialog konfirmasi
  // Return: true jika berhasil, false jika gagal
  Future<bool> deleteClass(String classId) async {
    debugPrint('=== [ClassManagement] deleteClass() dipanggil ===');
    try {
      await AdminClassService.deleteClass(classId);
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
