// ══════════════════════════════════════════════════════════════
// FILE   : exams_notifier.dart
// Fungsi : State management dan business logic untuk Daftar Ujian
// Provider: examsProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../theme/app_theme.dart';

// ─── State ───────────────────────────────────────────────────

class ExamsState {
  final List<Map<String, dynamic>> exams;
  final List<Map<String, dynamic>> filteredExams;
  final bool isLoading;
  final String? errorMessage;
  final String searchQuery;
  final String selectedSubject;
  final String selectedClass;
  final String selectedStatus;
  final String selectedExamType;
  final List<Map<String, dynamic>> subjects;
  final List<Map<String, dynamic>> classes;
  final List<Map<String, dynamic>> statuses;
  final List<Map<String, dynamic>> examTypes;

  const ExamsState({
    this.exams = const [],
    this.filteredExams = const [],
    this.isLoading = false,
    this.errorMessage,
    this.searchQuery = '',
    this.selectedSubject = 'Semua',
    this.selectedClass = 'Semua',
    this.selectedStatus = 'Semua',
    this.selectedExamType = 'Semua',
    this.subjects = const [],
    this.classes = const [],
    this.statuses = const [],
    this.examTypes = const [],
  });

  // PENTING: errorMessage menggunakan null-passthrough.
  // Setiap copyWith yang TIDAK ingin menghapus error HARUS sertakan:
  //   errorMessage: state.errorMessage
  ExamsState copyWith({
    List<Map<String, dynamic>>? exams,
    List<Map<String, dynamic>>? filteredExams,
    bool? isLoading,
    String? errorMessage,
    String? searchQuery,
    String? selectedSubject,
    String? selectedClass,
    String? selectedStatus,
    String? selectedExamType,
    List<Map<String, dynamic>>? subjects,
    List<Map<String, dynamic>>? classes,
    List<Map<String, dynamic>>? statuses,
    List<Map<String, dynamic>>? examTypes,
  }) {
    return ExamsState(
      exams: exams ?? this.exams,
      filteredExams: filteredExams ?? this.filteredExams,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // null = hapus error (INTENTIONAL)
      searchQuery: searchQuery ?? this.searchQuery,
      selectedSubject: selectedSubject ?? this.selectedSubject,
      selectedClass: selectedClass ?? this.selectedClass,
      selectedStatus: selectedStatus ?? this.selectedStatus,
      selectedExamType: selectedExamType ?? this.selectedExamType,
      subjects: subjects ?? this.subjects,
      classes: classes ?? this.classes,
      statuses: statuses ?? this.statuses,
      examTypes: examTypes ?? this.examTypes,
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────

class ExamsNotifier extends StateNotifier<ExamsState> {
  // ignore: unused_field
  final Ref _ref;
  static final _supabase = Supabase.instance.client;

  ExamsNotifier(this._ref) : super(const ExamsState()) {
    loadData();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat exams + filter options dari Supabase
  // Dipanggil otomatis dari constructor dan dari refresh()
  Future<void> loadData() async {
    debugPrint('=== [ExamsScreen] loadData() dipanggil ===');
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      // Fetch exams
      final examsResponse = await _supabase
          .from('exams')
          .select('''
            id,
            title,
            description,
            start_time,
            end_time,
            status,
            subjects(name),
            classes(name, grade_level),
            exam_types(name),
            created_at
          ''')
          .eq('created_by', userId)
          .order('created_at', ascending: false);

      final exams = List<Map<String, dynamic>>.from(examsResponse);

      // Fetch filter options secara paralel
      final results = await Future.wait([
        _supabase.from('subjects').select('id, name').order('name'),
        _supabase.from('classes').select('id, name').order('name'),
        _supabase.from('exam_types').select('id, name').order('name'),
      ]);

      final subjects = List<Map<String, dynamic>>.from(results[0])
        ..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
      final classes = List<Map<String, dynamic>>.from(results[1])
        ..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
      final examTypes = List<Map<String, dynamic>>.from(results[2])
        ..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

      final statuses = <Map<String, dynamic>>[
        {'id': 'Semua', 'name': 'Semua'},
        {'id': 'Active', 'name': 'Aktif'},
        {'id': 'Draft', 'name': 'Draft'},
        {'id': 'Scheduled', 'name': 'Terjadwal'},
      ];

      state = state.copyWith(
        exams: exams,
        filteredExams: exams,
        isLoading: false,
        subjects: subjects,
        classes: classes,
        statuses: statuses,
        examTypes: examTypes,
        errorMessage: null,
      );
      debugPrint('[ExamsScreen] Data berhasil dimuat: ${exams.length} ujian');
      await _loadQuestionCounts();
    } catch (e, stackTrace) {
      debugPrint('[ExamsScreen] ERROR loadData: $e');
      debugPrint('[ExamsScreen] StackTrace: $stackTrace');
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  // ========= GROUP: Question Counts =========

  // Fetch jumlah soal per ujian dan embed sebagai 'question_count' ke tiap exam map
  // Dipanggil internal setelah loadData berhasil. Non-fatal jika gagal.
  Future<void> _loadQuestionCounts() async {
    debugPrint('[ExamsScreen] _loadQuestionCounts() mulai');
    try {
      final updatedExams =
          state.exams.map((e) => Map<String, dynamic>.from(e)).toList();
      for (int i = 0; i < updatedExams.length; i++) {
        final examId = updatedExams[i]['id'];
        final response = await _supabase
            .from('questions')
            .select('id')
            .eq('exam_id', examId);
        updatedExams[i]['question_count'] = response.length;
      }
      state = state.copyWith(
          exams: updatedExams, errorMessage: state.errorMessage);
      _applyFilters();
      debugPrint('[ExamsScreen] _loadQuestionCounts() selesai');
    } catch (e, stackTrace) {
      debugPrint('[ExamsScreen] ERROR loadQuestionCounts: $e');
      debugPrint('[ExamsScreen] StackTrace: $stackTrace');
      // Non-fatal: tampilkan 0 soal
    }
  }

  // ========= GROUP: Filter & Search =========

  // Update search query dan apply filter
  // Dipanggil oleh: exams_screen.dart → _searchController listener
  void updateSearchQuery(String query) {
    state =
        state.copyWith(searchQuery: query, errorMessage: state.errorMessage);
    _applyFilters();
  }

  // Update filter subject (nama subject) dan apply filter
  // Dipanggil oleh: subject_filter_dialog.dart
  void updateSelectedSubject(String value) {
    state = state.copyWith(
        selectedSubject: value, errorMessage: state.errorMessage);
    _applyFilters();
  }

  // Update filter class (nama class) dan apply filter
  // Dipanggil oleh: class_filter_dialog.dart
  void updateSelectedClass(String value) {
    state = state.copyWith(
        selectedClass: value, errorMessage: state.errorMessage);
    _applyFilters();
  }

  // Update filter status (DB value: 'Semua'|'Active'|'Draft'|'Scheduled') dan apply filter
  // Dipanggil oleh: status_filter_dialog.dart
  void updateSelectedStatus(String value) {
    state = state.copyWith(
        selectedStatus: value, errorMessage: state.errorMessage);
    _applyFilters();
  }

  // Update filter exam type (nama exam type) dan apply filter
  // Dipanggil oleh: exam_type_filter_dialog.dart
  void updateSelectedExamType(String value) {
    state = state.copyWith(
        selectedExamType: value, errorMessage: state.errorMessage);
    _applyFilters();
  }

  // Filter state.exams → state.filteredExams berdasarkan semua kriteria aktif
  // Dipanggil setelah setiap perubahan filter atau search
  void _applyFilters() {
    final results = state.exams.where((exam) {
      final searchTerm = state.searchQuery.toLowerCase();
      if (searchTerm.isNotEmpty) {
        final title = exam['title']?.toString().toLowerCase() ?? '';
        final subject =
            exam['subjects']?['name']?.toString().toLowerCase() ?? '';
        final className =
            exam['classes']?['name']?.toString().toLowerCase() ?? '';
        final examType =
            exam['exam_types']?['name']?.toString().toLowerCase() ?? '';
        if (!title.contains(searchTerm) &&
            !subject.contains(searchTerm) &&
            !className.contains(searchTerm) &&
            !examType.contains(searchTerm)) {
          return false;
        }
      }
      if (state.selectedSubject != 'Semua') {
        final examSubject = exam['subjects']?['name']?.toString() ?? '';
        if (examSubject != state.selectedSubject) return false;
      }
      if (state.selectedClass != 'Semua') {
        final examClass = exam['classes']?['name']?.toString() ?? '';
        if (examClass != state.selectedClass) return false;
      }
      if (state.selectedStatus != 'Semua') {
        final examStatus = exam['status']?.toString() ?? '';
        if (examStatus != state.selectedStatus) return false;
      }
      if (state.selectedExamType != 'Semua') {
        final examType = exam['exam_types']?['name']?.toString() ?? '';
        if (examType != state.selectedExamType) return false;
      }
      return true;
    }).toList();

    state = state.copyWith(
        filteredExams: results, errorMessage: state.errorMessage);
  }

  // ========= GROUP: Refresh =========

  // Reload semua data. Filter aktif dipertahankan. Error state di-clear.
  // Dipanggil oleh: exam_list_section.dart → RefreshIndicator
  //                 exams_screen.dart → tombol "Coba Lagi"
  Future<void> refresh() async {
    debugPrint('=== [ExamsScreen] refresh() dipanggil ===');
    await loadData();
  }

  // ========= GROUP: Static Utilities =========

  // Konversi DB value status ke label display
  static String getExamStatusLabel(String status) {
    switch (status) {
      case 'Active':
        return 'Aktif';
      case 'Draft':
        return 'Draft';
      case 'Completed':
        return 'Selesai';
      case 'Scheduled':
        return 'Terjadwal';
      default:
        return status;
    }
  }

  // Kembalikan warna sesuai DB value status
  static Color getStatusColor(String status) {
    switch (status) {
      case 'Active':
        return AppTheme.materialGreen;
      case 'Draft':
        return AppTheme.grey500;
      case 'Completed':
        return AppTheme.materialBlue;
      case 'Scheduled':
        return AppTheme.materialOrange;
      default:
        return AppTheme.grey500;
    }
  }

  // Format UTC datetime string ke display WIB
  // isSmallScreen=true → compact 'dd/MM HH:mm'
  // isSmallScreen=false → full 'dd/MM/yyyy HH:mm WIB'
  static String formatDateTime(String? dateTimeStr, bool isSmallScreen) {
    if (dateTimeStr == null) return 'N/A';
    final dateTime = DateTime.parse(dateTimeStr);
    final wib = _convertUtcToWib(dateTime);
    final dd = wib.day.toString().padLeft(2, '0');
    final mm = wib.month.toString().padLeft(2, '0');
    final hh = wib.hour.toString().padLeft(2, '0');
    final min = wib.minute.toString().padLeft(2, '0');
    if (isSmallScreen) {
      return '$dd/$mm $hh:$min';
    } else {
      return '$dd/$mm/${wib.year} $hh:$min WIB';
    }
  }

  // Konversi UTC → WIB (UTC+7)
  static DateTime _convertUtcToWib(DateTime utc) =>
      utc.add(const Duration(hours: 7));
}

// Provider definition — autoDispose agar state bersih saat user keluar halaman
final examsProvider =
    StateNotifierProvider.autoDispose<ExamsNotifier, ExamsState>(
  (ref) => ExamsNotifier(ref),
);
