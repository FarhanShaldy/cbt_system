// ══════════════════════════════════════════════════════════════
// FILE   : jurusan_management_notifier.dart
// Fungsi : State management untuk JurusanManagementScreen
// Provider: jurusanManagementProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/admin/admin_jurusan_service.dart';

class JurusanManagementState {
  final List<Map<String, dynamic>> jurusanList;
  final List<Map<String, dynamic>> allSubjects;
  final bool isLoading;

  const JurusanManagementState({
    this.jurusanList = const [],
    this.allSubjects = const [],
    this.isLoading = false,
  });

  JurusanManagementState copyWith({
    List<Map<String, dynamic>>? jurusanList,
    List<Map<String, dynamic>>? allSubjects,
    bool? isLoading,
  }) {
    return JurusanManagementState(
      jurusanList: jurusanList ?? this.jurusanList,
      allSubjects: allSubjects ?? this.allSubjects,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class JurusanManagementNotifier extends StateNotifier<JurusanManagementState> {
  final Ref _ref;

  JurusanManagementNotifier(this._ref) : super(const JurusanManagementState()) {
    loadData();
  }

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true);
    try {
      final results = await Future.wait([
        AdminJurusanService.fetchAllJurusan(),
        AdminJurusanService.fetchAllSubjects(),
      ]);
      state = state.copyWith(
        jurusanList: results[0],
        allSubjects: results[1],
        isLoading: false,
      );
    } catch (e, st) {
      debugPrint('[JurusanManagement] ERROR loadData: $e\n$st');
      state = state.copyWith(isLoading: false);
      _ref.read(notificationProvider.notifier).showError('Gagal memuat data jurusan: $e');
    }
  }

  Future<bool> createJurusan({
    required String name,
    String? description,
    required List<String> subjectIds,
  }) async {
    try {
      await AdminJurusanService.createJurusan(
        name: name,
        description: description,
        subjectIds: subjectIds,
      );
      _ref.read(notificationProvider.notifier).showSuccess('Jurusan berhasil ditambahkan');
      await loadData();
      return true;
    } catch (e, st) {
      debugPrint('[JurusanManagement] ERROR createJurusan: $e\n$st');
      _ref.read(notificationProvider.notifier).showError('Gagal menambahkan jurusan: $e');
      return false;
    }
  }

  Future<bool> updateJurusan({
    required String jurusanId,
    required String name,
    String? description,
    required List<String> subjectIds,
  }) async {
    try {
      await AdminJurusanService.updateJurusan(
        jurusanId: jurusanId,
        name: name,
        description: description,
        subjectIds: subjectIds,
      );
      _ref.read(notificationProvider.notifier).showSuccess('Jurusan berhasil diperbarui');
      await loadData();
      return true;
    } catch (e, st) {
      debugPrint('[JurusanManagement] ERROR updateJurusan: $e\n$st');
      _ref.read(notificationProvider.notifier).showError('Gagal memperbarui jurusan: $e');
      return false;
    }
  }

  Future<bool> deleteJurusan(String jurusanId) async {
    try {
      await AdminJurusanService.deleteJurusan(jurusanId);
      _ref.read(notificationProvider.notifier).showSuccess('Jurusan berhasil dihapus');
      await loadData();
      return true;
    } catch (e, st) {
      debugPrint('[JurusanManagement] ERROR deleteJurusan: $e\n$st');
      _ref.read(notificationProvider.notifier).showError('Gagal menghapus jurusan: $e');
      return false;
    }
  }
}

final jurusanManagementProvider = StateNotifierProvider
    .autoDispose<JurusanManagementNotifier, JurusanManagementState>(
  (ref) => JurusanManagementNotifier(ref),
);
