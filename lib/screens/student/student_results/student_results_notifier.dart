// ══════════════════════════════════════════════════════════════
// FILE   : student_results_notifier.dart
// Fungsi : State management dan business logic untuk StudentResultsScreen
// Provider: studentResultsProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/student/student_result_service.dart';
import '../../../services/exam_lookup_service.dart';
import '../../../providers/notification_provider.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class StudentResultsState {
  final List<Map<String, dynamic>> allResults;
  final List<Map<String, dynamic>> results;
  final List<Map<String, dynamic>> examTypes;
  final List<Map<String, dynamic>> subjects;
  final String selectedSubject;     // 'Semua' = tidak ada filter
  final String selectedExamTypeId;  // '' = tidak ada filter
  final String searchQuery;
  final bool isLoading;
  final String? errorMessage;

  const StudentResultsState({
    this.allResults = const [],
    this.results = const [],
    this.examTypes = const [],
    this.subjects = const [],
    this.selectedSubject = 'Semua',
    this.selectedExamTypeId = '',
    this.searchQuery = '',
    this.isLoading = true,
    this.errorMessage,
  });

  // Getter: nama exam type yang sedang dipilih untuk label chip
  String get selectedExamTypeName {
    if (selectedExamTypeId.isEmpty) return 'Semua';
    final found = examTypes.firstWhere(
      (t) => t['id'] == selectedExamTypeId,
      orElse: () => {'name': 'Tidak Diketahui'},
    );
    return found['name'] as String? ?? 'Tidak Diketahui';
  }

  // Getter: apakah ada filter aktif (dipakai di screen untuk _buildEmptyState)
  bool get isFiltered =>
      searchQuery.isNotEmpty ||
      selectedSubject != 'Semua' ||
      selectedExamTypeId.isNotEmpty;

  StudentResultsState copyWith({
    List<Map<String, dynamic>>? allResults,
    List<Map<String, dynamic>>? results,
    List<Map<String, dynamic>>? examTypes,
    List<Map<String, dynamic>>? subjects,
    String? selectedSubject,
    String? selectedExamTypeId,
    String? searchQuery,
    bool? isLoading,
    String? errorMessage,  // null-passthrough: null = hapus error
  }) {
    return StudentResultsState(
      allResults: allResults ?? this.allResults,
      results: results ?? this.results,
      examTypes: examTypes ?? this.examTypes,
      subjects: subjects ?? this.subjects,
      selectedSubject: selectedSubject ?? this.selectedSubject,
      selectedExamTypeId: selectedExamTypeId ?? this.selectedExamTypeId,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,  // intentional — tidak pakai ?? this.errorMessage
    );
  }
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class StudentResultsNotifier extends StateNotifier<StudentResultsState> {
  final Ref? _ref;

  StudentResultsNotifier(Ref ref)
      : _ref = ref,
        super(const StudentResultsState()) {
    loadResults();
  }

  // Constructor khusus unit test — tidak memanggil loadResults(), tidak butuh Supabase
  StudentResultsNotifier.forTest()
      : _ref = null,
        super(const StudentResultsState());

  // ========= GROUP: Inisialisasi =========

  // Memuat semua data secara paralel (results + examTypes + subjects)
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadResults() async {
    assert(_ref != null, 'loadResults requires Ref — jangan panggil dari forTest()');
    debugPrint('=== [StudentResults] loadResults() ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final fetched = await Future.wait([
        StudentResultService.getStudentResults(),
        ExamLookupService.getExamTypes(),
        ExamLookupService.getSubjects(),
      ]);

      final allResults = fetched[0];
      final examTypes  = fetched[1];
      final subjects   = fetched[2];

      debugPrint('[StudentResults] Loaded ${allResults.length} results');
      debugPrint('[StudentResults] Loaded ${examTypes.length} exam types');
      debugPrint('[StudentResults] Loaded ${subjects.length} subjects');

      state = state.copyWith(
        allResults: allResults,
        examTypes: examTypes,
        subjects: subjects,
        isLoading: false,
      );

      _applyFilters();
      debugPrint('=== [StudentResults] loadResults() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[StudentResults] ERROR loadResults: $e');
      debugPrint('[StudentResults] StackTrace: $stackTrace');
      _ref?.read(notificationProvider.notifier).showError('Gagal memuat hasil ujian');
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  // Refresh: reload dari Supabase, pertahankan filter aktif
  // Dipanggil oleh: student_results_screen.dart → RefreshIndicator + tombol "Coba Lagi"
  Future<void> refresh() async {
    await loadResults();
  }

  // ========= GROUP: Filter =========

  // Update query pencarian dan terapkan filter
  // Dipanggil oleh: student_results_screen.dart → _searchController listener
  void updateSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
    _applyFilters();
  }

  // Update filter mata pelajaran dan terapkan filter
  // Dipanggil oleh: subject_filter_dialog.dart
  void updateSubjectFilter(String subject) {
    state = state.copyWith(selectedSubject: subject);
    _applyFilters();
  }

  // Update filter jenis ujian dan terapkan filter
  // Dipanggil oleh: exam_type_filter_dialog.dart
  // Gunakan '' untuk reset ke "Semua"
  void updateExamTypeFilter(String id) {
    state = state.copyWith(selectedExamTypeId: id);
    _applyFilters();
  }

  // Private: hitung results dari allResults berdasarkan 3 filter aktif
  void _applyFilters() {
    final query = state.searchQuery.toLowerCase();

    final filtered = state.allResults.where((result) {
      final examTitle   = result['exam_title']?.toString().toLowerCase() ?? '';
      final subjectName = result['subject_name']?.toString().toLowerCase() ?? '';
      final examTypeName = result['exam_type_name']?.toString().toLowerCase() ?? '';

      final matchesSearch = query.isEmpty ||
          examTitle.contains(query) ||
          subjectName.contains(query) ||
          examTypeName.contains(query);

      final matchesSubject = state.selectedSubject == 'Semua' ||
          result['subject_name'] == state.selectedSubject;

      final matchesExamType = state.selectedExamTypeId.isEmpty ||
          result['exam_type_id'] == state.selectedExamTypeId;

      return matchesSearch && matchesSubject && matchesExamType;
    }).toList();

    state = state.copyWith(results: filtered);
    debugPrint('[StudentResults] _applyFilters: ${filtered.length} results');
  }
}

// ══════════════════════════════════════════════════════════════
// PROVIDER
// ══════════════════════════════════════════════════════════════

final studentResultsProvider =
    StateNotifierProvider.autoDispose<StudentResultsNotifier, StudentResultsState>(
  (ref) => StudentResultsNotifier(ref),
);
