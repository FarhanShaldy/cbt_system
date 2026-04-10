# StudentResultDetailScreen Refactor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor `student_result_detail_screen.dart` (641 baris) menggunakan blueprint screen refactoring — pisahkan state/logika ke notifier dan UI ke section widgets yang terpisah.

**Architecture:** Gunakan `StateNotifierProvider.autoDispose.family<..., String>` karena notifier butuh `resultId` dari route param. Setiap section menerima `resultId` sebagai constructor param (bukan state) untuk mengakses provider family. Screen menjadi `ConsumerStatefulWidget` untuk konsistensi dengan blueprint.

**Tech Stack:** Flutter, flutter_riverpod (StateNotifier + autoDispose.family), go_router, ExamService

---

## File Structure

**Dibuat:**
- `lib/screens/student/student_result_detail/student_result_detail_notifier.dart` — State + business logic
- `lib/screens/student/student_result_detail/sections/score_overview_section.dart` — Kartu nilai + grade
- `lib/screens/student/student_result_detail/sections/exam_details_section.dart` — Tabel detail ujian
- `lib/screens/student/student_result_detail/sections/performance_analysis_section.dart` — Analisis performa
- `lib/screens/student/student_result_detail/sections/answer_review_section.dart` — Tombol review jawaban
- `lib/screens/student/student_result_detail/student_result_detail_screen.dart` — Scaffold + AppBar + susunan section
- `test/student_result_detail_notifier_test.dart` — Unit test untuk static methods

**Dimodifikasi:**
- `lib/app_router.dart` — Update import ke path folder baru

**Dihapus:**
- `lib/screens/student/student_result_detail_screen.dart` — File lama

**Dokumentasi baru:**
- `docs/Fitur/Student/student_result_detail_refactor_design.md`

---

## Task 1: Buat Folder Struktur

**Files:**
- Create: `lib/screens/student/student_result_detail/` (folder)
- Create: `lib/screens/student/student_result_detail/sections/` (folder)

- [ ] **Step 1: Buat folder struktur**

```bash
mkdir -p lib/screens/student/student_result_detail/sections
```

- [ ] **Step 2: Verifikasi folder terbuat**

```bash
ls lib/screens/student/student_result_detail/
ls lib/screens/student/student_result_detail/sections/
```

Expected: kedua folder ada (mungkin kosong).

---

## Task 2: Tulis Failing Test untuk Static Methods

**Files:**
- Create: `test/student_result_detail_notifier_test.dart`

- [ ] **Step 1: Tulis failing test**

```dart
// test/student_result_detail_notifier_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/student/student_result_detail/student_result_detail_notifier.dart';
import 'package:cbt_system/theme/app_theme.dart';

void main() {
  group('StudentResultDetailNotifier.getScoreColor', () {
    test('returns materialGreen for percentage >= 80', () {
      expect(StudentResultDetailNotifier.getScoreColor(80), AppTheme.materialGreen);
      expect(StudentResultDetailNotifier.getScoreColor(100), AppTheme.materialGreen);
      expect(StudentResultDetailNotifier.getScoreColor(80.5), AppTheme.materialGreen);
    });

    test('returns accentYellowOrange for percentage >= 75 and < 80', () {
      expect(StudentResultDetailNotifier.getScoreColor(75), AppTheme.accentYellowOrange);
      expect(StudentResultDetailNotifier.getScoreColor(79.9), AppTheme.accentYellowOrange);
    });

    test('returns materialRed for percentage < 75', () {
      expect(StudentResultDetailNotifier.getScoreColor(74.9), AppTheme.materialRed);
      expect(StudentResultDetailNotifier.getScoreColor(0), AppTheme.materialRed);
      expect(StudentResultDetailNotifier.getScoreColor(50), AppTheme.materialRed);
    });
  });

  group('StudentResultDetailNotifier.formatTimeUntil', () {
    test('returns days + hours message for duration > 24h with remaining hours', () {
      expect(
        StudentResultDetailNotifier.formatTimeUntil(const Duration(hours: 50)),
        '2 hari dan 2 jam lagi',
      );
    });

    test('returns days-only message for duration exactly 48h (no remaining hours)', () {
      expect(
        StudentResultDetailNotifier.formatTimeUntil(const Duration(hours: 48)),
        '2 hari lagi',
      );
    });

    test('returns hours message for duration < 24h', () {
      expect(
        StudentResultDetailNotifier.formatTimeUntil(const Duration(hours: 5)),
        '5 jam lagi',
      );
    });

    test('returns minutes message for duration < 1h', () {
      expect(
        StudentResultDetailNotifier.formatTimeUntil(const Duration(minutes: 30)),
        '30 menit lagi',
      );
    });
  });
}
```

- [ ] **Step 2: Jalankan test — pastikan FAIL**

```bash
flutter test test/student_result_detail_notifier_test.dart
```

Expected: Error — `student_result_detail_notifier.dart` belum ada.

---

## Task 3: Buat Notifier (State + Business Logic)

**Files:**
- Create: `lib/screens/student/student_result_detail/student_result_detail_notifier.dart`

- [ ] **Step 1: Buat file notifier**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : student_result_detail_notifier.dart
// Fungsi : State management dan business logic untuk StudentResultDetailScreen
// Provider: studentResultDetailProvider (autoDispose.family<..., String>)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/exam_service.dart';
import '../../../theme/app_theme.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class StudentResultDetailState {
  final String resultId;
  final Map<String, dynamic>? result;
  final List<Map<String, dynamic>> answers;
  final bool isLoading;
  final String? errorMessage;

  const StudentResultDetailState({
    required this.resultId,
    this.result,
    this.answers = const [],
    this.isLoading = true,
    this.errorMessage,
  });

  StudentResultDetailState copyWith({
    Map<String, dynamic>? result,
    List<Map<String, dynamic>>? answers,
    bool? isLoading,
    String? errorMessage,
  }) {
    return StudentResultDetailState(
      resultId: resultId,
      result: result ?? this.result,
      answers: answers ?? this.answers,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // null-passthrough: null = hapus error
    );
  }
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class StudentResultDetailNotifier
    extends StateNotifier<StudentResultDetailState> {
  final Ref? _ref;

  StudentResultDetailNotifier(Ref ref, String resultId)
      : _ref = ref,
        super(StudentResultDetailState(resultId: resultId)) {
    loadResultDetails();
  }

  // Constructor khusus unit test — tidak memanggil loadResultDetails(), tidak butuh Supabase
  StudentResultDetailNotifier.forTest(String resultId)
      : _ref = null,
        super(StudentResultDetailState(resultId: resultId));

  // ========= GROUP: Inisialisasi =========

  // Memuat data hasil ujian dari ExamService
  // Dipanggil otomatis saat notifier dibuat dan dari _buildErrorState retry button
  Future<void> loadResultDetails() async {
    assert(_ref != null, 'loadResultDetails requires Ref — jangan panggil dari forTest()');
    debugPrint('=== [StudentResultDetail] loadResultDetails() ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      debugPrint('[StudentResultDetail] Fetching result for: ${state.resultId}');
      final result = await ExamService.getExamResultById(state.resultId);

      if (result == null) {
        debugPrint('[StudentResultDetail] Result not found');
        state = state.copyWith(isLoading: false);
        return;
      }

      debugPrint('[StudentResultDetail] Result loaded: ${result['exams']['title']}');
      final answers =
          await ExamService.getStudentAnswers(result['exam_id'].toString());
      debugPrint('[StudentResultDetail] Loaded ${answers.length} answers');

      state = state.copyWith(
        result: result,
        answers: answers,
        isLoading: false,
      );
      debugPrint('=== [StudentResultDetail] loadResultDetails() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[StudentResultDetail] ERROR loadResultDetails: $e');
      debugPrint('[StudentResultDetail] StackTrace: $stackTrace');
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  // ========= GROUP: Review =========

  // Cek apakah review jawaban tersedia (setelah end_time atau exam Inactive)
  // Dipanggil oleh: answer_review_section.dart → ElevatedButton.onPressed
  // Return: true jika tersedia (section langsung navigasi), false jika belum tersedia
  Future<bool> checkReviewAvailability() async {
    assert(_ref != null, 'checkReviewAvailability requires Ref');
    debugPrint('=== [StudentResultDetail] checkReviewAvailability() ===');

    if (state.result == null || state.result!['exams'] == null) {
      _ref!.read(notificationProvider.notifier).showError('Data ujian tidak tersedia');
      return false;
    }

    try {
      final endTime = DateTime.parse(state.result!['exams']['end_time']);
      final examStatus = state.result!['exams']['status'] ?? 'Active';
      final now = DateTime.now();
      final isReviewAvailable =
          now.isAfter(endTime) || examStatus == 'Inactive';

      debugPrint('[StudentResultDetail] isReviewAvailable: $isReviewAvailable');

      if (!isReviewAvailable) {
        final timeUntilEnd = endTime.difference(now);
        final timeMessage = formatTimeUntil(timeUntilEnd);
        _ref!.read(notificationProvider.notifier).showWarning(
          'Review tersedia setelah ujian berakhir: $timeMessage',
        );
      }

      return isReviewAvailable;
    } catch (e, stackTrace) {
      debugPrint('[StudentResultDetail] ERROR checkReviewAvailability: $e');
      debugPrint('[StudentResultDetail] StackTrace: $stackTrace');
      _ref!.read(notificationProvider.notifier).showError(
        'Gagal mengecek ketersediaan review: ${e.toString()}',
      );
      return false;
    }
  }

  // ========= GROUP: Aksi =========

  // Berbagi hasil ujian (fitur akan dikembangkan)
  // Dipanggil oleh: student_result_detail_screen.dart → AppBar IconButton
  void shareResult() {
    assert(_ref != null, 'shareResult requires Ref');
    _ref!.read(notificationProvider.notifier).showInfo(
      'Fitur berbagi akan segera tersedia',
    );
  }

  // ========= GROUP: Helper Static =========

  // Menentukan warna score berdasarkan persentase nilai
  // Dipanggil oleh: score_overview_section.dart
  static Color getScoreColor(double percentage) {
    if (percentage >= 80) return AppTheme.materialGreen;
    if (percentage >= 75) return AppTheme.accentYellowOrange;
    return AppTheme.materialRed;
  }

  // Hitung teks waktu tersisa hingga review tersedia
  // Dipanggil oleh: checkReviewAvailability()
  static String formatTimeUntil(Duration timeUntilEnd) {
    final daysUntilEnd = timeUntilEnd.inHours ~/ 24;
    final remainingHours = timeUntilEnd.inHours % 24;

    if (daysUntilEnd > 0) {
      final hoursSuffix =
          remainingHours > 0 ? ' dan $remainingHours jam' : '';
      return '$daysUntilEnd hari$hoursSuffix lagi';
    } else if (remainingHours > 0) {
      return '$remainingHours jam lagi';
    } else {
      return '${timeUntilEnd.inMinutes} menit lagi';
    }
  }
}

// Provider definition — autoDispose.family karena butuh resultId dari route param
final studentResultDetailProvider = StateNotifierProvider.autoDispose
    .family<StudentResultDetailNotifier, StudentResultDetailState, String>(
  (ref, resultId) => StudentResultDetailNotifier(ref, resultId),
);
```

- [ ] **Step 2: Jalankan test — harus PASS**

```bash
flutter test test/student_result_detail_notifier_test.dart
```

Expected: All 7 tests PASS.

- [ ] **Step 3: dart analyze**

```bash
dart analyze lib/screens/student/student_result_detail/student_result_detail_notifier.dart
```

Expected: No issues found.

- [ ] **Step 4: Commit**

```bash
git add test/student_result_detail_notifier_test.dart
git add lib/screens/student/student_result_detail/student_result_detail_notifier.dart
git commit -m "refactor: tambah StudentResultDetailNotifier + test (Fase 1)"
```

---

## Task 4: Buat ScoreOverviewSection

**Files:**
- Create: `lib/screens/student/student_result_detail/sections/score_overview_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : score_overview_section.dart
// SECTION: Score Overview
// Fungsi : Menampilkan kartu nilai, grade, dan persentase siswa
// State  : StudentResultDetailState via studentResultDetailProvider
// Methods: StudentResultDetailNotifier.getScoreColor()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../student_result_detail_notifier.dart';

class ScoreOverviewSection extends ConsumerWidget {
  final String resultId;
  const ScoreOverviewSection({super.key, required this.resultId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(studentResultDetailProvider(resultId));
    final result = state.result!;
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    final percentage = (result['percentage'] ?? 0).toDouble();
    final grade = result['grade'] ?? 'T';
    final scoreColor = StudentResultDetailNotifier.getScoreColor(percentage);

    return Card(
      elevation: AppTheme.elevationMd,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(isSmallScreen ? 16.0 : AppTheme.spacingXl),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          gradient: LinearGradient(
            colors: [
              scoreColor.withValues(alpha: 0.1),
              scoreColor.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            Text(
              'Nilai Anda',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.8),
                fontSize: isSmallScreen ? 16 : 18,
              ),
            ),
            SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isSmallScreen ? 12.0 : AppTheme.spacingLg,
                vertical: isSmallScreen ? 6.0 : AppTheme.spacingSm,
              ),
              decoration: BoxDecoration(
                color: scoreColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
              child: Text(
                'Grade $grade (${percentage.toStringAsFixed(1)})',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppTheme.pureWhite,
                  fontWeight: FontWeight.bold,
                  fontSize: isSmallScreen ? 14 : 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: dart analyze**

```bash
dart analyze lib/screens/student/student_result_detail/sections/score_overview_section.dart
```

Expected: No issues found.

---

## Task 5: Buat ExamDetailsSection

**Files:**
- Create: `lib/screens/student/student_result_detail/sections/exam_details_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_details_section.dart
// SECTION: Exam Details
// Fungsi : Menampilkan tabel informasi detail ujian (judul, mapel, soal, waktu, dll)
// State  : StudentResultDetailState via studentResultDetailProvider
// Methods: (private) _buildDetailRow(), _formatDate(), _convertUtcToWib()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../student_result_detail_notifier.dart';

class ExamDetailsSection extends ConsumerWidget {
  final String resultId;
  const ExamDetailsSection({super.key, required this.resultId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(studentResultDetailProvider(resultId));
    final result = state.result!;
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Detail Ujian',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        Card(
          elevation: AppTheme.elevationSm,
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: Padding(
            padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
            child: Column(
              children: [
                _buildDetailRow(context, 'Judul Ujian',
                    result['exams']['title'] ?? 'Tidak Ada Judul', isSmallScreen),
                const Divider(),
                _buildDetailRow(context, 'Mata Pelajaran',
                    result['exams']['subjects']['name'] ?? 'Tidak Ada Mata Pelajaran',
                    isSmallScreen),
                const Divider(),
                _buildDetailRow(context, 'Total Soal',
                    '${result['total_questions'] ?? 0} soal', isSmallScreen),
                const Divider(),
                _buildDetailRow(context, 'Jawaban Benar',
                    '${result['correct_answers'] ?? 0} soal', isSmallScreen),
                const Divider(),
                _buildDetailRow(context, 'Jawaban Salah',
                    '${result['wrong_answers'] ?? 0} soal', isSmallScreen),
                const Divider(),
                _buildDetailRow(context, 'Tidak Dijawab',
                    '${result['unanswered_questions'] ?? 0} soal', isSmallScreen),
                const Divider(),
                _buildDetailRow(context, 'Waktu Pengerjaan',
                    '${result['time_taken_minutes'] ?? 0} menit', isSmallScreen),
                const Divider(),
                _buildDetailRow(
                    context,
                    'Tanggal Selesai',
                    _formatDate(result['completion_time'], isSmallScreen),
                    isSmallScreen),
                const Divider(),
                _buildDetailRow(
                    context,
                    'Nilai',
                    '${result['percentage']?.toStringAsFixed(1) ?? '0.0'}',
                    isSmallScreen),
                const Divider(),
                _buildDetailRow(
                    context, 'Grade', '${result['grade'] ?? 'T'}', isSmallScreen),
                const Divider(),
                _buildDetailRow(
                    context,
                    'Status Kelulusan',
                    result['passed'] == true ? 'LULUS' : 'TIDAK LULUS',
                    isSmallScreen),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(
      BuildContext context, String label, String value, bool isSmallScreen) {
    return Padding(
      padding:
          EdgeInsets.symmetric(vertical: isSmallScreen ? 4.0 : AppTheme.spacingSm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: isSmallScreen ? 11 : 14,
              ),
            ),
          ),
          const Spacer(flex: 1),
          Expanded(
            flex: 5,
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w500,
                fontSize: isSmallScreen ? 11 : 14,
              ),
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // Format date string UTC ke tampilan WIB
  // Format compact (isSmallScreen): "06/01/26 14:30"
  // Format full: "06/01/2026 14:30 WIB"
  String _formatDate(String? dateString, bool isSmallScreen) {
    if (dateString == null) return 'Tanggal tidak valid';
    try {
      final date = DateTime.parse(dateString);
      final wibTime = _convertUtcToWib(date);
      if (isSmallScreen) {
        final year2Digits = wibTime.year.toString().substring(2);
        return '${wibTime.day.toString().padLeft(2, '0')}/'
            '${wibTime.month.toString().padLeft(2, '0')}/'
            '$year2Digits '
            '${wibTime.hour.toString().padLeft(2, '0')}:'
            '${wibTime.minute.toString().padLeft(2, '0')}';
      } else {
        return '${wibTime.day.toString().padLeft(2, '0')}/'
            '${wibTime.month.toString().padLeft(2, '0')}/'
            '${wibTime.year} '
            '${wibTime.hour.toString().padLeft(2, '0')}:'
            '${wibTime.minute.toString().padLeft(2, '0')} WIB';
      }
    } catch (e) {
      return 'Tanggal tidak valid';
    }
  }

  // WIB adalah UTC+7
  DateTime _convertUtcToWib(DateTime utcDateTime) {
    return utcDateTime.add(const Duration(hours: 7));
  }
}
```

- [ ] **Step 2: dart analyze**

```bash
dart analyze lib/screens/student/student_result_detail/sections/exam_details_section.dart
```

Expected: No issues found.

---

## Task 6: Buat PerformanceAnalysisSection

**Files:**
- Create: `lib/screens/student/student_result_detail/sections/performance_analysis_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : performance_analysis_section.dart
// SECTION: Performance Analysis
// Fungsi : Menampilkan analisis performa: kartu benar/salah, progress bar, persentase
// State  : StudentResultDetailState via studentResultDetailProvider
// Methods: (private) _buildPerformanceCard()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../student_result_detail_notifier.dart';

class PerformanceAnalysisSection extends ConsumerWidget {
  final String resultId;
  const PerformanceAnalysisSection({super.key, required this.resultId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(studentResultDetailProvider(resultId));
    final result = state.result!;
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    final correct = result['correct_answers'] ?? 0;
    final wrong = result['wrong_answers'] ?? 0;
    final percentage = (result['percentage'] ?? 0).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Analisis Performa',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        Card(
          elevation: AppTheme.elevationSm,
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: Padding(
            padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildPerformanceCard(
                        context,
                        'Jawaban Benar',
                        correct.toString(),
                        Icons.check_circle,
                        AppTheme.materialGreen,
                        isSmallScreen,
                      ),
                    ),
                    SizedBox(width: isSmallScreen ? 8.0 : AppTheme.spacingMd),
                    Expanded(
                      child: _buildPerformanceCard(
                        context,
                        'Jawaban Salah',
                        wrong.toString(),
                        Icons.cancel,
                        AppTheme.materialRed,
                        isSmallScreen,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
                Container(
                  width: double.infinity,
                  height: isSmallScreen ? 6 : 8,
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: percentage / 100,
                    child: Container(
                      decoration: BoxDecoration(
                        color: percentage >= 70
                            ? AppTheme.materialGreen
                            : percentage >= 50
                                ? AppTheme.accentYellowOrange
                                : AppTheme.materialRed,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: isSmallScreen ? 4.0 : AppTheme.spacingSm),
                Text(
                  'Tingkat Keberhasilan: ${percentage.toStringAsFixed(1)}%',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                    fontSize: isSmallScreen ? 11 : 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPerformanceCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
    bool isSmallScreen,
  ) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? 8.0 : AppTheme.spacingMd),
        child: Column(
          children: [
            Icon(icon, size: isSmallScreen ? 24 : 32, color: color),
            SizedBox(height: isSmallScreen ? 4.0 : AppTheme.spacingSm),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: isSmallScreen ? 16 : 18,
              ),
            ),
            SizedBox(height: isSmallScreen ? 2.0 : AppTheme.spacingXs),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: isSmallScreen ? 9 : 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: dart analyze**

```bash
dart analyze lib/screens/student/student_result_detail/sections/performance_analysis_section.dart
```

Expected: No issues found.

---

## Task 7: Buat AnswerReviewSection

**Files:**
- Create: `lib/screens/student/student_result_detail/sections/answer_review_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : answer_review_section.dart
// SECTION: Answer Review
// Fungsi : Menampilkan tombol untuk membuka review jawaban lengkap.
//          Logika cek ketersediaan di notifier, navigasi di sini setelah return true.
// State  : StudentResultDetailState via studentResultDetailProvider
// Methods: notifier.checkReviewAvailability()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../student_result_detail_notifier.dart';

class AnswerReviewSection extends ConsumerWidget {
  final String resultId;
  const AnswerReviewSection({super.key, required this.resultId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Review Jawaban',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        SizedBox(
          width: double.infinity,
          child: Card(
            elevation: AppTheme.elevationSm,
            color: Theme.of(context).colorScheme.surfaceContainer,
            child: Padding(
              padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
              child: Column(
                children: [
                  Text(
                    'Review lengkap jawaban akan tersedia setelah periode review ujian berakhir.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: isSmallScreen ? 12 : 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final canNavigate = await ref
                          .read(studentResultDetailProvider(resultId).notifier)
                          .checkReviewAvailability();
                      if (canNavigate && context.mounted) {
                        context.go('/student/review/$resultId');
                      }
                    },
                    icon: const Icon(Icons.visibility),
                    label: const Text('Lihat Review Lengkap'),
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: isSmallScreen ? 12 : 16,
                        vertical: isSmallScreen ? 6 : 8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
```

- [ ] **Step 2: dart analyze**

```bash
dart analyze lib/screens/student/student_result_detail/sections/answer_review_section.dart
```

Expected: No issues found.

- [ ] **Step 3: Commit sections**

```bash
git add lib/screens/student/student_result_detail/sections/
git commit -m "refactor: tambah 4 section widgets StudentResultDetail (Fase 2)"
```

---

## Task 8: Buat Screen Baru

**Files:**
- Create: `lib/screens/student/student_result_detail/student_result_detail_screen.dart`

- [ ] **Step 1: Buat file screen**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : student_result_detail_screen.dart
// Fungsi : Entry point halaman Detail Hasil Ujian Siswa.
//          Hanya berisi Scaffold, AppBar, PopScope, dan susunan section.
// Provider: studentResultDetailProvider (family, resultId dari route param)
// Note   : ConsumerStatefulWidget untuk konsistensi blueprint.
//          _handleBack() membaca state.result untuk navigasi kembali ke subject.
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'student_result_detail_notifier.dart';
import 'sections/score_overview_section.dart';
import 'sections/exam_details_section.dart';
import 'sections/performance_analysis_section.dart';
import 'sections/answer_review_section.dart';

class StudentResultDetailScreen extends ConsumerStatefulWidget {
  final String resultId;
  const StudentResultDetailScreen({super.key, required this.resultId});

  @override
  ConsumerState<StudentResultDetailScreen> createState() =>
      _StudentResultDetailScreenState();
}

class _StudentResultDetailScreenState
    extends ConsumerState<StudentResultDetailScreen> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(studentResultDetailProvider(widget.resultId));
    final notifier =
        ref.read(studentResultDetailProvider(widget.resultId).notifier);

    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail Hasil'),
        leading: IconButton(
          onPressed: _handleBack,
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: notifier.shareResult,
            tooltip: 'Bagikan',
          ),
        ],
      ),
      body: _buildBody(state, notifier),
    );

    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail Hasil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: notifier.shareResult,
            tooltip: 'Bagikan',
          ),
        ],
      ),
      body: _buildBody(state, notifier),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: ResponsiveLayoutWrapper(
        mobileChild: mobileLayout,
        webChild: webLayout,
      ),
    );
  }

  // Navigasi kembali ke halaman subject jika data tersedia, atau ke results sebagai fallback
  // Blueprint Rule #11: tetap pakai PopScope + _handleBack() untuk konsistensi
  void _handleBack() {
    final state = ref.read(studentResultDetailProvider(widget.resultId));
    try {
      if (state.result != null &&
          state.result!['exams'] != null &&
          state.result!['exams']['subject_id'] != null) {
        final subjectId = state.result!['exams']['subject_id'].toString();
        debugPrint('[StudentResultDetail] Navigating back to subject: $subjectId');
        context.go('/student/courses/$subjectId');
        return;
      }
    } catch (e) {
      debugPrint('[StudentResultDetail] Error getting subject_id: $e');
    }
    debugPrint('[StudentResultDetail] Fallback: navigating to results');
    context.go('/student/results');
  }

  // Dispatch ke state yang sesuai: loading → error → not-found → content
  Widget _buildBody(
    StudentResultDetailState state,
    StudentResultDetailNotifier notifier,
  ) {
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
        ),
      );
    }

    if (state.errorMessage != null) {
      return _buildErrorState(state.errorMessage!, notifier);
    }

    if (state.result == null) {
      return _buildNotFoundState();
    }

    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScoreOverviewSection(resultId: widget.resultId),
          SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingXl),
          ExamDetailsSection(resultId: widget.resultId),
          SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingXl),
          PerformanceAnalysisSection(resultId: widget.resultId),
          SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingXl),
          AnswerReviewSection(resultId: widget.resultId),
        ],
      ),
    );
  }

  // Blueprint Rule #10: error state tetap sebagai private method di screen
  Widget _buildErrorState(String message, StudentResultDetailNotifier notifier) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppTheme.materialRed),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppTheme.materialRed,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: notifier.loadResultDetails,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  // Blueprint Rule #10: not-found state tetap sebagai private method di screen
  Widget _buildNotFoundState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.find_in_page,
              size: 64,
              color: AppTheme.navyDarkGray.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Hasil Tidak Ditemukan',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Hasil ujian yang Anda cari tidak ditemukan.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () => context.go('/student/results'),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Kembali ke Hasil'),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: dart analyze screen baru**

```bash
dart analyze lib/screens/student/student_result_detail/student_result_detail_screen.dart
```

Expected: No issues found.

- [ ] **Step 3: Commit screen baru**

```bash
git add lib/screens/student/student_result_detail/student_result_detail_screen.dart
git commit -m "refactor: tambah StudentResultDetailScreen baru dalam folder (Fase 3)"
```

---

## Task 9: Switch Router ke File Baru

**Files:**
- Modify: `lib/app_router.dart:13` — ganti import

- [ ] **Step 1: Update import di app_router.dart**

Di `lib/app_router.dart` baris 13, ganti:
```dart
import 'screens/student/student_result_detail_screen.dart';
```
menjadi:
```dart
import 'screens/student/student_result_detail/student_result_detail_screen.dart';
```

- [ ] **Step 2: dart analyze app_router.dart**

```bash
dart analyze lib/app_router.dart
```

Expected: No issues found.

- [ ] **Step 3: dart analyze seluruh project**

```bash
dart analyze lib/
```

Expected: No issues found (atau tidak ada error baru yang berkaitan dengan refactor ini).

- [ ] **Step 4: Commit router update**

```bash
git add lib/app_router.dart
git commit -m "refactor: update router ke StudentResultDetailScreen folder baru (Fase 4)"
```

---

## Task 10: Test Manual

- [ ] **Step 1: Hot restart app**

```bash
flutter run
```

- [ ] **Step 2: Test checklist manual**

```
□ Halaman Detail Hasil bisa dibuka dari halaman StudentResults
□ Data hasil termuat: nilai, grade, persentase tampil di ScoreOverviewSection
□ ExamDetailsSection: semua baris tabel tampil dengan benar
□ PerformanceAnalysisSection: kartu benar/salah + progress bar tampil
□ AnswerReviewSection: tombol "Lihat Review Lengkap" ada
□ Klik review saat ujian belum berakhir → notifikasi warning muncul dengan waktu tersisa
□ Klik review saat ujian sudah berakhir → navigasi ke /student/review/:resultId
□ Tombol Share → notifikasi info "Fitur berbagi akan segera tersedia"
□ Back button (mobile) → kembali ke subject jika data ada, atau ke results
□ Back gesture (swipe/hardware) → PopScope intercept, panggil _handleBack()
□ Error state: retry button memanggil loadResultDetails() kembali
□ Layout responsive: tampilan compact di layar < 400px
```

---

## Task 11: Dokumentasi dan Cleanup

**Files:**
- Create: `docs/Fitur/Student/student_result_detail_refactor_design.md`
- Modify: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` — tambah baris ke tabel Riwayat
- Delete: `lib/screens/student/student_result_detail_screen.dart`

- [ ] **Step 1: Buat dokumentasi fitur**

Buat file `docs/Fitur/Student/student_result_detail_refactor_design.md`:

```markdown
# StudentResultDetailScreen Refactor Design

**Tanggal:** 2026-04-10
**Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`

## Struktur Folder

```
lib/screens/student/student_result_detail/
├── student_result_detail_screen.dart       # Scaffold + AppBar + susunan section (~130 baris)
├── student_result_detail_notifier.dart     # State + business logic (~150 baris)
└── sections/
    ├── score_overview_section.dart          # Kartu nilai + grade + persentase
    ├── exam_details_section.dart            # Tabel detail ujian (11 baris data)
    ├── performance_analysis_section.dart    # Kartu benar/salah + progress bar
    └── answer_review_section.dart           # Tombol review jawaban
```

## Keputusan Desain

### Provider Family
Notifier menggunakan `autoDispose.family<..., String>` karena `resultId` berasal dari
route param dan perlu diteruskan ke provider. Setiap section menerima `resultId` sebagai
constructor param (identifier, bukan state) untuk mengakses provider instance yang tepat.

### Logika Review Availability
`checkReviewAvailability()` ada di notifier (menangani error + notification),
returns `bool`. Section yang memanggil, dan jika `true` section melakukan navigasi.
Ini memisahkan business logic (availability check) dari navigation (UI concern).

### formatDate & convertUtcToWib
Diperlakukan sebagai display-formatting utility, bukan business logic, sehingga
tetap sebagai private methods di `ExamDetailsSection` (satu-satunya konsumen).

### Static Methods yang Dapat Di-test
- `getScoreColor(double percentage)` — threshold warna berdasarkan persentase
- `formatTimeUntil(Duration)` — format teks waktu tersisa review

## File Lama
`lib/screens/student/student_result_detail_screen.dart` — dihapus setelah refactor.
```

- [ ] **Step 2: Update tabel Riwayat di blueprint**

Di `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`, tambah baris baru ke tabel Riwayat Implementasi:

```
| 2026-04-10 | StudentResultDetailScreen | Student | `docs/Fitur/Student/student_result_detail_refactor_design.md` |
```

- [ ] **Step 3: Hapus file lama**

```bash
dart analyze lib/
```

Pastikan tidak ada import ke `student_result_detail_screen.dart` lama yang tersisa.

```bash
rm lib/screens/student/student_result_detail_screen.dart
```

- [ ] **Step 4: dart analyze final**

```bash
dart analyze lib/
```

Expected: No issues found.

- [ ] **Step 5: Commit dokumentasi + cleanup**

```bash
git add docs/Fitur/Student/student_result_detail_refactor_design.md
git add docs/superpowers/Blueprints/refactoring-screen-blueprint.md
git add lib/screens/student/student_result_detail_screen.dart  # tracked deletion
git commit -m "refactor: dokumentasi + hapus file lama StudentResultDetailScreen (Fase 5)"
```

---

## Checklist Akhir

```
□ dart analyze tanpa error atau warning baru
□ Semua 7 unit test lulus (getScoreColor × 3 groups, formatTimeUntil × 4 cases)
□ Semua fitur screen lama berjalan di screen baru (test manual Fase 4)
□ File lama sudah dihapus
□ Route sudah mengarah ke file baru (dalam folder baru)
□ Dokumentasi fitur sudah ditulis di docs/Fitur/Student/
□ Tabel riwayat di blueprint sudah diupdate
□ Semua commit sudah dibuat dengan pesan yang jelas
```
