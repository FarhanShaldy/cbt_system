# ExamResultScreen Refactor — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor `exam_result_screen.dart` dari satu file monolith setState-based ke struktur folder `exam_result/` dengan Riverpod StateNotifier, mengikuti refactoring-screen-blueprint.

**Architecture:** `ExamResultNotifier` (autoDispose.family) mengelola state loading + data via `ExamService.getExamResult()`. Screen (`ConsumerWidget`) hanya menyusun sections. Dua section (`ScoreCardSection`, `StatsSection`) masing-masing watch provider dengan `examId` sebagai family key. Business rules (`getScoreColor`, `getScoreMessage`) dipindah ke static helpers di Notifier.

**Tech Stack:** Flutter, Riverpod (`StateNotifierProvider.autoDispose.family`), GoRouter, `ExamService.getExamResult()`, `notificationProvider`

---

## File Map

| Action | Path |
|--------|------|
| Create | `lib/screens/student/exam_result/exam_result_notifier.dart` |
| Create | `lib/screens/student/exam_result/sections/score_card_section.dart` |
| Create | `lib/screens/student/exam_result/sections/stats_section.dart` |
| Create | `lib/screens/student/exam_result/exam_result_screen.dart` |
| Modify | `lib/app_router.dart` (line 10 — import, line 171 — builder) |
| Create | `test/exam_result_notifier_test.dart` |
| Create | `docs/Fitur/Student/exam_result_refactor_design.md` |
| Modify | `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` (tambah baris riwayat) |
| Delete | `lib/screens/student/exam_result_screen.dart` |

---

## Task 1: Buat branch + exam_result_notifier.dart

**Files:**
- Create: `lib/screens/student/exam_result/exam_result_notifier.dart`

- [ ] **Step 1: Buat branch baru**

```bash
git checkout -b refactor/exam-result-screen
```

- [ ] **Step 2: Buat folder struktur**

```bash
mkdir -p lib/screens/student/exam_result/sections
```

- [ ] **Step 3: Buat exam_result_notifier.dart**

Buat file `lib/screens/student/exam_result/exam_result_notifier.dart` dengan isi berikut:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_result_notifier.dart
// Fungsi : State management dan business logic untuk ExamResult
// Provider: examResultProvider (autoDispose.family — key: examId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/exam_service.dart';
import '../../../theme/app_theme.dart';

// ─────────────────────────────────────────
// State
// ─────────────────────────────────────────

class ExamResultState {
  final Map<String, dynamic>? examResult;
  final bool isLoading;

  const ExamResultState({
    this.examResult,
    this.isLoading = false,
  });

  ExamResultState copyWith({
    Map<String, dynamic>? examResult,
    bool? isLoading,
  }) {
    return ExamResultState(
      examResult: examResult ?? this.examResult,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

// ─────────────────────────────────────────
// Notifier
// ─────────────────────────────────────────

class ExamResultNotifier extends StateNotifier<ExamResultState> {
  final Ref _ref;
  final String _examId;

  ExamResultNotifier(this._ref, this._examId) : super(const ExamResultState()) {
    loadExamResult();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat hasil ujian dari server berdasarkan examId
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadExamResult() async {
    debugPrint('=== [ExamResult] loadExamResult() dipanggil ===');
    state = state.copyWith(isLoading: true);
    try {
      final result = await ExamService.getExamResult(_examId);
      debugPrint('[ExamResult] Data berhasil dimuat');
      state = state.copyWith(examResult: result, isLoading: false);
    } catch (e, stackTrace) {
      debugPrint('[ExamResult] ERROR loadExamResult: $e');
      debugPrint('[ExamResult] StackTrace: $stackTrace');
      if (mounted) {
        state = state.copyWith(isLoading: false);
        _ref.read(notificationProvider.notifier).showError('Gagal memuat hasil: ${e.toString()}');
      }
    }
    debugPrint('=== [ExamResult] loadExamResult() SELESAI ===');
  }

  // ========= GROUP: Helper =========

  // Menentukan warna lingkaran skor berdasarkan threshold nilai
  // Dipanggil oleh: score_card_section.dart
  static Color getScoreColor(double percentage) {
    if (percentage >= 81) return AppTheme.materialGreen;
    if (percentage >= 75) return AppTheme.primaryBlue;
    return AppTheme.materialRed;
  }

  // Menentukan pesan motivasi berdasarkan threshold nilai
  // Dipanggil oleh: score_card_section.dart
  static String getScoreMessage(double percentage) {
    if (percentage >= 81) return 'Sangat Baik! Pertahankan prestasi Anda!';
    if (percentage >= 75) return 'Baik! Terus tingkatkan belajar Anda!';
    return 'Perlu perbaikan. Jangan menyerah dan terus semangat belajar!';
  }
}

// ─────────────────────────────────────────
// Provider
// ─────────────────────────────────────────

final examResultProvider = StateNotifierProvider.autoDispose
    .family<ExamResultNotifier, ExamResultState, String>(
  (ref, examId) => ExamResultNotifier(ref, examId),
);
```

- [ ] **Step 4: Verifikasi dart analyze**

```bash
dart analyze lib/screens/student/exam_result/exam_result_notifier.dart
```

Expected: no issues found.

- [ ] **Step 5: Commit**

```bash
git add lib/screens/student/exam_result/exam_result_notifier.dart
git commit -m "feat: tambah ExamResultState + ExamResultNotifier + provider"
```

---

## Task 2: Unit test untuk static helpers

**Files:**
- Create: `test/exam_result_notifier_test.dart`

- [ ] **Step 1: Tulis failing tests**

Buat file `test/exam_result_notifier_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/student/exam_result/exam_result_notifier.dart';
import 'package:cbt_system/theme/app_theme.dart';

void main() {
  group('ExamResultNotifier.getScoreColor', () {
    test('returns materialGreen for score >= 81', () {
      expect(ExamResultNotifier.getScoreColor(81), AppTheme.materialGreen);
      expect(ExamResultNotifier.getScoreColor(100), AppTheme.materialGreen);
      expect(ExamResultNotifier.getScoreColor(81.5), AppTheme.materialGreen);
    });

    test('returns primaryBlue for score >= 75 and < 81', () {
      expect(ExamResultNotifier.getScoreColor(75), AppTheme.primaryBlue);
      expect(ExamResultNotifier.getScoreColor(80), AppTheme.primaryBlue);
      expect(ExamResultNotifier.getScoreColor(75.5), AppTheme.primaryBlue);
    });

    test('returns materialRed for score < 75', () {
      expect(ExamResultNotifier.getScoreColor(74), AppTheme.materialRed);
      expect(ExamResultNotifier.getScoreColor(0), AppTheme.materialRed);
      expect(ExamResultNotifier.getScoreColor(50), AppTheme.materialRed);
    });
  });

  group('ExamResultNotifier.getScoreMessage', () {
    test('returns Sangat Baik for score >= 81', () {
      expect(
        ExamResultNotifier.getScoreMessage(81),
        'Sangat Baik! Pertahankan prestasi Anda!',
      );
      expect(
        ExamResultNotifier.getScoreMessage(100),
        'Sangat Baik! Pertahankan prestasi Anda!',
      );
    });

    test('returns Baik for score >= 75 and < 81', () {
      expect(
        ExamResultNotifier.getScoreMessage(75),
        'Baik! Terus tingkatkan belajar Anda!',
      );
      expect(
        ExamResultNotifier.getScoreMessage(80),
        'Baik! Terus tingkatkan belajar Anda!',
      );
    });

    test('returns Perlu perbaikan for score < 75', () {
      expect(
        ExamResultNotifier.getScoreMessage(74),
        'Perlu perbaikan. Jangan menyerah dan terus semangat belajar!',
      );
      expect(
        ExamResultNotifier.getScoreMessage(0),
        'Perlu perbaikan. Jangan menyerah dan terus semangat belajar!',
      );
    });
  });

  group('ExamResultState', () {
    test('default state memiliki isLoading false dan examResult null', () {
      const state = ExamResultState();
      expect(state.isLoading, false);
      expect(state.examResult, null);
    });

    test('copyWith isLoading mengubah isLoading saja', () {
      const state = ExamResultState();
      final updated = state.copyWith(isLoading: true);
      expect(updated.isLoading, true);
      expect(updated.examResult, null);
    });

    test('copyWith examResult mengubah examResult saja', () {
      const state = ExamResultState();
      final data = {'percentage': 85.0, 'correct_answers': 17, 'total_questions': 20};
      final updated = state.copyWith(examResult: data);
      expect(updated.examResult, data);
      expect(updated.isLoading, false);
    });
  });
}
```

- [ ] **Step 2: Jalankan test — pastikan gagal dengan alasan yang benar**

```bash
flutter test test/exam_result_notifier_test.dart
```

Expected: FAIL — `Could not find package 'cbt_system'` atau import error karena file baru belum di-export. Jika pass semua langsung (karena static method sudah ada), lanjut ke step berikutnya.

- [ ] **Step 3: Jalankan test ulang — semua harus pass**

```bash
flutter test test/exam_result_notifier_test.dart --reporter expanded
```

Expected output:
```
00:xx +9: All tests passed!
```

Jika ada yang fail, cek nama package di `pubspec.yaml` (field `name:`) dan sesuaikan import di test file.

- [ ] **Step 4: Commit**

```bash
git add test/exam_result_notifier_test.dart
git commit -m "test: tambah unit test ExamResultNotifier static helpers dan state"
```

---

## Task 3: Buat score_card_section.dart

**Files:**
- Create: `lib/screens/student/exam_result/sections/score_card_section.dart`

- [ ] **Step 1: Buat score_card_section.dart**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : score_card_section.dart
// SECTION: Score Card
// Fungsi : Menampilkan lingkaran skor besar + pesan motivasi
// State  : ExamResultState via examResultProvider(examId)
// Methods: (read-only)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_result_notifier.dart';

class ScoreCardSection extends ConsumerWidget {
  // examId diperlukan untuk watch family provider — bukan state data
  final String examId;

  const ScoreCardSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examResultProvider(examId));
    final examResult = state.examResult!;

    final double score = (examResult['percentage'] ?? 0).toDouble();
    final scoreColor = ExamResultNotifier.getScoreColor(score);

    return Card(
      elevation: AppTheme.elevationMd,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingXl),
        child: Column(
          children: [
            Text(
              'Nilai Anda',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppTheme.spacingLg),
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: scoreColor,
                borderRadius: BorderRadius.circular(60),
                boxShadow: [
                  BoxShadow(
                    color: scoreColor.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  '$score',
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.pureWhite,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingLg),
            Text(
              ExamResultNotifier.getScoreMessage(score),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w500,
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

- [ ] **Step 2: Verifikasi dart analyze**

```bash
dart analyze lib/screens/student/exam_result/sections/score_card_section.dart
```

Expected: no issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/exam_result/sections/score_card_section.dart
git commit -m "feat: tambah ScoreCardSection"
```

---

## Task 4: Buat stats_section.dart

**Files:**
- Create: `lib/screens/student/exam_result/sections/stats_section.dart`

- [ ] **Step 1: Buat stats_section.dart**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : stats_section.dart
// SECTION: Statistics + Action
// Fungsi : 4 stat cards (benar/salah/total/persentase) + tombol kembali
// State  : ExamResultState via examResultProvider(examId)
// Methods: (read-only)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../exam_result_notifier.dart';

class StatsSection extends ConsumerWidget {
  // examId diperlukan untuk watch family provider — bukan state data
  final String examId;

  const StatsSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examResultProvider(examId));
    final examResult = state.examResult!;

    final double score = (examResult['percentage'] ?? 0).toDouble();
    final int totalQuestions = examResult['total_questions'] ?? 0;
    final int correctAnswers = examResult['correct_answers'] ?? 0;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context,
                'Jawaban Benar',
                '$correctAnswers',
                Icons.check_circle,
                AppTheme.materialGreen,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                context,
                'Jawaban Salah',
                '${totalQuestions - correctAnswers}',
                Icons.cancel,
                AppTheme.materialRed,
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
                'Total Soal',
                '$totalQuestions',
                Icons.quiz,
                AppTheme.primaryBlue,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                context,
                'Persentase',
                '${score.toStringAsFixed(1)}%',
                Icons.percent,
                AppTheme.accentYellowOrange,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingXl),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => context.go('/student/exams'),
            icon: const Icon(Icons.home),
            label: const Text('Kembali ke Daftar Ujian'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryBlue,
              foregroundColor: AppTheme.pureWhite,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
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
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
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

- [ ] **Step 2: Verifikasi dart analyze**

```bash
dart analyze lib/screens/student/exam_result/sections/stats_section.dart
```

Expected: no issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/exam_result/sections/stats_section.dart
git commit -m "feat: tambah StatsSection"
```

---

## Task 5: Buat exam_result_screen.dart

**Files:**
- Create: `lib/screens/student/exam_result/exam_result_screen.dart`

- [ ] **Step 1: Buat exam_result_screen.dart**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_result_screen.dart
// Fungsi : Entry point halaman Hasil Ujian
//          Hanya berisi Scaffold, AppBar, dan routing ke sections
// Provider: examResultProvider(examId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import 'exam_result_notifier.dart';
import 'sections/score_card_section.dart';
import 'sections/stats_section.dart';

class ExamResultScreen extends ConsumerWidget {
  final String examId;

  const ExamResultScreen({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examResultProvider(examId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hasil Ujian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home_outlined),
            onPressed: () => context.go('/student/exams'),
            tooltip: 'Beranda',
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
              ),
            )
          : state.examResult == null
              ? _buildNoResultState(context)
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(AppTheme.spacingLg),
                  child: Column(
                    children: [
                      ScoreCardSection(examId: examId),
                      const SizedBox(height: AppTheme.spacingLg),
                      StatsSection(examId: examId),
                    ],
                  ),
                ),
    );
  }

  // Empty/no-result state — blueprint rule 10: tetap sebagai private method di screen
  Widget _buildNoResultState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.quiz_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Hasil Tidak Tersedia',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Hasil ujian belum tersedia. Silakan periksa kembali nanti.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () => context.go('/student/exams'),
              icon: const Icon(Icons.home),
              label: const Text('Kembali ke Beranda'),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi dart analyze seluruh folder baru**

```bash
dart analyze lib/screens/student/exam_result/
```

Expected: no issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/exam_result/exam_result_screen.dart
git commit -m "feat: tambah ExamResultScreen (ConsumerWidget) — Fase 3 selesai"
```

---

## Task 6: Update app_router.dart + hapus file lama

**Files:**
- Modify: `lib/app_router.dart` (line 10 dan line 171)
- Delete: `lib/screens/student/exam_result_screen.dart`

- [ ] **Step 1: Update import di app_router.dart**

Di `lib/app_router.dart` line 10, ganti:
```dart
import 'screens/student/exam_result_screen.dart';
```
menjadi:
```dart
import 'screens/student/exam_result/exam_result_screen.dart';
```

Tidak ada perubahan lain — `ExamResultScreen` class name sama, constructor signature sama (`examId: examId`).

- [ ] **Step 2: Verifikasi dart analyze app_router**

```bash
dart analyze lib/app_router.dart
```

Expected: no issues found.

- [ ] **Step 3: Verifikasi dart analyze seluruh project**

```bash
dart analyze lib/
```

Expected: no issues found (atau tidak ada issue baru yang diperkenalkan oleh refactor ini).

- [ ] **Step 4: Hapus file lama**

```bash
rm lib/screens/student/exam_result_screen.dart
```

- [ ] **Step 5: Verifikasi dart analyze setelah hapus file lama**

```bash
dart analyze lib/
```

Expected: no issues found.

- [ ] **Step 6: Jalankan semua tests**

```bash
flutter test test/exam_result_notifier_test.dart --reporter expanded
```

Expected:
```
00:xx +9: All tests passed!
```

- [ ] **Step 7: Commit**

```bash
git add lib/app_router.dart
git rm lib/screens/student/exam_result_screen.dart
git commit -m "refactor: pindah ExamResultScreen ke folder exam_result/, update router, hapus file lama"
```

---

## Task 7: Dokumentasi + update blueprint + PR

**Files:**
- Create: `docs/Fitur/Student/exam_result_refactor_design.md`
- Modify: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`

- [ ] **Step 1: Pastikan folder docs/Fitur/Student/ ada**

```bash
ls docs/Fitur/Student/
```

Jika folder belum ada:
```bash
mkdir -p docs/Fitur/Student
```

- [ ] **Step 2: Buat feature doc**

Buat file `docs/Fitur/Student/exam_result_refactor_design.md`:

```markdown
# ExamResultScreen Refactor Design

**Tanggal:** 2026-03-29
**Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`

## Ringkasan

Refactor `lib/screens/student/exam_result_screen.dart` (308 baris, setState-based)
ke folder `lib/screens/student/exam_result/` dengan Riverpod StateNotifier.

## Struktur

```
lib/screens/student/exam_result/
├── exam_result_screen.dart       (ConsumerWidget)
├── exam_result_notifier.dart     (ExamResultState + ExamResultNotifier + provider)
└── sections/
    ├── score_card_section.dart   (lingkaran skor + pesan motivasi)
    └── stats_section.dart        (4 stat cards + tombol kembali)
```

## Keputusan Desain

- **Family provider** — `examResultProvider(examId)` karena examId datang dari parameter navigasi
- **Static helpers** — `getScoreColor()` dan `getScoreMessage()` dipindah ke Notifier sebagai static methods
- **ConsumerWidget** (bukan ConsumerStatefulWidget) — screen read-only, tidak ada widget-level state
- **No PopScope** — screen read-only, tidak ada unsaved data (sama seperti ExamListScreen)

## Tests

9 unit tests di `test/exam_result_notifier_test.dart`:
- `getScoreColor` — 3 threshold boundary tests
- `getScoreMessage` — 3 threshold boundary tests
- `ExamResultState` — 3 state management tests
```

- [ ] **Step 3: Update tabel riwayat di refactoring-screen-blueprint.md**

Di `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`, cari tabel riwayat implementasi (bagian `## Riwayat Implementasi`) dan tambahkan baris baru:

Cari baris terakhir tabel yang berisi:
```
| 2026-03-29 | ExamListScreen | Student | `docs/Fitur/Student/exam_list_refactor_design.md` |
```

Tambahkan setelah baris tersebut:
```
| 2026-03-29 | ExamResultScreen | Student | `docs/Fitur/Student/exam_result_refactor_design.md` |
```

- [ ] **Step 4: Verifikasi dart analyze final**

```bash
dart analyze lib/
flutter test test/exam_result_notifier_test.dart --reporter expanded
```

Expected: no issues, 9 tests passed.

- [ ] **Step 5: Commit dokumentasi**

```bash
git add docs/Fitur/Student/exam_result_refactor_design.md
git add docs/superpowers/Blueprints/refactoring-screen-blueprint.md
git commit -m "docs: tambah feature doc dan update blueprint history untuk ExamResultScreen refactor"
```

- [ ] **Step 6: Push branch dan buat PR**

```bash
git push -u origin refactor/exam-result-screen
```

Kemudian buat Pull Request ke `master` dengan judul:
`refactor: ExamResultScreen — folder exam_result/ + Riverpod StateNotifier`

Body PR:
```
## Summary
- Pindah `exam_result_screen.dart` (308 baris, setState) ke folder `exam_result/`
- State dikelola via `ExamResultNotifier` (autoDispose.family)
- Business rules `getScoreColor`/`getScoreMessage` dipindah ke static helpers di Notifier
- 9 unit tests ditambahkan

## Test Plan
- [ ] `flutter test test/exam_result_notifier_test.dart` — semua pass
- [ ] `dart analyze lib/` — no issues
- [ ] Test manual: buka halaman hasil ujian, cek skor, stat cards, dan tombol navigasi
```

---

## Checklist Selesai

```
□ dart analyze tanpa error atau warning baru
□ 9 unit tests pass
□ Semua fitur screen lama berjalan di screen baru:
  □ Loading indicator muncul saat load
  □ Skor ditampilkan dalam lingkaran dengan warna yang sesuai threshold
  □ 4 stat cards tampil dengan nilai yang benar
  □ Pesan motivasi muncul sesuai threshold skor
  □ Tombol home di AppBar → /student/exams
  □ Tombol "Kembali ke Daftar Ujian" → /student/exams
  □ Empty state muncul jika examResult null
  □ Error load → notifikasi error muncul
□ File lama lib/screens/student/exam_result_screen.dart sudah dihapus
□ Route sudah mengarah ke lib/screens/student/exam_result/exam_result_screen.dart
□ docs/Fitur/Student/exam_result_refactor_design.md sudah dibuat
□ Tabel riwayat di refactoring-screen-blueprint.md sudah diupdate
□ PR sudah dibuat dan merge ke master
```
