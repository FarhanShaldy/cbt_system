# StudentDashboardScreen Refactor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor `student_dashboard_screen.dart` (922 baris, `setState`-based) ke struktur folder modular dengan Riverpod `StateNotifier`, sekaligus memperbaiki N+1 query pada exam card.

**Architecture:** Ikuti blueprint `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` — semua state & business logic di `DashboardNotifier`, screen hanya berisi UI struktural, section widgets akses state langsung via `ref.watch`. Fix N+1: batch-fetch `completedExamResultIds` (Map examId→resultId) di notifier saat load, sehingga `ExamCard` tidak perlu `FutureBuilder`.

**Tech Stack:** Flutter, Riverpod (`StateNotifierProvider.autoDispose`), GoRouter, Supabase Flutter, `flutter_test`

**Spec:** `docs/superpowers/specs/2026-03-29-student-dashboard-refactor-design.md`

---

## File Map

**Tambah:**
- `lib/screens/student/dashboard/dashboard_notifier.dart` — `DashboardState` + `DashboardNotifier` + `dashboardProvider`
- `lib/screens/student/dashboard/dashboard_screen.dart` — Entry point, Scaffold + sections
- `lib/screens/student/dashboard/sections/welcome_section.dart`
- `lib/screens/student/dashboard/sections/quick_stats_section.dart`
- `lib/screens/student/dashboard/sections/bottom_nav_section.dart`
- `lib/screens/student/dashboard/sections/available_exams/available_exams_section.dart`
- `lib/screens/student/dashboard/sections/available_exams/exam_card.dart`
- `lib/screens/student/dashboard/sections/recent_results/recent_results_section.dart`
- `lib/screens/student/dashboard/sections/recent_results/result_card.dart`
- `test/student_dashboard_notifier_test.dart`
- `docs/Fitur/Student/student_dashboard_refactor_design.md`

**Modifikasi:**
- `lib/services/exam_service.dart` — tambah `getCompletedExamResultIds()`
- `lib/app_router.dart` — ganti import + builder ke `DashboardScreen`

**Hapus:**
- `lib/screens/student/student_dashboard_screen.dart`

---

## Task 1: Tambah `getCompletedExamResultIds` ke ExamService

> ⚠️ **BLOCKING DEPENDENCY** — Task 2 (`dashboard_notifier.dart`) tidak bisa dikompilasi tanpa method ini. Selesaikan dan commit Task 1 sebelum mulai Task 2.

**Files:**
- Modify: `lib/services/exam_service.dart`

- [ ] **Step 1: Buka `exam_service.dart` dan temukan `getExamResult()` (sekitar baris 293) sebagai referensi pola query**

- [ ] **Step 2: Tambah method `getCompletedExamResultIds` setelah `getExamResult()`**

Sisipkan setelah baris penutup `}` dari `getExamResult()`:

```dart
  // Batch-check exam mana saja yang sudah dikerjakan oleh siswa saat ini
  // Return: Map examId → resultId (student_results.id)
  // Dipanggil oleh: dashboard_notifier.dart → loadDashboardData()
  static Future<Map<String, String>> getCompletedExamResultIds(
      List<String> examIds) async {
    try {
      if (examIds.isEmpty) return {};

      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      debugPrint('=== [ExamService] getCompletedExamResultIds() ===');
      debugPrint('[ExamService] Checking ${examIds.length} exam IDs');

      final response = await _supabase
          .from('student_results')
          .select('id, exam_id')
          .eq('student_id', userId)
          .inFilter('exam_id', examIds);

      final resultMap = <String, String>{
        for (final row in response as List<dynamic>)
          row['exam_id'] as String: row['id'] as String,
      };

      debugPrint('[ExamService] Completed exams: ${resultMap.length}');
      return resultMap;
    } catch (e, stackTrace) {
      debugPrint('[ExamService] ERROR getCompletedExamResultIds: $e');
      debugPrint('[ExamService] StackTrace: $stackTrace');
      return {};
    }
  }
```

- [ ] **Step 3: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && dart analyze lib/services/exam_service.dart
```

Expected: `No issues found!`

- [ ] **Step 4: Commit**

```bash
git add lib/services/exam_service.dart
git commit -m "feat: tambah getCompletedExamResultIds ke ExamService"
```

---

## Task 2: Buat Folder Struktur + `dashboard_notifier.dart` + Tests

**Files:**
- Create: `lib/screens/student/dashboard/dashboard_notifier.dart`
- Create: `test/student_dashboard_notifier_test.dart`

- [ ] **Step 1: Buat folder struktur**

```bash
mkdir -p "E:/Kuliah/Repo/cbt_system/lib/screens/student/dashboard/sections/available_exams"
mkdir -p "E:/Kuliah/Repo/cbt_system/lib/screens/student/dashboard/sections/recent_results"
mkdir -p "E:/Kuliah/Repo/cbt_system/docs/Fitur/Student"
```

- [ ] **Step 2: Buat `dashboard_notifier.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : dashboard_notifier.dart
// Fungsi : State management dan business logic untuk StudentDashboard
// Provider: dashboardProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/auth_service.dart';
import '../../../services/exam_service.dart';
import '../../../providers/notification_provider.dart';
import '../../../theme/app_theme.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class DashboardState {
  final List<Map<String, dynamic>> availableExams;
  final List<Map<String, dynamic>> recentResults;
  final Map<String, dynamic>? studentClass;
  final Map<String, dynamic>? studentProgress;
  final Map<String, String> completedExamResultIds; // examId → resultId
  final bool isLoading;
  final String? errorMessage;

  const DashboardState({
    this.availableExams = const [],
    this.recentResults = const [],
    this.studentClass,
    this.studentProgress,
    this.completedExamResultIds = const {},
    this.isLoading = false,
    this.errorMessage,
  });

  DashboardState copyWith({
    List<Map<String, dynamic>>? availableExams,
    List<Map<String, dynamic>>? recentResults,
    Map<String, dynamic>? studentClass,
    Map<String, dynamic>? studentProgress,
    Map<String, String>? completedExamResultIds,
    bool? isLoading,
    String? errorMessage,
  }) {
    return DashboardState(
      availableExams: availableExams ?? this.availableExams,
      recentResults: recentResults ?? this.recentResults,
      studentClass: studentClass,             // null → reset (intentional)
      studentProgress: studentProgress,       // null → reset (intentional)
      completedExamResultIds: completedExamResultIds ?? this.completedExamResultIds,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,             // null → hapus error (intentional)
    );
  }
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class DashboardNotifier extends StateNotifier<DashboardState> {
  final Ref? _ref;

  DashboardNotifier(Ref ref)
      : _ref = ref,
        super(const DashboardState()) {
    loadDashboardData();
  }

  // Constructor khusus unit test — tidak memanggil loadDashboardData(), tidak butuh Supabase
  DashboardNotifier.forTest()
      : _ref = null,
        super(const DashboardState());

  // ========= GROUP: Inisialisasi =========

  // Memuat semua data dashboard secara paralel, lalu batch-fetch completedExamResultIds
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadDashboardData() async {
    debugPrint('=== [StudentDashboard] loadDashboardData() ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      // Jalankan 4 requests secara paralel via Future.wait()
      // Jika salah satu gagal, exception langsung diteruskan ke catch block
      final results = await Future.wait([
        ExamService.getAvailableExams(),
        ExamService.getRecentStudentResults(),
        AuthService.getStudentClass(),
        ExamService.getStudentProgress(),
      ]);
      final allExams = results[0] as List<Map<String, dynamic>>;
      final recentResults = results[1] as List<Map<String, dynamic>>;
      final classInfo = results[2] as Map<String, dynamic>?;
      final progress = results[3] as Map<String, dynamic>?;

      // Filter hanya ujian aktif dan terjadwal
      final filteredExams = allExams.where((exam) {
        final status = exam['status']?.toString().toLowerCase();
        return status == 'scheduled' || status == 'active';
      }).toList();

      debugPrint('[StudentDashboard] Ujian tersedia setelah filter: ${filteredExams.length}');

      // Sequential setelah parallel — batch-fetch completed exams
      // (bergantung pada filteredExams, tidak bisa diparalelkan)
      final examIds = filteredExams.map((e) => e['id'] as String).toList();
      final completedMap = await ExamService.getCompletedExamResultIds(examIds);

      debugPrint('[StudentDashboard] Data berhasil dimuat');
      state = state.copyWith(
        availableExams: filteredExams,
        recentResults: recentResults,
        studentClass: classInfo,
        studentProgress: progress,
        completedExamResultIds: completedMap,
        isLoading: false,
      );
    } catch (e, stackTrace) {
      debugPrint('[StudentDashboard] ERROR loadDashboardData: $e');
      debugPrint('[StudentDashboard] StackTrace: $stackTrace');
      _ref?.read(notificationProvider.notifier).showError('Gagal memuat data dashboard');
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  // ========= GROUP: Helper =========

  // Kembalikan Color berdasarkan rata-rata nilai
  // Dipanggil oleh: quick_stats_section.dart
  Color getAverageScoreColor() {
    final averageScore = state.studentProgress?['average_score'];
    if (averageScore == null) return AppTheme.materialRed;
    final score = double.tryParse(averageScore.toString()) ?? 0.0;
    if (score >= 80) return AppTheme.materialGreen;
    if (score >= 75) return AppTheme.accentYellowOrange;
    return AppTheme.materialRed;
  }

  // Kembalikan nama kelas siswa
  // Dipanggil oleh: welcome_section.dart
  String getUserClass() {
    return state.studentClass?['name'] ?? 'Loading...';
  }

  // Format tanggal dari UTC string ke tampilan WIB dd/MM/yyyy
  // Dipanggil oleh: recent_results/result_card.dart
  String formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final wib = date.add(const Duration(hours: 7)); // UTC → WIB
      return '${wib.day.toString().padLeft(2, '0')}/'
          '${wib.month.toString().padLeft(2, '0')}/'
          '${wib.year}';
    } catch (e) {
      return 'Tanggal tidak valid';
    }
  }

  // Kembalikan sapaan berdasarkan jam lokal
  // Menerima local DateTime (bukan UTC) — panggil dengan DateTime.now()
  // Dipanggil oleh: welcome_section.dart
  String getGreeting(DateTime dt) {
    final hour = dt.hour;
    if (hour < 12) return 'Selamat Pagi,';
    if (hour < 15) return 'Selamat Siang,';
    if (hour < 18) return 'Selamat Sore,';
    return 'Selamat Malam,';
  }
}

// ══════════════════════════════════════════════════════════════
// PROVIDER
// ══════════════════════════════════════════════════════════════

final dashboardProvider =
    StateNotifierProvider.autoDispose<DashboardNotifier, DashboardState>(
  (ref) => DashboardNotifier(ref),
);
```

- [ ] **Step 3: Buat `test/student_dashboard_notifier_test.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/student/dashboard/dashboard_notifier.dart';
import 'package:cbt_system/theme/app_theme.dart';

void main() {
  group('DashboardState.copyWith', () {
    test('isLoading diupdate, field lain dipertahankan', () {
      final initial = const DashboardState(
        availableExams: [
          {'id': '1', 'title': 'Ujian A'}
        ],
        isLoading: false,
      );
      final result = initial.copyWith(isLoading: true);
      expect(result.isLoading, isTrue);
      expect(result.availableExams, equals(initial.availableExams));
    });

    test('errorMessage: null → dihapus (pola intentional tanpa ??)', () {
      final initial = const DashboardState(errorMessage: 'Ada error');
      final result = initial.copyWith(errorMessage: null);
      expect(result.errorMessage, isNull);
    });

    test('studentClass: null → di-reset (pola intentional)', () {
      final initial = DashboardState(studentClass: {'name': 'X IPA 1'});
      final result = initial.copyWith(studentClass: null);
      expect(result.studentClass, isNull);
    });

    test('completedExamResultIds diupdate dengan map baru', () {
      const initial = DashboardState();
      final newMap = {'exam-1': 'result-1', 'exam-2': 'result-2'};
      final result = initial.copyWith(completedExamResultIds: newMap);
      expect(result.completedExamResultIds, equals(newMap));
    });

    test('tanpa parameter → non-nullable dipertahankan, nullable di-reset ke null', () {
      final initial = DashboardState(
        availableExams: [
          {'id': '1'}
        ],
        recentResults: [
          {'id': 'r1'}
        ],
        completedExamResultIds: {'e1': 'r1'},
        isLoading: false,
        errorMessage: 'err',
        studentClass: {'name': 'X IPA 1'},
        studentProgress: {'average_score': '80'},
      );
      // Non-nullable fields dipertahankan (pakai ?? this.field)
      // Nullable fields (errorMessage, studentClass, studentProgress) di-reset ke null
      // karena tidak pakai ?? — ini intentional sesuai blueprint
      final result = initial.copyWith();
      expect(result.availableExams, equals(initial.availableExams));
      expect(result.recentResults, equals(initial.recentResults));
      expect(result.completedExamResultIds, equals(initial.completedExamResultIds));
      expect(result.isLoading, isFalse);
      expect(result.errorMessage, isNull);
      expect(result.studentClass, isNull);
      expect(result.studentProgress, isNull);
    });
  });

  group('DashboardNotifier helpers', () {
    late DashboardNotifier notifier;

    setUp(() => notifier = DashboardNotifier.forTest());
    tearDown(() => notifier.dispose());

    group('getGreeting', () {
      test('jam 6 → Selamat Pagi', () {
        expect(notifier.getGreeting(DateTime(2026, 1, 1, 6)), 'Selamat Pagi,');
      });
      test('jam 12 → Selamat Siang', () {
        expect(notifier.getGreeting(DateTime(2026, 1, 1, 12)), 'Selamat Siang,');
      });
      test('jam 15 → Selamat Sore', () {
        expect(notifier.getGreeting(DateTime(2026, 1, 1, 15)), 'Selamat Sore,');
      });
      test('jam 20 → Selamat Malam', () {
        expect(notifier.getGreeting(DateTime(2026, 1, 1, 20)), 'Selamat Malam,');
      });
    });

    group('formatDate', () {
      test('UTC string dikonversi ke WIB dd/MM/yyyy', () {
        // "2026-03-29T00:00:00Z" → WIB 07:00 → tanggal 29/03/2026
        expect(notifier.formatDate('2026-03-29T00:00:00Z'), '29/03/2026');
      });
      test('string tidak valid → "Tanggal tidak valid"', () {
        expect(notifier.formatDate('bukan-tanggal'), 'Tanggal tidak valid');
      });
    });

    group('getUserClass', () {
      test('studentClass null → "Loading..."', () {
        expect(notifier.getUserClass(), 'Loading...');
      });
      test('studentClass ada → kembalikan name', () {
        notifier.state = notifier.state.copyWith(
          studentClass: {'name': 'X IPA 1'},
        );
        expect(notifier.getUserClass(), 'X IPA 1');
      });
    });

    group('getAverageScoreColor', () {
      test('studentProgress null → materialRed', () {
        expect(notifier.getAverageScoreColor(), AppTheme.materialRed);
      });
      test('score 80 → materialGreen', () {
        notifier.state = notifier.state.copyWith(
          studentProgress: {'average_score': '80'},
        );
        expect(notifier.getAverageScoreColor(), AppTheme.materialGreen);
      });
      test('score 75 → accentYellowOrange', () {
        notifier.state = notifier.state.copyWith(
          studentProgress: {'average_score': '75'},
        );
        expect(notifier.getAverageScoreColor(), AppTheme.accentYellowOrange);
      });
      test('score 74 → materialRed', () {
        notifier.state = notifier.state.copyWith(
          studentProgress: {'average_score': '74'},
        );
        expect(notifier.getAverageScoreColor(), AppTheme.materialRed);
      });
    });
  });
}
```

- [ ] **Step 4: Jalankan test**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter test test/student_dashboard_notifier_test.dart --reporter=expanded
```

Expected: semua test PASS

- [ ] **Step 5: Verifikasi analyze**

```bash
dart analyze lib/screens/student/dashboard/dashboard_notifier.dart
```

Expected: `No issues found!`

- [ ] **Step 6: Commit**

```bash
git add lib/screens/student/dashboard/dashboard_notifier.dart test/student_dashboard_notifier_test.dart
git commit -m "feat: tambah DashboardNotifier + DashboardState (Fase 1)"
```

---

## Task 3: Buat `welcome_section.dart`

**Files:**
- Create: `lib/screens/student/dashboard/sections/welcome_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : welcome_section.dart
// SECTION: Welcome
// Fungsi : Gradient card dengan sapaan, nama siswa, dan nama kelas
// State  : DashboardState via dashboardProvider
// Methods: getGreeting(), getUserClass()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../providers/auth_provider.dart';
import '../../../../theme/app_theme.dart';
import '../dashboard_notifier.dart';

class WelcomeSection extends ConsumerWidget {
  const WelcomeSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authProvider = ref.watch(authProviderProvider);
    final notifier = ref.read(dashboardProvider.notifier);
    final greeting = notifier.getGreeting(DateTime.now());
    final userClass = notifier.getUserClass();

    return Card(
      elevation: AppTheme.elevationSm,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          gradient: LinearGradient(
            colors: [
              AppTheme.primaryBlue,
              AppTheme.primaryBlue.withValues(alpha: 0.8),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              greeting,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onError
                        .withValues(alpha: 0.9),
                  ),
            ),
            const SizedBox(height: AppTheme.spacingXs),
            Text(
              authProvider.displayName,
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onError,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Kelas: $userClass',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onError
                        .withValues(alpha: 0.8),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/student/dashboard/sections/welcome_section.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/dashboard/sections/welcome_section.dart
git commit -m "feat: tambah WelcomeSection (Fase 2a)"
```

---

## Task 4: Buat `quick_stats_section.dart`

**Files:**
- Create: `lib/screens/student/dashboard/sections/quick_stats_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : quick_stats_section.dart
// SECTION: Quick Stats
// Fungsi : 4 stat card — Ujian Aktif, Akan Datang, Dikerjakan, Rata-rata Nilai
// State  : DashboardState via dashboardProvider
// Methods: getAverageScoreColor()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../dashboard_notifier.dart';

class QuickStatsSection extends ConsumerWidget {
  const QuickStatsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardProvider);
    final notifier = ref.read(dashboardProvider.notifier);

    final activeExams = state.availableExams
        .where((e) => e['status']?.toLowerCase() == 'active')
        .length;
    final upcomingExams = state.availableExams
        .where((e) => e['status']?.toLowerCase() == 'scheduled')
        .length;
    final examsTaken =
        state.studentProgress?['exams_taken']?.toString() ?? '0';
    final totalExams =
        state.studentProgress?['total_exams_in_class']?.toString() ?? '0';
    final averageScore =
        state.studentProgress?['average_score']?.toString() ?? '0';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Statistik Cepat',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: AppTheme.spacingMd),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context,
                'Ujian Aktif',
                activeExams.toString(),
                Icons.play_circle_outline,
                AppTheme.materialGreen,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                context,
                'Akan Datang',
                upcomingExams.toString(),
                Icons.schedule,
                AppTheme.accentYellowOrange,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMd),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context,
                'Dikerjakan',
                '$examsTaken/$totalExams',
                Icons.assignment_turned_in,
                Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                context,
                'Rata-rata Nilai',
                averageScore,
                Icons.assessment_outlined,
                notifier.getAverageScoreColor(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(BuildContext context, String title, String value,
      IconData icon, Color color) {
    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingXs),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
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

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/student/dashboard/sections/quick_stats_section.dart
```

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/dashboard/sections/quick_stats_section.dart
git commit -m "feat: tambah QuickStatsSection (Fase 2b)"
```

---

## Task 5: Buat `bottom_nav_section.dart`

**Files:**
- Create: `lib/screens/student/dashboard/sections/bottom_nav_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : bottom_nav_section.dart
// SECTION: Bottom Navigation
// Fungsi : BottomNavigationBar dengan 4 item navigasi student
// State  : Tidak menggunakan dashboardProvider
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class BottomNavSection extends ConsumerWidget {
  const BottomNavSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BottomNavigationBar(
      currentIndex: 0,
      onTap: (index) {
        switch (index) {
          case 0:
            break; // Sudah di dashboard
          case 1:
            context.go('/student/exams');
          case 2:
            context.go('/student/courses');
          case 3:
            context.go('/student/profile');
        }
      },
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
          icon: Icon(Icons.menu_book),
          label: 'Mata Pelajaran',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ],
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/student/dashboard/sections/bottom_nav_section.dart
```

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/dashboard/sections/bottom_nav_section.dart
git commit -m "feat: tambah BottomNavSection (Fase 2c)"
```

---

## Task 6: Buat `available_exams/exam_card.dart`

**Files:**
- Create: `lib/screens/student/dashboard/sections/available_exams/exam_card.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_card.dart
// SECTION: Available Exams → Card
// Fungsi : Card per ujian — status sync dari completedExamResultIds
//          (tidak ada FutureBuilder — fix N+1)
// State  : DashboardState via dashboardProvider
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../theme/app_theme.dart';
import '../../dashboard_notifier.dart';

class ExamCard extends ConsumerWidget {
  final Map<String, dynamic> exam;

  const ExamCard({super.key, required this.exam});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardProvider);
    final examId = exam['id'] as String;

    final startTime = DateTime.parse(exam['start_time'] as String);
    final endTime = DateTime.parse(exam['end_time'] as String);
    final now = DateTime.now();

    final hasCompleted = state.completedExamResultIds.containsKey(examId);
    final canStart = now.isAfter(startTime) && now.isBefore(endTime);

    String status;
    Color statusColor;

    if (hasCompleted) {
      status = 'Selesai';
      statusColor = AppTheme.materialGreen;
    } else if (now.isBefore(startTime)) {
      status = 'Akan Dimulai';
      statusColor = AppTheme.accentYellowOrange;
    } else if (now.isAfter(endTime)) {
      status = 'Telah Berakhir';
      statusColor = Theme.of(context).colorScheme.onSurface;
    } else {
      status = 'Berlangsung';
      statusColor = AppTheme.primaryBlue;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () {
          if (hasCompleted) {
            final resultId = state.completedExamResultIds[examId];
            if (resultId != null) {
              context.go('/student/result/$resultId');
            }
          } else if (canStart) {
            context.go('/student/exam/$examId');
          }
        },
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exam['title'] ?? 'Ujian Tanpa Judul',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: AppTheme.spacingXs),
                    Row(
                      children: [
                        Icon(Icons.menu_book,
                            size: 16,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(
                          exam['subjects']?['name'] ??
                              'Tidak Ada Mata Pelajaran',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant),
                        ),
                        const SizedBox(width: AppTheme.spacingMd),
                        Icon(Icons.timer_outlined,
                            size: 16,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(
                          '${exam['exam_types']?['duration_minutes'] ?? 0} menit',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingSm,
                      vertical: AppTheme.spacingXs,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingSm),
                  if (hasCompleted)
                    Icon(Icons.assessment_outlined,
                        color: AppTheme.materialGreen, size: 24)
                  else if (canStart)
                    Icon(Icons.play_circle,
                        color: Theme.of(context).colorScheme.primary, size: 24)
                  else
                    Icon(
                      status == 'Telah Berakhir'
                          ? Icons.lock_clock
                          : Icons.schedule,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.5),
                      size: 24,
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
dart analyze lib/screens/student/dashboard/sections/available_exams/exam_card.dart
```

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/dashboard/sections/available_exams/exam_card.dart
git commit -m "feat: tambah ExamCard (fix N+1, tanpa FutureBuilder) (Fase 2d)"
```

---

## Task 7: Buat `available_exams/available_exams_section.dart`

**Files:**
- Create: `lib/screens/student/dashboard/sections/available_exams/available_exams_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : available_exams_section.dart
// SECTION: Available Exams
// Fungsi : Header "Ujian Tersedia" + scroll container + list ExamCard
//          Empty state berbeda tergantung studentClass ada/tidak
// State  : DashboardState via dashboardProvider
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../theme/app_theme.dart';
import '../../dashboard_notifier.dart';
import 'exam_card.dart';

class AvailableExamsSection extends ConsumerWidget {
  const AvailableExamsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Ujian Tersedia',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            if (state.availableExams.length > 3)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${state.availableExams.length} Ujian',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              )
            else
              TextButton(
                onPressed: () => context.go('/student/exams'),
                child: const Text('Lihat Semua'),
              ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMd),
        if (state.availableExams.isEmpty)
          _buildEmptyState(context, state)
        else
          Container(
            constraints: BoxConstraints(
              maxHeight:
                  state.availableExams.length > 3 ? 280 : double.infinity,
            ),
            child: SingleChildScrollView(
              physics: state.availableExams.length > 3
                  ? const AlwaysScrollableScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              child: Column(
                children: state.availableExams
                    .map((exam) => ExamCard(exam: exam))
                    .toList(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, DashboardState state) {
    final hasClass = state.studentClass != null;

    return SizedBox(
      width: double.infinity,
      child: Card(
        elevation: AppTheme.elevationSm,
        color: Theme.of(context).colorScheme.surfaceContainer,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Column(
            children: [
              Icon(
                hasClass ? Icons.quiz_outlined : Icons.class_outlined,
                size: 48,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Text(
                hasClass ? 'Tidak Ada Ujian' : 'Belum Ada Kelas',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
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
dart analyze lib/screens/student/dashboard/sections/available_exams/available_exams_section.dart
```

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/dashboard/sections/available_exams/available_exams_section.dart
git commit -m "feat: tambah AvailableExamsSection (Fase 2e)"
```

---

## Task 8: Buat `recent_results/result_card.dart`

**Files:**
- Create: `lib/screens/student/dashboard/sections/recent_results/result_card.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : result_card.dart
// SECTION: Recent Results → Card
// Fungsi : Card per hasil ujian — skor, progress bar, tanggal
// State  : dashboardProvider (untuk formatDate)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../theme/app_theme.dart';
import '../../dashboard_notifier.dart';

class ResultCard extends ConsumerWidget {
  final Map<String, dynamic> result;

  const ResultCard({super.key, required this.result});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(dashboardProvider.notifier);

    final percentage = (result['percentage'] ?? 0).toDouble();

    Color scoreColor;
    if (percentage >= 80) {
      scoreColor = AppTheme.materialGreen;
    } else if (percentage >= 60) {
      scoreColor = AppTheme.accentYellowOrange;
    } else {
      scoreColor = AppTheme.materialRed;
    }

    return SizedBox(
      width: double.infinity,
      child: Card(
        margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
        elevation: AppTheme.elevationSm,
        color: Theme.of(context).colorScheme.surfaceContainer,
        child: InkWell(
          onTap: () => context.go('/student/result/${result['id']}'),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        result['exam_title'] ?? 'Ujian Tanpa Judul',
                        style:
                            Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                      const SizedBox(height: AppTheme.spacingXs),
                      Text(
                        'Dikerjakan: ${notifier.formatDate(result['completion_time'] ?? '')}',
                        style:
                            Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    Text(
                      percentage.toStringAsFixed(1),
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: scoreColor,
                                fontWeight: FontWeight.bold,
                              ),
                    ),
                    Container(
                      width: 60,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scoreColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: percentage / 100,
                        child: Container(
                          decoration: BoxDecoration(
                            color: scoreColor,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/student/dashboard/sections/recent_results/result_card.dart
```

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/dashboard/sections/recent_results/result_card.dart
git commit -m "feat: tambah ResultCard (Fase 2f)"
```

---

## Task 9: Buat `recent_results/recent_results_section.dart`

**Files:**
- Create: `lib/screens/student/dashboard/sections/recent_results/recent_results_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : recent_results_section.dart
// SECTION: Recent Results
// Fungsi : Header "Hasil Terkini" + scroll container + list ResultCard
// State  : DashboardState via dashboardProvider
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../theme/app_theme.dart';
import '../../dashboard_notifier.dart';
import 'result_card.dart';

class RecentResultsSection extends ConsumerWidget {
  const RecentResultsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Hasil Terkini',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            if (state.recentResults.length > 3)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${state.recentResults.length} Hasil',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              )
            else
              TextButton(
                onPressed: () => context.go('/student/results'),
                child: const Text('Lihat Semua'),
              ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMd),
        if (state.recentResults.isEmpty)
          _buildEmptyState(context)
        else
          Container(
            constraints: BoxConstraints(
              maxHeight:
                  state.recentResults.length > 3 ? 280 : double.infinity,
            ),
            child: SingleChildScrollView(
              physics: state.recentResults.length > 3
                  ? const AlwaysScrollableScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              child: Column(
                children: state.recentResults
                    .map((result) => ResultCard(result: result))
                    .toList(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Card(
        elevation: AppTheme.elevationSm,
        color: Theme.of(context).colorScheme.surfaceContainer,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Column(
            children: [
              Icon(
                Icons.assessment_outlined,
                size: 48,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Text(
                'Belum Ada Hasil',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Text(
                'Kerjakan ujian untuk melihat hasil di sini',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.5),
                    ),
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
dart analyze lib/screens/student/dashboard/sections/recent_results/recent_results_section.dart
```

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/dashboard/sections/recent_results/recent_results_section.dart
git commit -m "feat: tambah RecentResultsSection (Fase 2g)"
```

---

## Task 10: Buat `dashboard_screen.dart`

**Files:**
- Create: `lib/screens/student/dashboard/dashboard_screen.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : dashboard_screen.dart
// Fungsi : Entry point halaman Dashboard Siswa
//          Hanya berisi Scaffold, AppBar, dan susunan section
// Provider: dashboardProvider
// Note   : ConsumerStatefulWidget karena RefreshIndicator butuh
//          Future<void> Function() yang akses ref
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'dashboard_notifier.dart';
import 'sections/welcome_section.dart';
import 'sections/quick_stats_section.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/available_exams/available_exams_section.dart';
import 'sections/recent_results/recent_results_section.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dashboardProvider);

    final body = RefreshIndicator(
      onRefresh: () => ref.read(dashboardProvider.notifier).loadDashboardData(),
      child: _buildBody(context, state),
    );

    final appBar = AppBar(
      title: const Text('Dashboard Siswa'),
      actions: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined),
          onPressed: () {
            // TODO: Implement notifications
          },
          tooltip: 'Notifikasi',
        ),
      ],
    );

    final mobileLayout = Scaffold(
      appBar: appBar,
      body: body,
      bottomNavigationBar: const BottomNavSection(),
    );

    final webLayout = Scaffold(
      appBar: appBar,
      body: body,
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

  void _handleBack() {
    context.pop();
  }

  Widget _buildBody(BuildContext context, DashboardState state) {
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
        ),
      );
    }

    if (state.errorMessage != null) {
      return _buildErrorState(context, state.errorMessage!);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WelcomeSection(),
          SizedBox(height: AppTheme.spacingXl),
          QuickStatsSection(),
          SizedBox(height: AppTheme.spacingXl),
          AvailableExamsSection(),
          SizedBox(height: AppTheme.spacingXl),
          RecentResultsSection(),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Theme.of(context).colorScheme.error,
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
              onPressed: () =>
                  ref.read(dashboardProvider.notifier).loadDashboardData(),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi seluruh folder baru**

```bash
dart analyze lib/screens/student/dashboard/
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/dashboard/dashboard_screen.dart
git commit -m "feat: tambah DashboardScreen baru dalam folder modular (Fase 3)"
```

---

## Task 11: Switch Router + Test Manual

**Files:**
- Modify: `lib/app_router.dart`

- [ ] **Step 1: Update import di `app_router.dart`**

Ganti baris:
```dart
import 'screens/student/student_dashboard_screen.dart';
```
Dengan:
```dart
import 'screens/student/dashboard/dashboard_screen.dart';
```

- [ ] **Step 2: Update builder di route `student_dashboard`**

Ganti:
```dart
builder: (context, state) => const StudentDashboardScreen(),
```
Dengan:
```dart
builder: (context, state) => const DashboardScreen(),
```

- [ ] **Step 3: Verifikasi**

```bash
dart analyze lib/app_router.dart
```

Expected: `No issues found!`

- [ ] **Step 4: Commit**

```bash
git add lib/app_router.dart
git commit -m "feat: update router ke DashboardScreen folder baru (Fase 4)"
```

- [ ] **Step 5: Test manual checklist**

Hot restart app, login sebagai siswa, verifikasi:

```
□ Dashboard bisa dibuka
□ Nama siswa dan kelas tampil di WelcomeSection
□ Sapaan berubah sesuai jam (pagi/siang/sore/malam)
□ 4 stat cards tampil (Ujian Aktif, Akan Datang, Dikerjakan, Rata-rata Nilai)
□ Ujian tersedia tampil dengan status yang benar (Aktif/Akan Dimulai/Berlangsung)
□ Exam card yang sudah dikerjakan tampil status "Selesai" tanpa FutureBuilder delay
□ Tap exam yang bisa dikerjakan → navigasi ke /student/exam/:examId
□ Tap exam yang sudah selesai → navigasi ke /student/result/:resultId
□ Hasil terkini tampil dengan skor dan tanggal
□ Tap hasil → navigasi ke /student/result/:resultId
□ Pull-to-refresh bekerja
□ Error state tampil tombol "Coba Lagi" jika data gagal dimuat
□ Bottom nav mobile tampil dan navigasi berfungsi
□ Web layout tidak ada bottom nav
```

---

## Task 12: Cleanup + Dokumentasi

**Files:**
- Delete: `lib/screens/student/student_dashboard_screen.dart`
- Create: `docs/Fitur/Student/student_dashboard_refactor_design.md`
- Modify: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`

- [ ] **Step 1: Verifikasi tidak ada import tersisa ke file lama**

```bash
grep -r "student_dashboard_screen" E:/Kuliah/Repo/cbt_system/lib/
```

Expected: tidak ada output

- [ ] **Step 2: Hapus file lama**

```bash
rm E:/Kuliah/Repo/cbt_system/lib/screens/student/student_dashboard_screen.dart
```

- [ ] **Step 3: Verifikasi full project analyze**

```bash
dart analyze E:/Kuliah/Repo/cbt_system/lib/
```

Expected: `No issues found!`

- [ ] **Step 4: Buat `docs/Fitur/Student/student_dashboard_refactor_design.md`**

```markdown
# StudentDashboardScreen Refactor

**Tanggal:** 2026-03-29
**Lokasi baru:** `lib/screens/student/dashboard/`
**File lama:** `lib/screens/student/student_dashboard_screen.dart` (dihapus)

## Perubahan

- Dipecah dari 1 file monolitik (922 baris) ke 9 file modular
- State management: `setState` → `DashboardNotifier` (Riverpod `StateNotifier.autoDispose`)
- Fix N+1 query: `FutureBuilder` per card → batch-fetch `completedExamResultIds` di notifier
- Dead code `_loadStudentClassInfo()` dihapus

## Struktur Baru

```
lib/screens/student/dashboard/
├── dashboard_screen.dart
├── dashboard_notifier.dart
└── sections/
    ├── welcome_section.dart
    ├── quick_stats_section.dart
    ├── bottom_nav_section.dart
    ├── available_exams/
    │   ├── available_exams_section.dart
    │   └── exam_card.dart
    └── recent_results/
        ├── recent_results_section.dart
        └── result_card.dart
```

## ExamService

Tambah `getCompletedExamResultIds(List<String> examIds) → Future<Map<String, String>>`:
- 1 query `WHERE exam_id IN (...)` menggantikan N query per card
- Return: Map examId → resultId
```

- [ ] **Step 5: Update tabel riwayat di blueprint**

Buka `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`, tambah baris baru di tabel Riwayat Implementasi:

```
| 2026-03-29 | StudentDashboardScreen | Student | `docs/Fitur/Student/student_dashboard_refactor_design.md` |
```

- [ ] **Step 6: Jalankan semua tests**

```bash
flutter test --reporter=expanded
```

Expected: semua tests PASS

- [ ] **Step 7: Commit final**

```bash
git add -A
git commit -m "feat: docs, hapus file lama student_dashboard_screen (Fase 5)"
```

---

## Ringkasan Commit History

```
feat: tambah getCompletedExamResultIds ke ExamService
feat: tambah DashboardNotifier + DashboardState (Fase 1)
feat: tambah WelcomeSection (Fase 2a)
feat: tambah QuickStatsSection (Fase 2b)
feat: tambah BottomNavSection (Fase 2c)
feat: tambah ExamCard (fix N+1, tanpa FutureBuilder) (Fase 2d)
feat: tambah AvailableExamsSection (Fase 2e)
feat: tambah ResultCard (Fase 2f)
feat: tambah RecentResultsSection (Fase 2g)
feat: tambah DashboardScreen baru dalam folder modular (Fase 3)
feat: update router ke DashboardScreen folder baru (Fase 4)
feat: docs, hapus file lama student_dashboard_screen (Fase 5)
```
