// ══════════════════════════════════════════════════════════════
// FILE   : exam_list_notifier.dart
// Fungsi : State management dan business logic untuk ExamListScreen
// Provider: examListProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/auth_service.dart';
import '../../../services/student/student_exam_service.dart';
import '../../../services/student/student_result_service.dart';
import '../../../services/exam_lookup_service.dart';
import '../../../providers/notification_provider.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class ExamListState {
  final List<Map<String, dynamic>> allExams;
  final List<Map<String, dynamic>> filteredExams;
  final List<Map<String, dynamic>> subjects;
  final List<Map<String, dynamic>> examTypes;
  final Map<String, dynamic>? studentClass;
  final Map<String, String> completedExamResultIds;
  final String selectedSubject;
  final String selectedExamType;
  final String searchQuery;
  final bool isLoading;
  final String? errorMessage;

  const ExamListState({
    this.allExams = const [],
    this.filteredExams = const [],
    this.subjects = const [],
    this.examTypes = const [],
    this.studentClass,
    this.completedExamResultIds = const {},
    this.selectedSubject = 'Semua',
    this.selectedExamType = 'Semua',
    this.searchQuery = '',
    this.isLoading = false,
    this.errorMessage,
  });

  ExamListState copyWith({
    List<Map<String, dynamic>>? allExams,
    List<Map<String, dynamic>>? filteredExams,
    List<Map<String, dynamic>>? subjects,
    List<Map<String, dynamic>>? examTypes,
    Map<String, dynamic>? studentClass,
    Map<String, String>? completedExamResultIds,
    String? selectedSubject,
    String? selectedExamType,
    String? searchQuery,
    bool? isLoading,
    String? errorMessage,
  }) {
    return ExamListState(
      allExams: allExams ?? this.allExams,
      filteredExams: filteredExams ?? this.filteredExams,
      subjects: subjects ?? this.subjects,
      examTypes: examTypes ?? this.examTypes,
      studentClass: studentClass,                           // null-passthrough — intentional
      completedExamResultIds: completedExamResultIds ?? this.completedExamResultIds,
      selectedSubject: selectedSubject ?? this.selectedSubject,
      selectedExamType: selectedExamType ?? this.selectedExamType,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,                           // null-passthrough — intentional
    );
  }
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class ExamListNotifier extends StateNotifier<ExamListState> {
  final Ref? _ref;

  ExamListNotifier(Ref ref)
      : _ref = ref,
        super(const ExamListState()) {
    loadData();
  }

  // Constructor khusus unit test — tidak memanggil loadData(), tidak butuh Supabase
  ExamListNotifier.forTest()
      : _ref = null,
        super(const ExamListState());

  // ========= GROUP: Inisialisasi =========

  // Memuat semua data exam list secara paralel, lalu batch-fetch completedExamResultIds
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadData() async {
    assert(_ref != null, 'loadData requires Ref — jangan panggil dari forTest()');
    debugPrint('=== [ExamList] loadData() ===');
    // Preserve studentClass — cegah flash "Belum Ada Kelas" saat load/refresh
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      studentClass: state.studentClass,
    );

    try {
      // Jalankan 4 requests secara paralel via Future.wait()
      // Jika salah satu gagal, exception langsung diteruskan ke catch block (fatal)
      final results = await Future.wait([
        StudentExamService.getAvailableExams(),
        ExamLookupService.getSubjects(),
        ExamLookupService.getExamTypes(),
        AuthService.getStudentClass(),
      ]);

      final rawExams = results[0] as List<Map<String, dynamic>>;
      final subjects = results[1] as List<Map<String, dynamic>>;
      final examTypes = results[2] as List<Map<String, dynamic>>;
      final classInfo = results[3] as Map<String, dynamic>?;

      // Filter: sembunyikan Inactive yang sudah >24 jam setelah end_time
      final now = DateTime.now();
      final allExams = rawExams.where((exam) {
        final status = exam['status'];
        if (status != 'Inactive') return true;
        final endTime = DateTime.parse(exam['end_time'] as String);
        return now.difference(endTime).inHours <= 24;
      }).toList();

      debugPrint('[ExamList] Exams setelah filter Inactive: ${allExams.length} (dari ${rawExams.length})');

      // Batch-fetch completed exams — NON-FATAL (try/catch tersendiri)
      // Jika gagal: fallback ke {}, card tampil seolah belum dikerjakan (acceptable UX)
      Map<String, String> completedMap = {};
      try {
        final examIds = allExams.map((e) => e['id'] as String).toList();
        completedMap = await StudentResultService.getCompletedExamResultIds(examIds);
        debugPrint('[ExamList] Completed exams: ${completedMap.length}');
      } catch (e) {
        debugPrint('[ExamList] getCompletedExamResultIds gagal, fallback ke {}: $e');
      }

      state = state.copyWith(
        allExams: allExams,
        subjects: subjects,
        examTypes: examTypes,
        studentClass: classInfo,
        completedExamResultIds: completedMap,
        isLoading: false,
      );

      _applyFilters();
      debugPrint('[ExamList] loadData() SELESAI');
    } catch (e, stackTrace) {
      debugPrint('[ExamList] ERROR loadData: $e');
      debugPrint('[ExamList] StackTrace: $stackTrace');
      _ref?.read(notificationProvider.notifier).showError('Gagal memuat data ujian');
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
        studentClass: state.studentClass, // preserve — jangan clear saat error
      );
    }
  }

  // Refresh: reload data, pertahankan semua filter aktif
  // Dipanggil oleh: exam_list_screen.dart → RefreshIndicator + tombol "Coba Lagi"
  Future<void> refresh() async {
    await loadData();
  }

  // ========= GROUP: Filter =========

  // Update query pencarian dan terapkan filter
  // Dipanggil oleh: exam_list_screen.dart → _searchController listener
  void updateSearchQuery(String query) {
    state = state.copyWith(searchQuery: query, studentClass: state.studentClass);
    _applyFilters();
  }

  // Update filter mata pelajaran dan terapkan filter
  // Dipanggil oleh: subject_filter_dialog.dart
  void updateSelectedSubject(String subject) {
    state = state.copyWith(selectedSubject: subject, studentClass: state.studentClass);
    _applyFilters();
  }

  // Update filter jenis ujian dan terapkan filter
  // Dipanggil oleh: exam_type_filter_dialog.dart
  void updateSelectedExamType(String examType) {
    state = state.copyWith(selectedExamType: examType, studentClass: state.studentClass);
    _applyFilters();
  }

  // Private: filter allExams → filteredExams berdasarkan search + subject + examType
  void _applyFilters() {
    final query = state.searchQuery.toLowerCase();
    final filtered = state.allExams.where((exam) {
      final matchesSearch = query.isEmpty ||
          exam['title']?.toString().toLowerCase().contains(query) == true ||
          exam['subjects']?['name']?.toString().toLowerCase().contains(query) == true ||
          exam['exam_types']?['name']?.toString().toLowerCase().contains(query) == true;

      final matchesSubject = state.selectedSubject == 'Semua' ||
          exam['subjects']?['name'] == state.selectedSubject;

      final matchesExamType = state.selectedExamType == 'Semua' ||
          exam['exam_types']?['name'] == state.selectedExamType;

      return matchesSearch && matchesSubject && matchesExamType;
    }).toList();

    // Preserve studentClass — wajib karena null-passthrough
    state = state.copyWith(filteredExams: filtered, studentClass: state.studentClass);
    debugPrint('[ExamList] Filtered exams: ${filtered.length}');
  }

  // ========= GROUP: Helper =========

  // Format UTC DateTime ke tampilan WIB dd/MM/yyyy HH:mm WIB
  // Dipanggil oleh: exam_card.dart
  static String formatDateTime(DateTime dateTime) {
    final wib = _convertUtcToWib(dateTime);
    return '${wib.day.toString().padLeft(2, '0')}/'
        '${wib.month.toString().padLeft(2, '0')}/'
        '${wib.year} '
        '${wib.hour.toString().padLeft(2, '0')}:'
        '${wib.minute.toString().padLeft(2, '0')} WIB';
  }

  // Konversi UTC DateTime ke WIB (UTC+7)
  // Dipanggil oleh: formatDateTime()
  static DateTime _convertUtcToWib(DateTime utcDateTime) {
    return utcDateTime.add(const Duration(hours: 7));
  }
}

// ══════════════════════════════════════════════════════════════
// PROVIDER
// ══════════════════════════════════════════════════════════════

final examListProvider =
    StateNotifierProvider.autoDispose<ExamListNotifier, ExamListState>(
  (ref) => ExamListNotifier(ref),
);
