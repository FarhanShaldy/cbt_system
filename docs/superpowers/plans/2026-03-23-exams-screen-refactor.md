# ExamsScreen Refactor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor `lib/screens/teacher/exams_screen.dart` (~1090 baris) menjadi struktur modular dengan Notifier + Sections sesuai refactoring-screen-blueprint.

**Architecture:** `ExamsNotifier` mengelola semua Supabase calls dan filter logic. Screen hanya menyusun sections. Sections mengakses state via `ref.watch(examsProvider)` tanpa prop drilling (kecuali `TextEditingController` di `SearchFilterSection`).

**Tech Stack:** Flutter, flutter_riverpod (StateNotifier), supabase_flutter, go_router

**Branch:** `refactor/exams-screen`

---

## File Map

| File | Status | Tanggung Jawab |
|---|---|---|
| `lib/screens/teacher/exams/exams_notifier.dart` | CREATE | ExamsState, ExamsNotifier, examsProvider |
| `lib/screens/teacher/exams/sections/bottom_nav_section.dart` | CREATE | BottomNavigationBar currentIndex:1 |
| `lib/screens/teacher/exams/sections/exam_card.dart` | CREATE | Card widget responsif per ujian |
| `lib/screens/teacher/exams/sections/exam_list_section.dart` | CREATE | RefreshIndicator + ListView |
| `lib/screens/teacher/exams/sections/search_filter/subject_filter_dialog.dart` | CREATE | Dialog filter mata pelajaran |
| `lib/screens/teacher/exams/sections/search_filter/class_filter_dialog.dart` | CREATE | Dialog filter kelas |
| `lib/screens/teacher/exams/sections/search_filter/status_filter_dialog.dart` | CREATE | Dialog filter status |
| `lib/screens/teacher/exams/sections/search_filter/exam_type_filter_dialog.dart` | CREATE | Dialog filter jenis ujian |
| `lib/screens/teacher/exams/sections/search_filter/search_filter_section.dart` | CREATE | TextField search + 4 FilterChip |
| `lib/screens/teacher/exams/exams_screen.dart` | CREATE | Scaffold + AppBar + susun sections |
| `lib/app_router.dart` | MODIFY | Ganti import ke folder baru |
| `lib/screens/teacher/exams_screen.dart` | DELETE | File lama dihapus setelah route diverifikasi |
| `docs/Fitur/Teacher/exams_refactor_design.md` | CREATE | Feature documentation |
| `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` | MODIFY | Update tabel riwayat implementasi |

---

## Task 1: Fase 1 — Setup Folder + ExamsState + ExamsNotifier

**Files:**
- Create: `lib/screens/teacher/exams/exams_notifier.dart`

- [ ] **Step 1: Buat struktur folder**

```bash
mkdir -p "lib/screens/teacher/exams/sections/search_filter"
```

- [ ] **Step 2: Buat `exams_notifier.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exams_notifier.dart
// Fungsi : State management dan business logic untuk Daftar Ujian
// Provider: examsProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../theme/app_theme.dart';
import '../../../providers/notification_provider.dart';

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
```

> **Catatan:** Import `notification_provider.dart` ada di file tapi tidak dipakai langsung di notifier ini (error non-fatal tidak menggunakan `showError`). Jika `dart analyze` mengeluarkan warning `unused import`, hapus import tersebut.

- [ ] **Step 3: Verifikasi tidak ada error**

```bash
cd "E:\Kuliah\Repo\cbt_system" && dart analyze lib/screens/teacher/exams/
```

Expected: `No issues found!` (atau hanya warning tentang unused import notification_provider, yang bisa dihapus)

- [ ] **Step 4: Commit**

```bash
git add lib/screens/teacher/exams/exams_notifier.dart
git commit -m "feat: tambah ExamsState + ExamsNotifier (Fase 1)"
```

---

## Task 2: Fase 2a — BottomNavSection

**Files:**
- Create: `lib/screens/teacher/exams/sections/bottom_nav_section.dart`

- [ ] **Step 1: Buat `bottom_nav_section.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : bottom_nav_section.dart
// SECTION: Bottom Navigation (mobile only)
// Fungsi : BottomNavigationBar dengan 3 tab, currentIndex=1 (Ujian)
// State  : (tidak ada — hanya navigasi)
// Methods: _handleNavigation()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class BottomNavSection extends ConsumerWidget {
  const BottomNavSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BottomNavigationBar(
      currentIndex: 1, // tab Ujian
      onTap: (index) => _handleNavigation(context, index),
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_outlined),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.quiz_outlined),
          label: 'Ujian',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ],
    );
  }

  void _handleNavigation(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/teacher/dashboard');
        break;
      case 1:
        // Sudah di halaman ini
        break;
      case 2:
        context.go('/teacher/profile');
        break;
    }
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
cd "E:\Kuliah\Repo\cbt_system" && dart analyze lib/screens/teacher/exams/
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exams/sections/bottom_nav_section.dart
git commit -m "feat: tambah BottomNavSection untuk exams (Fase 2a)"
```

---

## Task 3: Fase 2b — ExamCard

**Files:**
- Create: `lib/screens/teacher/exams/sections/exam_card.dart`

- [ ] **Step 1: Buat `exam_card.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_card.dart
// SECTION: Exam Card
// Fungsi : Card widget per ujian dengan layout responsif
// State  : ExamsState via examsProvider (tidak langsung — data via constructor)
// Methods: 3 navigasi (detail, monitor, edit)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../exams_notifier.dart';

class ExamCard extends StatelessWidget {
  final Map<String, dynamic> exam;
  final bool isSmallScreen;

  const ExamCard({
    super.key,
    required this.exam,
    required this.isSmallScreen,
  });

  @override
  Widget build(BuildContext context) {
    final examId = exam['id'];
    final subject = exam['subjects']?['name'] ?? 'N/A';
    final className = exam['classes']?['name'] ?? 'N/A';
    final gradeLevel = exam['classes']?['grade_level'] ?? '';
    final examType = exam['exam_types']?['name'] ?? 'N/A';
    final questionCount = exam['question_count'] ?? 0;
    final statusDb = exam['status'] ?? 'Draft';
    final statusLabel = ExamsNotifier.getExamStatusLabel(statusDb);
    final statusColor = ExamsNotifier.getStatusColor(statusDb);
    final startTime = ExamsNotifier.formatDateTime(
        exam['start_time']?.toString(), isSmallScreen);

    return Card(
      margin: EdgeInsets.only(bottom: isSmallScreen ? 8.0 : AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () => context.go('/teacher/exams/$examId'),
        child: Padding(
          padding:
              EdgeInsets.all(isSmallScreen ? 10.0 : AppTheme.spacingMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Judul + Status Badge
              Row(
                children: [
                  Expanded(
                    child: Text(
                      exam['title'] ?? 'Tanpa Judul',
                      style:
                          Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: isSmallScreen ? 14 : 16,
                              ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: isSmallScreen ? 6 : 8),
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: isSmallScreen ? 6 : 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: statusColor.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: isSmallScreen ? 10 : 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: isSmallScreen ? 6 : AppTheme.spacingSm),

              // Deskripsi (opsional)
              if (exam['description'] != null &&
                  exam['description'].toString().isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(
                      bottom: isSmallScreen ? 6 : AppTheme.spacingSm),
                  child: Text(
                    exam['description'],
                    style:
                        Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontSize: isSmallScreen ? 12 : 14,
                            ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

              // Row 2: Subject + Class
              Row(
                children: [
                  Icon(Icons.book_outlined,
                      size: isSmallScreen ? 14 : 16,
                      color:
                          Theme.of(context).colorScheme.onSurfaceVariant),
                  SizedBox(width: isSmallScreen ? 3 : 4),
                  Flexible(
                    child: Text(
                      subject,
                      style:
                          Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                                fontSize: isSmallScreen ? 10 : 12,
                              ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: isSmallScreen ? 8 : AppTheme.spacingMd),
                  Icon(Icons.people_outline,
                      size: isSmallScreen ? 14 : 16,
                      color:
                          Theme.of(context).colorScheme.onSurfaceVariant),
                  SizedBox(width: isSmallScreen ? 3 : 4),
                  Flexible(
                    child: Text(
                      '$className (Kelas $gradeLevel)',
                      style:
                          Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                                fontSize: isSmallScreen ? 10 : 12,
                              ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: isSmallScreen ? 6 : AppTheme.spacingSm),

              // Row 3: ExamType + QuestionCount + Schedule (RESPONSIF)
              isSmallScreen
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.category_outlined,
                                size: 14,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                examType,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                        fontSize: 10),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Icon(Icons.help_outline,
                                size: 14,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant),
                            const SizedBox(width: 4),
                            Text(
                              '$questionCount soal',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                      fontSize: 10),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.schedule_outlined,
                                size: 14,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                startTime,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                        fontSize: 10),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Icon(Icons.category_outlined,
                            size: 16,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            examType,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingMd),
                        Icon(Icons.help_outline,
                            size: 16,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(
                          '$questionCount soal',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                  fontSize: 12),
                        ),
                        const Spacer(),
                        Icon(Icons.schedule_outlined,
                            size: 16,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            startTime,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
              SizedBox(height: isSmallScreen ? 6 : AppTheme.spacingSm),

              // Row 4: Tombol Monitor + Edit
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          context.go('/teacher/exams/$examId/monitor'),
                      icon: Icon(Icons.visibility,
                          size: isSmallScreen ? 14 : 16),
                      label: Text('Monitor',
                          style:
                              TextStyle(fontSize: isSmallScreen ? 11 : 14)),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(
                            vertical: isSmallScreen ? 6 : 8),
                      ),
                    ),
                  ),
                  SizedBox(width: isSmallScreen ? 6 : AppTheme.spacingSm),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          context.push('/teacher/exams/$examId/edit'),
                      icon:
                          Icon(Icons.edit, size: isSmallScreen ? 14 : 16),
                      label: Text('Edit',
                          style:
                              TextStyle(fontSize: isSmallScreen ? 11 : 14)),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(
                            vertical: isSmallScreen ? 6 : 8),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
cd "E:\Kuliah\Repo\cbt_system" && dart analyze lib/screens/teacher/exams/
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exams/sections/exam_card.dart
git commit -m "feat: tambah ExamCard widget (Fase 2b)"
```

---

## Task 4: Fase 2c — ExamListSection

**Files:**
- Create: `lib/screens/teacher/exams/sections/exam_list_section.dart`

- [ ] **Step 1: Buat `exam_list_section.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_list_section.dart
// SECTION: Exam List
// Fungsi : ListView exam cards dengan pull-to-refresh
// State  : ExamsState via examsProvider
// Methods: refresh()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exams_notifier.dart';
import 'exam_card.dart';

class ExamListSection extends ConsumerWidget {
  const ExamListSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examsProvider);
    final notifier = ref.read(examsProvider.notifier);
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: ListView.builder(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        itemCount: state.filteredExams.length,
        itemBuilder: (context, index) {
          final exam = state.filteredExams[index];
          return ExamCard(exam: exam, isSmallScreen: isSmallScreen);
        },
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
cd "E:\Kuliah\Repo\cbt_system" && dart analyze lib/screens/teacher/exams/
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exams/sections/exam_list_section.dart
git commit -m "feat: tambah ExamListSection (Fase 2c)"
```

---

## Task 5: Fase 2d — 4 Filter Dialogs

**Files:**
- Create: `lib/screens/teacher/exams/sections/search_filter/subject_filter_dialog.dart`
- Create: `lib/screens/teacher/exams/sections/search_filter/class_filter_dialog.dart`
- Create: `lib/screens/teacher/exams/sections/search_filter/status_filter_dialog.dart`
- Create: `lib/screens/teacher/exams/sections/search_filter/exam_type_filter_dialog.dart`

- [ ] **Step 1: Buat `subject_filter_dialog.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : subject_filter_dialog.dart
// SECTION: Filter Dialog — Mata Pelajaran
// Fungsi : Dialog pilih filter mata pelajaran
// State  : ExamsState via examsProvider
// Methods: updateSelectedSubject()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exams_notifier.dart';

void showSubjectFilterDialog(BuildContext context, WidgetRef ref) {
  final state = ref.read(examsProvider);
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Pilih Mata Pelajaran'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            RadioListTile<String>(
              title: const Text('Semua'),
              value: 'Semua',
              groupValue: state.selectedSubject,
              onChanged: (value) {
                ref.read(examsProvider.notifier).updateSelectedSubject(value!);
                Navigator.pop(context);
              },
            ),
            ...state.subjects.map((subject) => RadioListTile<String>(
                  title: Text(subject['name'] ?? ''),
                  value: subject['name']?.toString() ?? '',
                  groupValue: state.selectedSubject,
                  onChanged: (value) {
                    ref
                        .read(examsProvider.notifier)
                        .updateSelectedSubject(value!);
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
      ],
    ),
  );
}
```

- [ ] **Step 2: Buat `class_filter_dialog.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : class_filter_dialog.dart
// SECTION: Filter Dialog — Kelas
// Fungsi : Dialog pilih filter kelas
// State  : ExamsState via examsProvider
// Methods: updateSelectedClass()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exams_notifier.dart';

void showClassFilterDialog(BuildContext context, WidgetRef ref) {
  final state = ref.read(examsProvider);
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Pilih Kelas'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            RadioListTile<String>(
              title: const Text('Semua'),
              value: 'Semua',
              groupValue: state.selectedClass,
              onChanged: (value) {
                ref.read(examsProvider.notifier).updateSelectedClass(value!);
                Navigator.pop(context);
              },
            ),
            ...state.classes.map((classItem) => RadioListTile<String>(
                  title: Text(classItem['name'] ?? ''),
                  value: classItem['name']?.toString() ?? '',
                  groupValue: state.selectedClass,
                  onChanged: (value) {
                    ref
                        .read(examsProvider.notifier)
                        .updateSelectedClass(value!);
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
      ],
    ),
  );
}
```

- [ ] **Step 3: Buat `status_filter_dialog.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : status_filter_dialog.dart
// SECTION: Filter Dialog — Status
// Fungsi : Dialog pilih filter status ujian
// State  : ExamsState via examsProvider
// Methods: updateSelectedStatus()
// Note   : value = DB value (status['id']), label = display (status['name'])
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exams_notifier.dart';

void showStatusFilterDialog(BuildContext context, WidgetRef ref) {
  final state = ref.read(examsProvider);
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Pilih Status'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: state.statuses
              .map((status) => RadioListTile<String>(
                    title: Text(status['name'] ?? ''),
                    value: status['id']?.toString() ?? '',   // DB value
                    groupValue: state.selectedStatus,
                    onChanged: (value) {
                      ref
                          .read(examsProvider.notifier)
                          .updateSelectedStatus(value!);
                      Navigator.pop(context);
                    },
                  ))
              .toList(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
      ],
    ),
  );
}
```

- [ ] **Step 4: Buat `exam_type_filter_dialog.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_type_filter_dialog.dart
// SECTION: Filter Dialog — Jenis Ujian
// Fungsi : Dialog pilih filter jenis ujian
// State  : ExamsState via examsProvider
// Methods: updateSelectedExamType()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exams_notifier.dart';

void showExamTypeFilterDialog(BuildContext context, WidgetRef ref) {
  final state = ref.read(examsProvider);
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Pilih Jenis Ujian'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            RadioListTile<String>(
              title: const Text('Semua'),
              value: 'Semua',
              groupValue: state.selectedExamType,
              onChanged: (value) {
                ref
                    .read(examsProvider.notifier)
                    .updateSelectedExamType(value!);
                Navigator.pop(context);
              },
            ),
            ...state.examTypes.map((examType) => RadioListTile<String>(
                  title: Text(examType['name'] ?? ''),
                  value: examType['name']?.toString() ?? '',
                  groupValue: state.selectedExamType,
                  onChanged: (value) {
                    ref
                        .read(examsProvider.notifier)
                        .updateSelectedExamType(value!);
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
      ],
    ),
  );
}
```

- [ ] **Step 5: Verifikasi**

```bash
cd "E:\Kuliah\Repo\cbt_system" && dart analyze lib/screens/teacher/exams/
```

Expected: `No issues found!`

- [ ] **Step 6: Commit**

```bash
git add lib/screens/teacher/exams/sections/search_filter/
git commit -m "feat: tambah 4 filter dialogs (Fase 2d)"
```

---

## Task 6: Fase 2e — SearchFilterSection

**Files:**
- Create: `lib/screens/teacher/exams/sections/search_filter/search_filter_section.dart`

- [ ] **Step 1: Buat `search_filter_section.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : search_filter_section.dart
// SECTION: Search & Filter
// Fungsi : TextField pencarian + 4 FilterChip untuk filter ujian
// State  : ExamsState via examsProvider
// Methods: updateSearchQuery(), showXxxFilterDialog()
// Note   : searchController diterima sebagai parameter (UI state,
//          bukan business state) — pengecualian rule 3 yang justified
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exams_notifier.dart';
import 'subject_filter_dialog.dart';
import 'class_filter_dialog.dart';
import 'status_filter_dialog.dart';
import 'exam_type_filter_dialog.dart';

class SearchFilterSection extends ConsumerWidget {
  final TextEditingController searchController;

  const SearchFilterSection({
    super.key,
    required this.searchController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examsProvider);
    final notifier = ref.read(examsProvider.notifier);

    // Resolve status display name dari DB value
    final statusDisplayName = state.statuses
        .firstWhere(
          (s) => s['id'] == state.selectedStatus,
          orElse: () => {'name': state.selectedStatus},
        )['name']
        ?.toString() ?? state.selectedStatus;

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        boxShadow: [
          BoxShadow(
            color: AppTheme.grey500.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search TextField
          TextField(
            controller: searchController,
            onChanged: notifier.updateSearchQuery,
            decoration: InputDecoration(
              hintText:
                  'Cari ujian berdasarkan nama, mata pelajaran, kelas, atau jenis ujian...',
              hintStyle: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
              prefixIcon: Icon(Icons.search,
                  color: Theme.of(context).colorScheme.primary),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        searchController.clear();
                        notifier.updateSearchQuery('');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.grey300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.primaryBlue),
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainer,
            ),
          ),
          const SizedBox(height: 16),

          // Filter Chips (urutan: Subject → Class → ExamType → Status)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Subject filter
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Mata Pelajaran: ${state.selectedSubject}'),
                    selected: true,
                    onSelected: (_) =>
                        showSubjectFilterDialog(context, ref),
                    backgroundColor:
                        Theme.of(context).colorScheme.surfaceContainer,
                    selectedColor: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.2),
                    checkmarkColor:
                        Theme.of(context).colorScheme.primary,
                  ),
                ),
                // Class filter
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Kelas: ${state.selectedClass}'),
                    selected: true,
                    onSelected: (_) => showClassFilterDialog(context, ref),
                    backgroundColor:
                        Theme.of(context).colorScheme.surfaceContainer,
                    selectedColor: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.2),
                    checkmarkColor:
                        Theme.of(context).colorScheme.primary,
                  ),
                ),
                // ExamType filter
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label:
                        Text('Jenis Ujian: ${state.selectedExamType}'),
                    selected: true,
                    onSelected: (_) =>
                        showExamTypeFilterDialog(context, ref),
                    backgroundColor:
                        Theme.of(context).colorScheme.surfaceContainer,
                    selectedColor: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.2),
                    checkmarkColor:
                        Theme.of(context).colorScheme.primary,
                  ),
                ),
                // Status filter
                FilterChip(
                  label: Text('Status: $statusDisplayName'),
                  selected: true,
                  onSelected: (_) => showStatusFilterDialog(context, ref),
                  backgroundColor:
                      Theme.of(context).colorScheme.surfaceContainer,
                  selectedColor: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.2),
                  checkmarkColor: Theme.of(context).colorScheme.primary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
cd "E:\Kuliah\Repo\cbt_system" && dart analyze lib/screens/teacher/exams/
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exams/sections/search_filter/search_filter_section.dart
git commit -m "feat: tambah SearchFilterSection (Fase 2e)"
```

---

## Task 7: Fase 3 — ExamsScreen Baru

**Files:**
- Create: `lib/screens/teacher/exams/exams_screen.dart`

- [ ] **Step 1: Buat `exams_screen.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exams_screen.dart
// Fungsi : Entry point halaman Daftar Ujian
//          Hanya berisi Scaffold, AppBar, dan susunan sections
// Provider: examsProvider
// Note   : _searchController dideklarasikan di sini karena UI state,
//          bukan business state
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'exams_notifier.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/exam_list_section.dart';
import 'sections/search_filter/search_filter_section.dart';

class TeacherExamsScreen extends ConsumerStatefulWidget {
  const TeacherExamsScreen({super.key});

  @override
  ConsumerState<TeacherExamsScreen> createState() =>
      _TeacherExamsScreenState();
}

class _TeacherExamsScreenState extends ConsumerState<TeacherExamsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      ref
          .read(examsProvider.notifier)
          .updateSearchQuery(_searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(examsProvider);

    final body = _buildBody(context, state);

    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Ujian'),
      ),
      body: body,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/teacher/exams/create'),
        icon: const Icon(Icons.add),
        label: const Text('Buat Ujian'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
      ),
      bottomNavigationBar: const BottomNavSection(),
    );

    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Ujian'),
      ),
      body: body,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/teacher/exams/create'),
        icon: const Icon(Icons.add),
        label: const Text('Buat Ujian'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
      ),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
    );
  }

  Widget _buildBody(BuildContext context, ExamsState state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return _buildErrorState(context, state.errorMessage!);
    }

    if (state.filteredExams.isEmpty) {
      return Column(
        children: [
          SearchFilterSection(searchController: _searchController),
          const SizedBox(height: 16),
          Expanded(child: _buildEmptyState(context, state)),
        ],
      );
    }

    return Column(
      children: [
        SearchFilterSection(searchController: _searchController),
        const Expanded(child: ExamListSection()),
      ],
    );
  }

  // Error state dengan tombol retry
  Widget _buildErrorState(BuildContext context, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 16),
          Text(
            'Terjadi Kesalahan',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => ref.read(examsProvider.notifier).refresh(),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  // Empty state: dua sub-case berdasarkan apakah exams kosong atau hanya filter kosong
  Widget _buildEmptyState(BuildContext context, ExamsState state) {
    final isEmpty = state.exams.isEmpty;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isEmpty ? Icons.quiz_outlined : Icons.search_off,
            size: 64,
            color: Theme.of(context)
                .colorScheme
                .onSurface
                .withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            isEmpty ? 'Belum Ada Ujian' : 'Tidak Ada Ujian Ditemukan',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            isEmpty
                ? 'Buat ujian pertama Anda untuk memulai'
                : 'Coba ubah filter atau kata kunci pencarian',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          if (isEmpty) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => context.push('/teacher/exams/create'),
              icon: const Icon(Icons.add),
              label: const Text('Buat Ujian Baru'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: AppTheme.pureWhite,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
cd "E:\Kuliah\Repo\cbt_system" && dart analyze lib/screens/teacher/exams/
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exams/exams_screen.dart
git commit -m "feat: tambah ExamsScreen baru dalam folder modular (Fase 3)"
```

---

## Task 8: Fase 4 — Update Router & Test Manual

**Files:**
- Modify: `lib/app_router.dart:20`

- [ ] **Step 1: Update import di `app_router.dart`**

Ganti baris 20:
```dart
// SEBELUM
import 'screens/teacher/exams_screen.dart';

// SESUDAH
import 'screens/teacher/exams/exams_screen.dart';
```

Class name `TeacherExamsScreen` tidak berubah, jadi baris 236 tidak perlu diubah.

- [ ] **Step 2: Verifikasi seluruh project**

```bash
cd "E:\Kuliah\Repo\cbt_system" && dart analyze lib/
```

Expected: `No issues found!` (atau hanya warning yang sudah ada sebelum refactor)

- [ ] **Step 3: Commit**

```bash
git add lib/app_router.dart
git commit -m "feat: update router ke ExamsScreen folder baru (Fase 4)"
```

- [ ] **Step 4: Test manual (lakukan sendiri)**

Jalankan app dan verifikasi:
- [ ] Halaman `/teacher/exams` bisa dibuka
- [ ] Data ujian termuat (spinner muncul lalu daftar ujian tampil)
- [ ] Search field berfungsi (ketik → list ter-filter)
- [ ] Filter "Mata Pelajaran" berfungsi (tap chip → dialog → pilih → list ter-filter)
- [ ] Filter "Kelas" berfungsi
- [ ] Filter "Jenis Ujian" berfungsi
- [ ] Filter "Status" berfungsi
- [ ] Tap card ujian → navigasi ke halaman detail
- [ ] Tap "Monitor" → navigasi ke halaman monitor
- [ ] Tap "Edit" → navigasi ke halaman edit
- [ ] Pull-to-refresh → data reload
- [ ] FAB "Buat Ujian" → navigasi ke halaman buat ujian
- [ ] Bottom nav: tap Dashboard → `/teacher/dashboard`, tap Profile → `/teacher/profile`
- [ ] Simulasi error (matikan internet) → error state muncul → "Coba Lagi" berfungsi

---

## Task 9: Fase 5 — Cleanup, Docs, Blueprint History

**Files:**
- Delete: `lib/screens/teacher/exams_screen.dart`
- Create: `docs/Fitur/Teacher/exams_refactor_design.md`
- Modify: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`

- [ ] **Step 1: Verifikasi route baru berjalan normal** (sudah dilakukan di Task 8)

- [ ] **Step 2: Hapus file lama**

```bash
rm "lib/screens/teacher/exams_screen.dart"
```

- [ ] **Step 3: Verifikasi tidak ada import yang rusak**

```bash
cd "E:\Kuliah\Repo\cbt_system" && dart analyze lib/
```

Expected: `No issues found!`

- [ ] **Step 4: Tulis feature doc**

Buat file `docs/Fitur/Teacher/exams_refactor_design.md` dengan konten:

```markdown
# ExamsScreen Refactor Design

**Tanggal:** 2026-03-23
**Spec:** `docs/superpowers/specs/2026-03-23-exams-screen-refactor-design.md`

## Perubahan

File lama `lib/screens/teacher/exams_screen.dart` (~1090 baris) dipecah menjadi:

```
lib/screens/teacher/exams/
├── exams_screen.dart           # ~150 baris
├── exams_notifier.dart         # ~300 baris
└── sections/
    ├── bottom_nav_section.dart
    ├── exam_list_section.dart
    ├── exam_card.dart
    └── search_filter/
        ├── search_filter_section.dart
        ├── subject_filter_dialog.dart
        ├── class_filter_dialog.dart
        ├── status_filter_dialog.dart
        └── exam_type_filter_dialog.dart
```

## Keputusan Desain

- `selectedStatus` menyimpan DB value ('Active', 'Draft', dll) — bukan display name. Menyederhanakan logika filter.
- `loadData()` juga reload filter options saat refresh (improvement dari original yang hanya reload exams).
- `TextEditingController` tetap di screen (UI state), bukan di notifier.
- Tidak ada `_handleBack()` — screen read-only tanpa data entry.
```

- [ ] **Step 5: Update tabel riwayat di blueprint**

Di `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`, tambahkan baris baru ke tabel Riwayat Implementasi:

```
| 2026-03-23 | ExamsScreen | Teacher | `docs/Fitur/Teacher/exams_refactor_design.md` |
```

- [ ] **Step 6: Commit semua**

```bash
git add docs/Fitur/Teacher/exams_refactor_design.md
git add docs/superpowers/Blueprints/refactoring-screen-blueprint.md
git commit -m "feat: docs, hapus file lama exams_screen (Fase 5)"
```

---

## Checklist Selesai

- [ ] `dart analyze lib/` tanpa error/warning baru
- [ ] Semua fitur berjalan: search, 4 filter, load, navigasi, refresh
- [ ] File lama `lib/screens/teacher/exams_screen.dart` sudah dihapus
- [ ] Router mengarah ke `lib/screens/teacher/exams/exams_screen.dart`
- [ ] Feature doc ditulis di `docs/Fitur/Teacher/exams_refactor_design.md`
- [ ] Tabel riwayat di blueprint sudah diupdate
