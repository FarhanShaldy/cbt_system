# Score Standardization Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Standardize score display across all Teacher, Admin, and Student screens — plain number format (no unit), color from `passed` field in DB, and `percentage + grade` shown in teacher/admin.

**Architecture:** Introduce a single `ScoreHelper` utility (`lib/utils/score_helper.dart`) that all screens import. Each screen replaces its inline threshold logic and format strings with `ScoreHelper.getColor(passed)` and `ScoreHelper.formatScore(percentage)`. Admin service normalizes `student_results` from List→Map (same pattern as teacher service) and adds `grade` to SELECT.

**Tech Stack:** Flutter + Dart, Supabase (data already has `passed`, `percentage`, `grade` in `student_results`), Riverpod.

**Current branch:** `fix/exam-session-bugs` — work builds on top of this branch.

---

## File Map

**Create:**
- `lib/utils/score_helper.dart` — `getColor(bool?)`, `formatScore(dynamic)`, `getMessage(bool?)`
- `test/score_helper_test.dart`

**Modify:**
- `lib/services/admin/admin_exam_detail_service.dart` — `getExamSessions()`: add `grade` to SELECT + normalize `student_results` List→Map
- `lib/screens/teacher/exam_detail/sections/sessions_section.dart` — use `percentage`+`grade`+`passed`, drop hardcoded `>=70`
- `lib/screens/admin/exam_detail/sections/sessions_section.dart` — same + fix existing `List?` cast bug
- `lib/screens/teacher/exam_monitor/sections/session_cards/completed_session_card.dart` — remove `%`, add grade, fix failed color `orange→red`
- `lib/screens/student/exam_result/exam_result_notifier.dart` — replace `getScoreColor`/`getScoreMessage` with `ScoreHelper`
- `lib/screens/student/exam_result/sections/score_card_section.dart` — color from `examResult['passed']`
- `lib/screens/student/student_result_detail/student_result_detail_notifier.dart` — replace `getScoreColor` with `ScoreHelper`
- `lib/screens/student/student_result_detail/sections/score_overview_section.dart` — new display format
- `lib/screens/student/student_results/sections/result_card.dart` — replace inline logic, remove `%`
- `lib/screens/student/dashboard/sections/recent_results/result_card.dart` — replace inline logic
- `lib/screens/student/student_subject_detail/student_subject_detail_notifier.dart` — remove `getScoreColor`
- `lib/screens/student/student_subject_detail/sections/exam_list/completed_exam_card.dart` — use `ScoreHelper`, remove `%`

---

### Task 1: Create ScoreHelper utility + tests

**Files:**
- Create: `lib/utils/score_helper.dart`
- Create: `test/score_helper_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
// test/score_helper_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:cbt_system/utils/score_helper.dart';
import 'package:cbt_system/theme/app_theme.dart';

void main() {
  group('ScoreHelper.getColor', () {
    test('returns materialGreen when passed is true', () {
      expect(ScoreHelper.getColor(true), AppTheme.materialGreen);
    });
    test('returns materialRed when passed is false', () {
      expect(ScoreHelper.getColor(false), AppTheme.materialRed);
    });
    test('returns grey when passed is null', () {
      expect(ScoreHelper.getColor(null), Colors.grey);
    });
  });

  group('ScoreHelper.formatScore', () {
    test('integer-like double returns without decimal', () {
      expect(ScoreHelper.formatScore(80.0), '80');
    });
    test('plain int returns without decimal', () {
      expect(ScoreHelper.formatScore(100), '100');
    });
    test('decimal value returns with 1 decimal place', () {
      expect(ScoreHelper.formatScore(75.5), '75.5');
    });
    test('zero returns 0', () {
      expect(ScoreHelper.formatScore(0), '0');
    });
    test('null returns Belum', () {
      expect(ScoreHelper.formatScore(null), 'Belum');
    });
  });

  group('ScoreHelper.getMessage', () {
    test('passed true returns success message', () {
      expect(ScoreHelper.getMessage(true), 'Selamat! Anda lulus ujian ini.');
    });
    test('passed false returns encouragement message', () {
      expect(
        ScoreHelper.getMessage(false),
        'Perlu perbaikan. Jangan menyerah dan terus semangat belajar!',
      );
    });
    test('passed null returns empty string', () {
      expect(ScoreHelper.getMessage(null), '');
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```
flutter test test/score_helper_test.dart
```
Expected: FAIL — `Target of URI doesn't exist: 'package:cbt_system/utils/score_helper.dart'`

- [ ] **Step 3: Create ScoreHelper**

```dart
// lib/utils/score_helper.dart
// Utilitas terpusat untuk tampilan nilai — dipakai oleh semua screen.
// Standar: tanpa satuan, warna dari field `passed` DB, bukan threshold hardcode.

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ScoreHelper {
  ScoreHelper._();

  // Warna dari field `passed` DB (dihitung berdasarkan exam_type.passing_score).
  // null = belum ada hasil → abu-abu.
  static Color getColor(bool? passed) {
    if (passed == null) return Colors.grey;
    return passed ? AppTheme.materialGreen : AppTheme.materialRed;
  }

  // Format skor tanpa satuan: 80.0 → "80", 75.5 → "75.5", null → "Belum"
  static String formatScore(dynamic percentage) {
    if (percentage == null) return 'Belum';
    final val = (percentage as num).toDouble();
    return val % 1 == 0 ? val.toInt().toString() : val.toStringAsFixed(1);
  }

  // Pesan motivasi berdasarkan kelulusan dari DB.
  static String getMessage(bool? passed) {
    if (passed == null) return '';
    return passed
        ? 'Selamat! Anda lulus ujian ini.'
        : 'Perlu perbaikan. Jangan menyerah dan terus semangat belajar!';
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

```
flutter test test/score_helper_test.dart
```
Expected: 9/9 PASS

- [ ] **Step 5: Commit**

```
git add lib/utils/score_helper.dart test/score_helper_test.dart
git commit -m "feat: tambah ScoreHelper — getColor/formatScore/getMessage terpusat"
```

---

### Task 2: Admin service — add `grade`, normalize student_results

**Files:**
- Modify: `lib/services/admin/admin_exam_detail_service.dart`

Context: `getExamSessions()` saat ini SELECT `score, percentage, passed` (tanpa `grade`) dan mengembalikan `student_results` sebagai raw List (Supabase one-to-many). `CompletedSessionCard` dan `sessions_section.dart` admin keduanya mengharapkan `student_results` sebagai `Map?` (setelah normalisasi), sama seperti yang dilakukan `TeacherSessionService`.

- [ ] **Step 1: Update `getExamSessions()` di `lib/services/admin/admin_exam_detail_service.dart`**

Ganti SELECT `student_results(score, percentage, passed)` menjadi versi baru dengan `grade`, lalu tambahkan normalisasi setelah fetch.

Cari blok ini (sekitar baris 65–84):
```dart
  static Future<List<Map<String, dynamic>>> getExamSessions(
      String examId) async {
    final result = await _supabase
        .from('student_exam_sessions')
        .select('''
          id,
          student_id,
          start_time,
          end_time,
          status,
          remaining_time,
          is_flagged,
          violation_count,
          users!inner(full_name, email),
          student_results(score, percentage, passed)
        ''')
        .eq('exam_id', examId)
        .order('start_time', ascending: false);
    return List<Map<String, dynamic>>.from(result);
  }
```

Ganti dengan:
```dart
  static Future<List<Map<String, dynamic>>> getExamSessions(
      String examId) async {
    final result = await _supabase
        .from('student_exam_sessions')
        .select('''
          id,
          student_id,
          start_time,
          end_time,
          status,
          remaining_time,
          is_flagged,
          violation_count,
          users!inner(full_name, email),
          student_results(score, percentage, grade, passed)
        ''')
        .eq('exam_id', examId)
        .order('start_time', ascending: false);

    final sessions = List<Map<String, dynamic>>.from(result);

    // Normalisasi student_results: Supabase kembalikan List (one-to-many),
    // ambil elemen pertama atau null — sama seperti TeacherSessionService.
    for (final session in sessions) {
      final raw = session['student_results'];
      if (raw is List && raw.isNotEmpty) {
        session['student_results'] = Map<String, dynamic>.from(raw.first as Map);
      } else {
        session['student_results'] = null;
      }
    }

    return sessions;
  }
```

- [ ] **Step 2: Run all tests**

```
flutter test --no-pub
```
Expected: semua test PASS (160+ tests)

- [ ] **Step 3: Commit**

```
git add lib/services/admin/admin_exam_detail_service.dart
git commit -m "fix(admin): normalisasi student_results List→Map di getExamSessions + tambah grade"
```

---

### Task 3: Teacher sessions_section — gunakan percentage + grade + ScoreHelper

**Files:**
- Modify: `lib/screens/teacher/exam_detail/sections/sessions_section.dart`

Context: File ini sudah dipatch di bug fix sebelumnya (Bug 1) — `student_results` sekarang di-cast sebagai `Map?` dan `score` diambil via `results?['score']`. Task ini mengganti `score` dengan `percentage`+`grade`, mengganti warna hardcoded `>=70` dengan `ScoreHelper.getColor(passed)`.

Baris yang berubah: sekitar 74–133.

- [ ] **Step 1: Update `_buildSessionItem` di teacher `sessions_section.dart`**

Ganti blok dari `final results =` sampai penutup trailing Column:

```dart
    // student_results sudah dinormalisasi jadi Map? oleh TeacherSessionService
    final results = session['student_results'] as Map<String, dynamic>?;
    final percentage = results?['percentage'];
    final grade = results?['grade'] as String?;
    final passed = results?['passed'] as bool?;
```

Ganti trailing (blok if `score != null` di dalam Column):
```dart
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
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
            if (percentage != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  grade != null
                      ? '${ScoreHelper.formatScore(percentage)}  $grade'
                      : ScoreHelper.formatScore(percentage),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: ScoreHelper.getColor(passed),
                  ),
                ),
              ),
          ],
        ),
```

Tambahkan import di atas file:
```dart
import '../../../../utils/score_helper.dart';
```

- [ ] **Step 2: Run all tests**

```
flutter test --no-pub
```
Expected: semua test PASS

- [ ] **Step 3: Commit**

```
git add lib/screens/teacher/exam_detail/sections/sessions_section.dart
git commit -m "feat(teacher): sessions_section gunakan percentage+grade+ScoreHelper"
```

---

### Task 4: Admin sessions_section — fix List cast + gunakan percentage + grade + ScoreHelper

**Files:**
- Modify: `lib/screens/admin/exam_detail/sections/sessions_section.dart`

Context: File ini BELUM dipatch — masih punya bug `as List? ?? []` (sama seperti teacher sebelum Bug 1 fix) DAN masih pakai `score` + hardcoded `>=70`. Setelah Task 2, `student_results` sudah dinormalisasi jadi `Map?` oleh service, jadi cast bisa langsung `Map?`.

- [ ] **Step 1: Update `_buildSessionItem` di admin `sessions_section.dart`**

Ganti blok lines 74–136 (dari `final resultsList` sampai penutup trailing Column):

```dart
    // student_results sudah dinormalisasi jadi Map? oleh AdminExamDetailService
    final results = session['student_results'] as Map<String, dynamic>?;
    final percentage = results?['percentage'];
    final grade = results?['grade'] as String?;
    final passed = results?['passed'] as bool?;
```

Ganti trailing:
```dart
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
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
            if (percentage != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  grade != null
                      ? '${ScoreHelper.formatScore(percentage)}  $grade'
                      : ScoreHelper.formatScore(percentage),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: ScoreHelper.getColor(passed),
                  ),
                ),
              ),
          ],
        ),
```

Tambahkan import:
```dart
import '../../../../utils/score_helper.dart';
```

- [ ] **Step 2: Run all tests**

```
flutter test --no-pub
```
Expected: semua test PASS

- [ ] **Step 3: Commit**

```
git add lib/screens/admin/exam_detail/sections/sessions_section.dart
git commit -m "feat(admin): sessions_section fix cast + gunakan percentage+grade+ScoreHelper"
```

---

### Task 5: CompletedSessionCard — remove %, add grade, fix failed color orange→red

**Files:**
- Modify: `lib/screens/teacher/exam_monitor/sections/session_cards/completed_session_card.dart`

Context: Card ini dipakai oleh teacher monitor DAN admin monitor. Saat ini:
- Tampilkan `'${percentage.toStringAsFixed(0)}%'` → harus jadi tanpa `%`
- `passed == false` → `materialOrange` → harus `materialRed`
- Tidak tampilkan grade → tambahkan

`student_results` sudah diambil sebagai `Map?` di baris 23–25 (sudah benar dari refactor guard-mode).

- [ ] **Step 1: Update trailing di `completed_session_card.dart`**

Ganti blok trailing (lines 46–73) dengan:

```dart
        trailing: SizedBox(
          width: 72,
          child: Align(
            alignment: Alignment.centerRight,
            child: percentage != null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        ScoreHelper.formatScore(percentage),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: ScoreHelper.getColor(passed),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (results?['grade'] != null)
                        Text(
                          results!['grade'] as String,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: ScoreHelper.getColor(passed),
                          ),
                          maxLines: 1,
                        ),
                    ],
                  )
                : Text(
                    'Belum',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
        ),
```

Tambahkan import:
```dart
import '../../../../../utils/score_helper.dart';
```

Hapus baris `final passed = results?['passed'] as bool?;` yang lama (baris 25) karena `passed` sekarang dipakai via `ScoreHelper.getColor(passed)`. Tapi `passed` masih perlu untuk `ScoreHelper.getColor` — jadi biarkan baris itu tetap ada. Pastikan line 23–25 masih ada:
```dart
    final results = session['student_results'] as Map<String, dynamic>?;
    final percentage = results?['percentage'] as double?;
    final passed = results?['passed'] as bool?;
```

Catatan: `results?['grade']` diakses langsung di trailing, bukan via variable baru.

- [ ] **Step 2: Run all tests**

```
flutter test --no-pub
```
Expected: semua test PASS

- [ ] **Step 3: Commit**

```
git add lib/screens/teacher/exam_monitor/sections/session_cards/completed_session_card.dart
git commit -m "feat(monitor): CompletedSessionCard hapus %, tambah grade, fix warna failed"
```

---

### Task 6: Student exam_result — ScoreHelper menggantikan hardcoded helpers

**Files:**
- Modify: `lib/screens/student/exam_result/exam_result_notifier.dart`
- Modify: `lib/screens/student/exam_result/sections/score_card_section.dart`

Context: `exam_result_notifier.dart` punya dua static method dengan threshold hardcode:
- `getScoreColor(double percentage)` — >= 81 hijau, >= 75 biru, < 75 merah
- `getScoreMessage(double percentage)` — tiga pesan berbeda threshold

`score_card_section.dart` memanggil kedua method tersebut dengan `score` (dari `examResult['percentage']`). `examResult` berasal dari `SELECT *` di `getExamResult()` sehingga field `passed` tersedia.

- [ ] **Step 1: Update `exam_result_notifier.dart`**

Ganti dua static method (lines 83–95):

```dart
  // Warna nilai — delegasi ke ScoreHelper (berdasarkan field passed dari DB)
  // Dipanggil oleh: score_card_section.dart
  static Color getScoreColor(bool? passed) =>
      ScoreHelper.getColor(passed);

  // Pesan motivasi — delegasi ke ScoreHelper (berdasarkan field passed dari DB)
  // Dipanggil oleh: score_card_section.dart
  static String getScoreMessage(bool? passed) =>
      ScoreHelper.getMessage(passed);
```

Tambahkan import:
```dart
import '../../../utils/score_helper.dart';
```

- [ ] **Step 2: Update `score_card_section.dart`**

Ganti baris 26–27:
```dart
    final double score = (examResult['percentage'] ?? 0).toDouble();
    final scoreColor = ExamResultNotifier.getScoreColor(score);
```

Dengan:
```dart
    final bool? passed = examResult['passed'] as bool?;
    final scoreColor = ExamResultNotifier.getScoreColor(passed);
```

Ganti baris di dalam Text widget (score display) sekitar line 92–93:
```dart
                      score % 1 == 0 ? score.toInt().toString() : score.toStringAsFixed(1),
```
Dengan:
```dart
                      ScoreHelper.formatScore(examResult['percentage']),
```

Ganti pemanggilan `getScoreMessage` sekitar line 106:
```dart
                  : ExamResultNotifier.getScoreMessage(score),
```
Dengan:
```dart
                  : ExamResultNotifier.getScoreMessage(passed),
```

Tambahkan import:
```dart
import '../../../../utils/score_helper.dart';
```

- [ ] **Step 3: Run all tests**

```
flutter test --no-pub
```
Expected: semua test PASS

- [ ] **Step 4: Commit**

```
git add lib/screens/student/exam_result/exam_result_notifier.dart lib/screens/student/exam_result/sections/score_card_section.dart
git commit -m "feat(student): exam_result gunakan ScoreHelper.getColor berdasarkan passed"
```

---

### Task 7: Student result detail — ScoreHelper + format baru

**Files:**
- Modify: `lib/screens/student/student_result_detail/student_result_detail_notifier.dart`
- Modify: `lib/screens/student/student_result_detail/sections/score_overview_section.dart`

Context: `student_result_detail_notifier.dart` punya `getScoreColor(double percentage)` dengan threshold >= 80 hijau, >= 75 orange. `score_overview_section.dart` tampilkan `'Grade $grade (${percentage.toStringAsFixed(1)})'` — harus diubah ke format `'$score  $grade'` (tanpa satuan).

- [ ] **Step 1: Update `student_result_detail_notifier.dart`**

Ganti method `getScoreColor` (lines 169–175):
```dart
  // Warna nilai — delegasi ke ScoreHelper (berdasarkan field passed dari DB)
  // Dipanggil oleh: score_overview_section.dart
  static Color getScoreColor(bool? passed) =>
      ScoreHelper.getColor(passed);
```

Tambahkan import:
```dart
import '../../../utils/score_helper.dart';
```

- [ ] **Step 2: Update `score_overview_section.dart`**

Ganti baris 27–29:
```dart
    final percentage = (result['percentage'] ?? 0).toDouble();
    final grade = result['grade'] ?? 'T';
    final scoreColor = StudentResultDetailNotifier.getScoreColor(percentage);
```
Dengan:
```dart
    final bool? passed = result['passed'] as bool?;
    final percentage = result['percentage'];
    final grade = result['grade'] as String? ?? '-';
    final scoreColor = StudentResultDetailNotifier.getScoreColor(passed);
```

Ganti baris Text format di line 71:
```dart
                  'Grade $grade (${percentage.toStringAsFixed(1)})',
```
Dengan:
```dart
                  '${ScoreHelper.formatScore(percentage)}  $grade',
```

Tambahkan import:
```dart
import '../../../../utils/score_helper.dart';
```

- [ ] **Step 3: Run all tests**

```
flutter test --no-pub
```
Expected: semua test PASS

- [ ] **Step 4: Commit**

```
git add lib/screens/student/student_result_detail/student_result_detail_notifier.dart lib/screens/student/student_result_detail/sections/score_overview_section.dart
git commit -m "feat(student): result_detail gunakan ScoreHelper + format skor tanpa satuan"
```

---

### Task 8: Student results list card — ScoreHelper + hapus %

**Files:**
- Modify: `lib/screens/student/student_results/sections/result_card.dart`

Context: Card ini punya inline logic warna (>= 80 hijau, >= 60 orange, < 60 merah) dan tampilkan `'${score.toStringAsFixed(1)}%'`. Data berasal dari `getStudentResults()` yang pakai `SELECT *` sehingga `passed` dan `grade` tersedia.

- [ ] **Step 1: Update `result_card.dart`**

Ganti lines 19–28:
```dart
    final score = (result['percentage'] ?? 0).toDouble();

    Color scoreColor;
    if (score >= 80) {
      scoreColor = AppTheme.materialGreen;
    } else if (score >= 60) {
      scoreColor = AppTheme.accentYellowOrange;
    } else {
      scoreColor = AppTheme.materialRed;
    }
```
Dengan:
```dart
    final bool? passed = result['passed'] as bool?;
    final scoreColor = ScoreHelper.getColor(passed);
```

Ganti Text score badge (line 63):
```dart
                      '${score.toStringAsFixed(1)}%',
```
Dengan:
```dart
                      ScoreHelper.formatScore(result['percentage']),
```

Tambahkan import:
```dart
import '../../../../utils/score_helper.dart';
```

Hapus import `'../../../../theme/app_theme.dart'` HANYA jika tidak ada referensi lain ke `AppTheme` di file. Cek dulu — jika masih dipakai (misalnya untuk spacing constants), biarkan.

- [ ] **Step 2: Run all tests**

```
flutter test --no-pub
```
Expected: semua test PASS

- [ ] **Step 3: Commit**

```
git add lib/screens/student/student_results/sections/result_card.dart
git commit -m "feat(student): student_results result_card gunakan ScoreHelper, hapus %"
```

---

### Task 9: Dashboard result card + subject detail card — ScoreHelper

**Files:**
- Modify: `lib/screens/student/dashboard/sections/recent_results/result_card.dart`
- Modify: `lib/screens/student/student_subject_detail/student_subject_detail_notifier.dart`
- Modify: `lib/screens/student/student_subject_detail/sections/exam_list/completed_exam_card.dart`

**Sub-task A: Dashboard result_card**

Context: `dashboard/sections/recent_results/result_card.dart` punya inline logic warna (>= 80/60/<60) dan tampilkan `percentage.toStringAsFixed(1)` (sudah tanpa %). Data dari `getRecentStudentResults()` yang pakai `SELECT *` sehingga `passed` tersedia.

- [ ] **Step 1: Update dashboard `result_card.dart`**

Ganti lines 23–32:
```dart
    final percentage = (result['percentage'] ?? 0).toDouble();

    Color scoreColor;
    if (percentage >= 80) {
      scoreColor = AppTheme.materialGreen;
    } else if (percentage >= 60) {
      scoreColor = AppTheme.accentYellowOrange;
    } else {
      scoreColor = AppTheme.materialRed;
    }
```
Dengan:
```dart
    final bool? passed = result['passed'] as bool?;
    final scoreColor = ScoreHelper.getColor(passed);
```

Ganti Text score (line 77):
```dart
                      percentage.toStringAsFixed(1),
```
Dengan:
```dart
                      ScoreHelper.formatScore(result['percentage']),
```

Tambahkan import:
```dart
import '../../../../../utils/score_helper.dart';
```

**Sub-task B: student_subject_detail_notifier.dart**

Context: Punya `getScoreColor(double percentage)` static method dengan threshold >= 80/60. Dipakai oleh `completed_exam_card.dart`.

- [ ] **Step 2: Update `student_subject_detail_notifier.dart`**

Ganti method `getScoreColor` (lines 124–129):
```dart
  // Warna nilai — delegasi ke ScoreHelper (berdasarkan field passed dari DB)
  // Dipanggil oleh: completed_exam_card.dart
  static Color getScoreColor(bool? passed) =>
      ScoreHelper.getColor(passed);
```

Tambahkan import:
```dart
import '../../../utils/score_helper.dart';
```

**Sub-task C: completed_exam_card.dart**

Context: Memanggil `getScoreColor(percentage)` dan tampilkan `percentage.toStringAsFixed(1)`. Perlu ganti ke `getScoreColor(result['passed'])` dan format baru. `result` dari `exam['student_results']` yang pakai `SELECT *` di `StudentSubjectDetailNotifier`, field `passed` tersedia.

- [ ] **Step 3: Update `completed_exam_card.dart`**

Ganti lines 25–26:
```dart
    final percentage = (result['percentage'] ?? 0).toDouble();
    final scoreColor = StudentSubjectDetailNotifier.getScoreColor(percentage);
```
Dengan:
```dart
    final bool? passed = result['passed'] as bool?;
    final scoreColor = StudentSubjectDetailNotifier.getScoreColor(passed);
```

Ganti Text score badge (line 79):
```dart
                      percentage.toStringAsFixed(1),
```
Dengan:
```dart
                      ScoreHelper.formatScore(result['percentage']),
```

Tambahkan import:
```dart
import '../../../../../utils/score_helper.dart';
```

- [ ] **Step 4: Run all tests**

```
flutter test --no-pub
```
Expected: semua test PASS (160+ tests)

- [ ] **Step 5: Commit**

```
git add lib/screens/student/dashboard/sections/recent_results/result_card.dart
git add lib/screens/student/student_subject_detail/student_subject_detail_notifier.dart
git add lib/screens/student/student_subject_detail/sections/exam_list/completed_exam_card.dart
git commit -m "feat(student): dashboard + subject_detail gunakan ScoreHelper"
```
