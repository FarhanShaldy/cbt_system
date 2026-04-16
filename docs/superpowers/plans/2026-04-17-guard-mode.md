# Guard Mode Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implementasi Guard Mode — sistem keamanan anti-kecurangan dua lapis (prevention + detection) yang mencakup Android Screen Pinning, web fullscreen lock, alarm tidak bisa diheningkan, dan terminasi paksa sesi oleh guru dengan score 0.

**Architecture:** `GuardModeService` sebagai koordinator utama bersifat platform-aware: mobile menggunakan Android `startLockTask()` via `MethodChannel` (Kotlin), web menggunakan `dart:html` untuk fullscreen dan keyboard blocking melalui conditional import. Pelanggaran dicatat di Supabase dan ditampilkan realtime di monitor guru via polling 5 detik yang sudah ada.

**Tech Stack:** Flutter, Dart, Riverpod, Supabase (supabase_flutter), flutter_local_notifications ^17, Android MethodChannel (Kotlin), dart:html (Flutter Web)

**Spec:** `docs/superpowers/specs/2026-04-17-guard-mode-design.md`

---

## File Map

### Dibuat Baru
| File | Tanggung Jawab |
|---|---|
| `supabase/migrations/20260417_guard_mode.sql` | Tambah kolom `guard_mode` ke `exams` dan `violation_count` ke `student_exam_sessions` |
| `lib/services/guard_mode_platform_stub.dart` | Stub no-op untuk platform non-web (mobile) |
| `lib/services/guard_mode_platform_web.dart` | Implementasi web: dart:html fullscreen + keyboard blocking |
| `lib/services/guard_mode_channel.dart` | Dart wrapper MethodChannel untuk Android screen pinning |
| `lib/services/guard_mode_service.dart` | Koordinator utama: aktivasi, alarm, deaktivasi, platform routing |
| `lib/screens/student/exam/widgets/guard_mode_overlay.dart` | Overlay merah yang muncul di web saat siswa keluar fullscreen |
| `lib/screens/teacher/exam_monitor/sections/session_cards/terminate_session_dialog.dart` | Upgrade dari end_session_dialog: warning score 0 + daftar konsekuensi |

### Dimodifikasi
| File | Perubahan |
|---|---|
| `android/app/src/main/AndroidManifest.xml` | Tambah permission `ACCESS_NOTIFICATION_POLICY` |
| `android/app/src/main/kotlin/com/example/cbt_system/MainActivity.kt` | Tambah MethodChannel handler untuk `startLockTask` / `stopLockTask` |
| `lib/services/student/student_session_service.dart` | Tambah `recordViolation`, `checkSessionStatus`, `deleteSession` |
| `lib/services/teacher/teacher_session_service.dart` | Tambah `terminateStudentSession` |
| `lib/services/teacher/teacher_exam_service.dart` | Include `guard_mode` di semua SELECT, `createExam`, `updateExam` |
| `lib/screens/teacher/exam_creation/exam_creation_notifier.dart` | Tambah field `guardMode` + `toggleGuardMode()` |
| `lib/screens/teacher/exam_creation/sections/settings_section.dart` | Tambah SwitchListTile Guard Mode |
| `lib/screens/teacher/exam_edit/exam_edit_notifier.dart` | Tambah field `guardMode` + `toggleGuardMode()` + load dari DB |
| `lib/screens/teacher/exam_edit/sections/settings_section.dart` | Tambah SwitchListTile Guard Mode |
| `lib/screens/student/exam/exam_notifier.dart` | Tambah `guardModeEnabled`, `terminatedByProctor`, `onViolationDetected()`, cek terminasi di `_onTick()` |
| `lib/screens/student/exam/exam_screen.dart` | Integrasi Guard Mode lifecycle + GuardModeRequiredScreen |
| `lib/screens/student/exam_result/exam_result_notifier.dart` | Tambah `terminatedByProctor` di state + load dari session status |
| `lib/screens/student/exam_result/sections/score_card_section.dart` | Tampilkan banner merah "Sesi dihentikan pengawas" jika terminated |
| `lib/screens/teacher/exam_monitor/exam_monitor_notifier.dart` | Tambah `terminateStudentSession()` + sort flagged ke atas |
| `lib/screens/teacher/exam_monitor/sections/session_cards/active_session_card.dart` | Highlight merah + badge CURANG + violation_count jika `is_flagged=true` |
| `lib/screens/teacher/exam_monitor/exam_monitor_screen.dart` | Ganti referensi `EndSessionDialog` → `TerminateSessionDialog` |

---

## Task 1: SQL Migration + Android Permission

**Files:**
- Create: `supabase/migrations/20260417_guard_mode.sql`
- Modify: `android/app/src/main/AndroidManifest.xml`

- [ ] **Step 1: Buat file migrasi SQL**

```sql
-- supabase/migrations/20260417_guard_mode.sql

-- Tambah kolom guard_mode ke tabel exams
ALTER TABLE exams
  ADD COLUMN IF NOT EXISTS guard_mode BOOLEAN DEFAULT false;

-- Tambah kolom violation_count ke tabel student_exam_sessions
ALTER TABLE student_exam_sessions
  ADD COLUMN IF NOT EXISTS violation_count INTEGER DEFAULT 0;
```

- [ ] **Step 2: Jalankan migrasi di Supabase dashboard**

Buka Supabase project → SQL Editor → paste isi file di atas → Run.
Verifikasi kolom muncul di tabel `exams` dan `student_exam_sessions`.

- [ ] **Step 3: Tambah permission di AndroidManifest.xml**

Di `android/app/src/main/AndroidManifest.xml`, tambahkan permission setelah baris `POST_NOTIFICATIONS`:

```xml
<!-- Permission untuk notifikasi (Android 13+) -->
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<!-- Permission untuk bypass Do Not Disturb (Guard Mode alarm) -->
<uses-permission android:name="android.permission.ACCESS_NOTIFICATION_POLICY"/>
```

- [ ] **Step 4: Commit**

```bash
git add supabase/migrations/20260417_guard_mode.sql android/app/src/main/AndroidManifest.xml
git commit -m "feat: add guard_mode column to exams + violation_count to sessions"
```

---

## Task 2: StudentSessionService — recordViolation, checkSessionStatus, deleteSession

**Files:**
- Modify: `lib/services/student/student_session_service.dart`

- [ ] **Step 1: Tambah tiga method baru di akhir class `StudentSessionService`**

Buka `lib/services/student/student_session_service.dart`.
Tambahkan setelah method `loadRemainingTime`:

```dart
// Catat pelanggaran siswa — set is_flagged=true, increment violation_count
// Dipanggil oleh: exam_notifier.onViolationDetected()
static Future<void> recordViolation(String examId) async {
  final userId = AuthService.currentUser?.id;
  if (userId == null) return;

  debugPrint('StudentSessionService: recordViolation exam=$examId');

  // Fetch violation_count saat ini
  final session = await _supabase
      .from('student_exam_sessions')
      .select('violation_count')
      .eq('student_id', userId)
      .eq('exam_id', examId)
      .single();

  final currentCount = (session['violation_count'] as int?) ?? 0;

  await _supabase.from('student_exam_sessions').update({
    'is_flagged': true,
    'flag_reason': 'Student exited exam screen',
    'violation_count': currentCount + 1,
    'updated_at': DateTime.now().toIso8601String(),
  }).eq('student_id', userId).eq('exam_id', examId);
}

// Cek status sesi saat ini (untuk deteksi terminasi oleh guru)
// Return: 'In Progress' | 'Completed' | 'Terminated' | null
// Dipanggil oleh: exam_notifier._onTick() setiap 10 detik
static Future<String?> checkSessionStatus(String examId) async {
  final userId = AuthService.currentUser?.id;
  if (userId == null) return null;

  debugPrint('StudentSessionService: checkSessionStatus exam=$examId');
  final session = await _supabase
      .from('student_exam_sessions')
      .select('status')
      .eq('student_id', userId)
      .eq('exam_id', examId)
      .maybeSingle();

  return session?['status'] as String?;
}

// Hapus sesi yang baru dibuat jika siswa menolak Screen Pinning
// Dipanggil oleh: exam_screen.dart saat Guard Mode Required → [Keluar]
static Future<void> deleteSession(String examId) async {
  final userId = AuthService.currentUser?.id;
  if (userId == null) return;

  debugPrint('StudentSessionService: deleteSession exam=$examId');
  await _supabase
      .from('student_exam_sessions')
      .delete()
      .eq('student_id', userId)
      .eq('exam_id', examId);
}
```

- [ ] **Step 2: Commit**

```bash
git add lib/services/student/student_session_service.dart
git commit -m "feat: add recordViolation, checkSessionStatus, deleteSession to StudentSessionService"
```

---

## Task 3: TeacherSessionService — terminateStudentSession

**Files:**
- Modify: `lib/services/teacher/teacher_session_service.dart`

- [ ] **Step 1: Tambah method `terminateStudentSession` di class `TeacherSessionService`**

Buka `lib/services/teacher/teacher_session_service.dart`.
Tambahkan setelah method `endStudentSession`:

```dart
// Terminasi paksa sesi siswa: hapus jawaban, status=Terminated, score=0
// Dipanggil oleh: exam_monitor_notifier.terminateStudentSession()
static Future<void> terminateStudentSession(String sessionId) async {
  try {
    // 1. Fetch student_id dan exam_id dari session
    final session = await _supabase
        .from('student_exam_sessions')
        .select('student_id, exam_id')
        .eq('id', sessionId)
        .single();

    final studentId = session['student_id'] as String;
    final examId = session['exam_id'] as String;

    // 2. Hapus semua jawaban siswa untuk ujian ini
    await _supabase
        .from('student_answers')
        .delete()
        .eq('student_id', studentId)
        .eq('exam_id', examId);

    // 3. Update status sesi menjadi Terminated
    await _supabase.from('student_exam_sessions').update({
      'status': 'Terminated',
      'end_time': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', sessionId);

    // 4. Upsert student_results dengan score 0
    await _supabase.from('student_results').upsert({
      'student_id': studentId,
      'exam_id': examId,
      'score': 0,
      'percentage': 0,
      'grade': '0',
      'passed': false,
    }, onConflict: 'student_id,exam_id');

    debugPrint('TeacherSessionService: terminateStudentSession selesai — $sessionId');
  } catch (e) {
    debugPrint('Error terminating student session: $e');
    throw Exception('Gagal menghentikan sesi siswa');
  }
}
```

- [ ] **Step 2: Commit**

```bash
git add lib/services/teacher/teacher_session_service.dart
git commit -m "feat: add terminateStudentSession to TeacherSessionService"
```

---

## Task 4: TeacherExamService — include guard_mode

**Files:**
- Modify: `lib/services/teacher/teacher_exam_service.dart`

- [ ] **Step 1: Tambah `guard_mode` di `getExamDetails()`**

Buka `lib/services/teacher/teacher_exam_service.dart`.
Di method `getExamDetails()`, tambahkan `guard_mode` ke SELECT query:

```dart
final response = await _supabase
    .from('exams')
    .select('''
      id,
      title,
      description,
      start_time,
      end_time,
      status,
      randomize_questions,
      show_results_immediately,
      max_attempts,
      mc_weight,
      guard_mode,
      subject_id,
      class_id,
      exam_type_id,
      created_at,
      subjects(name),
      classes(name, grade_level),
      exam_types(name, duration_minutes)
    ''')
    .eq('id', examId)
    .single();
```

- [ ] **Step 2: Tambah `guard_mode` di `getAllExams()`**

Di method `getAllExams()`, tambahkan `guard_mode` ke SELECT:

```dart
final response = await _supabase
    .from('exams')
    .select('''
      id,
      title,
      description,
      start_time,
      end_time,
      status,
      guard_mode,
      subjects(name),
      classes(name, grade_level),
      exam_types(name),
      created_at
    ''')
    .eq('created_by', userId)
    .order('created_at', ascending: false);
```

- [ ] **Step 3: Commit**

```bash
git add lib/services/teacher/teacher_exam_service.dart
git commit -m "feat: include guard_mode in TeacherExamService queries"
```

---

## Task 5: Exam Creation — Guard Mode Toggle

**Files:**
- Modify: `lib/screens/teacher/exam_creation/exam_creation_notifier.dart`
- Modify: `lib/screens/teacher/exam_creation/sections/settings_section.dart`

- [ ] **Step 1: Tambah field `guardMode` di `ExamCreationState`**

Buka `lib/screens/teacher/exam_creation/exam_creation_notifier.dart`.

Di class `ExamCreationState`, tambahkan field setelah `showResultsImmediately`:

```dart
// ── Pengaturan ──────────────────────────────────────────────
final bool randomizeQuestions;
final bool showResultsImmediately;
final bool guardMode;          // ← tambahkan ini
```

Di constructor `const ExamCreationState(...)`, tambahkan parameter:

```dart
this.guardMode = false,        // ← tambahkan ini
```

Di `copyWith(...)`, tambahkan parameter dan assignment:

```dart
// Di parameter copyWith:
bool? guardMode,

// Di return ExamCreationState(...):
guardMode: guardMode ?? this.guardMode,
```

- [ ] **Step 2: Tambah `toggleGuardMode()` di `ExamCreationNotifier`**

Di class `ExamCreationNotifier`, di bagian GROUP: Pengaturan, tambahkan:

```dart
// Dipanggil oleh: settings_section.dart → SwitchListTile Guard Mode
void toggleGuardMode() =>
    state = state.copyWith(guardMode: !state.guardMode);
```

- [ ] **Step 3: Sertakan `guard_mode` saat `createExam()`**

Di method `createExam()`, di dalam map `examData`, tambahkan:

```dart
final examData = {
  'title': state.title.trim(),
  'description': state.description.trim(),
  'subject_id': state.selectedSubjectId,
  'class_id': state.selectedClassId,
  'exam_type_id': state.selectedExamTypeId,
  'start_time': state.startTime.toIso8601String(),
  'end_time': state.endTime.toIso8601String(),
  'status': state.selectedStatus,
  'randomize_questions': state.randomizeQuestions,
  'show_results_immediately': state.showResultsImmediately,
  'guard_mode': state.guardMode,           // ← tambahkan ini
  'max_attempts': 1,
  'mc_weight': mcWeight,
};
```

- [ ] **Step 4: Tambah SwitchListTile di `settings_section.dart` (creation)**

Buka `lib/screens/teacher/exam_creation/sections/settings_section.dart`.
Tambahkan SwitchListTile setelah `Tampilkan Hasil Langsung`:

```dart
@override
Widget build(BuildContext context, WidgetRef ref) {
  final state = ref.watch(examCreationProvider);
  final notifier = ref.read(examCreationProvider.notifier);

  return Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pengaturan',
              style: Theme.of(context).textTheme.headlineSmall),
          SwitchListTile(
            title: const Text('Acak Soal'),
            subtitle: const Text('Mengacak urutan soal secara acak'),
            value: state.randomizeQuestions,
            onChanged: (_) => notifier.toggleRandomizeQuestions(),
          ),
          SwitchListTile(
            title: const Text('Tampilkan Hasil Langsung'),
            subtitle: const Text('Siswa bisa melihat hasil setelah selesai'),
            value: state.showResultsImmediately,
            onChanged: (_) => notifier.toggleShowResultsImmediately(),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.shield_outlined),
            title: const Text('Guard Mode'),
            subtitle: const Text(
              'Aktifkan keamanan anti-kecurangan. Siswa tidak dapat keluar dari layar ujian.',
            ),
            value: state.guardMode,
            onChanged: (_) => notifier.toggleGuardMode(),
          ),
        ],
      ),
    ),
  );
}
```

- [ ] **Step 5: Commit**

```bash
git add lib/screens/teacher/exam_creation/exam_creation_notifier.dart \
        lib/screens/teacher/exam_creation/sections/settings_section.dart
git commit -m "feat: add Guard Mode toggle to exam creation"
```

---

## Task 6: Exam Edit — Guard Mode Toggle

**Files:**
- Modify: `lib/screens/teacher/exam_edit/exam_edit_notifier.dart`
- Modify: `lib/screens/teacher/exam_edit/sections/settings_section.dart`

- [ ] **Step 1: Tambah field `guardMode` di `ExamEditState`**

Buka `lib/screens/teacher/exam_edit/exam_edit_notifier.dart`.

Di class `ExamEditState`, tambahkan field setelah `showResultsImmediately`:

```dart
// Pengaturan
final bool randomizeQuestions;
final bool showResultsImmediately;
final bool guardMode;          // ← tambahkan ini
```

Di constructor `const ExamEditState(...)`, tambahkan:

```dart
this.guardMode = false,        // ← tambahkan ini
```

Di `copyWith(...)`, tambahkan di parameter dan return:

```dart
// Di parameter:
bool? guardMode,

// Di return:
guardMode: guardMode ?? this.guardMode,
```

- [ ] **Step 2: Load `guard_mode` dari DB saat `loadExam()`**

Di `ExamEditNotifier`, cari method yang memuat data ujian dari DB (biasanya `loadExam()` atau `loadInitialData()`). Di bagian di mana data dari Supabase di-assign ke state, tambahkan:

```dart
state = state.copyWith(
  // ... field yang sudah ada ...
  randomizeQuestions: examData['randomize_questions'] as bool? ?? false,
  showResultsImmediately: examData['show_results_immediately'] as bool? ?? true,
  guardMode: examData['guard_mode'] as bool? ?? false,  // ← tambahkan ini
  // ...
);
```

- [ ] **Step 3: Tambah `toggleGuardMode()` di `ExamEditNotifier`**

Di class `ExamEditNotifier`, di bagian Pengaturan:

```dart
// Dipanggil oleh: settings_section.dart → SwitchListTile Guard Mode
void toggleGuardMode() =>
    state = state.copyWith(guardMode: !state.guardMode);
```

- [ ] **Step 4: Sertakan `guard_mode` saat `updateExam()` atau `saveExam()`**

Di method yang membuild map data untuk `TeacherExamService.updateExam()`, tambahkan:

```dart
'guard_mode': state.guardMode,    // ← tambahkan ini
```

- [ ] **Step 5: Tambah SwitchListTile di `settings_section.dart` (edit)**

Buka `lib/screens/teacher/exam_edit/sections/settings_section.dart`.
Ikuti pola yang sama seperti Task 5 Step 4, tapi gunakan `examEditProvider`:

```dart
import '../exam_edit_notifier.dart';

class SettingsSection extends ConsumerWidget {
  const SettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Cek provider yang digunakan di file ini — bisa examEditProvider(examId)
    // Sesuaikan dengan pola yang sudah ada di file ini
    final state = ref.watch(/* provider yang ada */);
    final notifier = ref.read(/* provider yang ada */.notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pengaturan',
                style: Theme.of(context).textTheme.headlineSmall),
            SwitchListTile(
              title: const Text('Acak Soal'),
              subtitle: const Text('Mengacak urutan soal secara acak'),
              value: state.randomizeQuestions,
              onChanged: (_) => notifier.toggleRandomizeQuestions(),
            ),
            SwitchListTile(
              title: const Text('Tampilkan Hasil Langsung'),
              subtitle: const Text('Siswa bisa melihat hasil setelah selesai'),
              value: state.showResultsImmediately,
              onChanged: (_) => notifier.toggleShowResultsImmediately(),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.shield_outlined),
              title: const Text('Guard Mode'),
              subtitle: const Text(
                'Aktifkan keamanan anti-kecurangan. Siswa tidak dapat keluar dari layar ujian.',
              ),
              value: state.guardMode,
              onChanged: (_) => notifier.toggleGuardMode(),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 6: Commit**

```bash
git add lib/screens/teacher/exam_edit/exam_edit_notifier.dart \
        lib/screens/teacher/exam_edit/sections/settings_section.dart
git commit -m "feat: add Guard Mode toggle to exam edit"
```

---

## Task 7: GuardModeService — Core Service

Membuat tiga file: stub untuk mobile, implementasi web, dan service utama.

**Files:**
- Create: `lib/services/guard_mode_platform_stub.dart`
- Create: `lib/services/guard_mode_platform_web.dart`
- Create: `lib/services/guard_mode_channel.dart`
- Create: `lib/services/guard_mode_service.dart`

- [ ] **Step 1: Buat stub file (untuk platform mobile/non-web)**

```dart
// lib/services/guard_mode_platform_stub.dart
// Stub no-op untuk platform non-web. Semua method kosong.

class GuardModePlatformImpl {
  static void activate(void Function() onViolation) {}
  static void deactivate() {}
  static void reenterFullscreen() {}
}
```

- [ ] **Step 2: Buat web implementation file**

```dart
// lib/services/guard_mode_platform_web.dart
// Implementasi web menggunakan dart:html
// Hanya di-compile untuk target Flutter Web

// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

class GuardModePlatformImpl {
  static void Function()? _onViolation;
  static html.EventListener? _keydownListener;
  static html.EventListener? _visibilityListener;
  static html.EventListener? _blurListener;
  static html.EventListener? _fullscreenListener;
  static html.EventListener? _beforeUnloadListener;

  static void activate(void Function() onViolation) {
    _onViolation = onViolation;
    _requestFullscreen();
    _setupKeydownBlocking();
    _setupVisibilityDetection();
    _setupBlurDetection();
    _setupFullscreenDetection();
    _setupBeforeUnload();
  }

  static void deactivate() {
    _onViolation = null;
    _exitFullscreen();
    _removeAllListeners();
  }

  static void reenterFullscreen() {
    _requestFullscreen();
  }

  static void _requestFullscreen() {
    try {
      html.document.documentElement?.requestFullscreen();
    } catch (_) {}
  }

  static void _exitFullscreen() {
    try {
      if (html.document.fullscreenElement != null) {
        html.document.exitFullscreen();
      }
    } catch (_) {}
  }

  static void _setupKeydownBlocking() {
    _keydownListener = (html.Event event) {
      if (event is html.KeyboardEvent && _isDangerousShortcut(event)) {
        event.preventDefault();
        event.stopPropagation();
      }
    };
    html.window.addEventListener('keydown', _keydownListener!);
  }

  static bool _isDangerousShortcut(html.KeyboardEvent e) {
    final ctrl = e.ctrlKey || e.metaKey;
    final alt = e.altKey;
    final key = e.key?.toLowerCase() ?? '';
    final code = e.code?.toLowerCase() ?? '';

    if (ctrl && key == 'w') return true;        // tutup tab
    if (ctrl && key == 't') return true;        // tab baru
    if (ctrl && key == 'n') return true;        // window baru
    if (ctrl && key == 'tab') return true;      // pindah tab
    if (ctrl && (key == 'r')) return true;      // refresh
    if (ctrl && key == 'l') return true;        // address bar
    if (ctrl && e.shiftKey && key == 'i') return true; // devtools
    if (code == 'f5') return true;              // refresh
    if (code == 'f11') return true;             // toggle fullscreen
    if (alt && code == 'f4') return true;       // tutup browser
    if (ctrl && code == 'escape') return true;  // start menu
    return false;
  }

  static void _setupVisibilityDetection() {
    _visibilityListener = (html.Event _) {
      if (html.document.visibilityState == 'hidden') {
        _onViolation?.call();
      }
    };
    html.document.addEventListener('visibilitychange', _visibilityListener!);
  }

  static void _setupBlurDetection() {
    _blurListener = (html.Event _) {
      _onViolation?.call();
    };
    html.window.addEventListener('blur', _blurListener!);
  }

  static void _setupFullscreenDetection() {
    _fullscreenListener = (html.Event _) {
      if (html.document.fullscreenElement == null) {
        _onViolation?.call();
      }
    };
    html.document.addEventListener('fullscreenchange', _fullscreenListener!);
  }

  static void _setupBeforeUnload() {
    _beforeUnloadListener = (html.Event event) {
      if (event is html.BeforeUnloadEvent) {
        event.returnValue = '';
      }
    };
    html.window.addEventListener('beforeunload', _beforeUnloadListener!);
  }

  static void _removeAllListeners() {
    if (_keydownListener != null) {
      html.window.removeEventListener('keydown', _keydownListener!);
      _keydownListener = null;
    }
    if (_visibilityListener != null) {
      html.document.removeEventListener('visibilitychange', _visibilityListener!);
      _visibilityListener = null;
    }
    if (_blurListener != null) {
      html.window.removeEventListener('blur', _blurListener!);
      _blurListener = null;
    }
    if (_fullscreenListener != null) {
      html.document.removeEventListener('fullscreenchange', _fullscreenListener!);
      _fullscreenListener = null;
    }
    if (_beforeUnloadListener != null) {
      html.window.removeEventListener('beforeunload', _beforeUnloadListener!);
      _beforeUnloadListener = null;
    }
  }
}
```

- [ ] **Step 3: Buat Dart MethodChannel wrapper untuk Android screen pinning**

```dart
// lib/services/guard_mode_channel.dart
// Wrapper MethodChannel untuk memanggil Android startLockTask/stopLockTask

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class GuardModeChannel {
  static const _channel =
      MethodChannel('com.example.cbt_system/screen_pinning');

  // Return true jika berhasil, false jika gagal (misal perangkat tidak support)
  static Future<bool> startLockTask() async {
    if (kIsWeb) return false;
    try {
      final result = await _channel.invokeMethod<bool>('startLockTask');
      return result ?? false;
    } catch (e) {
      debugPrint('GuardModeChannel: startLockTask error: $e');
      return false;
    }
  }

  static Future<void> stopLockTask() async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>('stopLockTask');
    } catch (e) {
      debugPrint('GuardModeChannel: stopLockTask error: $e');
    }
  }
}
```

- [ ] **Step 4: Buat GuardModeService utama**

```dart
// lib/services/guard_mode_service.dart
// Koordinator utama Guard Mode — platform-aware
// Routing ke web implementation atau Android MethodChannel

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'guard_mode_channel.dart';
import 'guard_mode_platform_stub.dart'
    if (dart.library.html) 'guard_mode_platform_web.dart';

class GuardModeService {
  static bool _isActive = false;
  static bool get isActive => _isActive;

  static final _notifications = FlutterLocalNotificationsPlugin();
  static bool _notificationsInitialized = false;

  static const _alarmId = 9999;
  static const _channelId = 'guard_mode_alarm';

  // ── Aktivasi ────────────────────────────────────────────────

  // Aktifkan Guard Mode.
  // Mobile: panggil startLockTask() → return false jika user BATAL (screen pinning ditolak)
  // Web: pasang fullscreen + keyboard blocking
  // Return: true jika berhasil aktif, false jika ditolak (mobile saja)
  static Future<bool> activate({
    required void Function() onViolationDetected,
  }) async {
    await _initNotifications();

    if (kIsWeb) {
      GuardModePlatformImpl.activate(onViolationDetected);
      _isActive = true;
      return true;
    } else {
      // Android: coba Screen Pinning
      final success = await GuardModeChannel.startLockTask();
      if (success) {
        _isActive = true;
      }
      return success;
    }
  }

  // Deaktifkan Guard Mode — dipanggil saat ujian selesai
  static Future<void> deactivate() async {
    _isActive = false;
    if (kIsWeb) {
      GuardModePlatformImpl.deactivate();
    } else {
      await GuardModeChannel.stopLockTask();
    }
    await _cancelAlarm();
  }

  // Re-enter fullscreen untuk web (dipanggil dari overlay saat user klik "Kembali")
  static void reenterFullscreen() {
    if (kIsWeb) {
      GuardModePlatformImpl.reenterFullscreen();
    }
  }

  // ── Alarm ────────────────────────────────────────────────────

  // Tampilkan alarm tidak bisa diheningkan di HP siswa
  static Future<void> triggerAlarm() async {
    if (!_isActive || kIsWeb) return;
    await _initNotifications();

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      'Guard Mode Alarm',
      channelDescription: 'Alarm pelanggaran ujian — tidak bisa diheningkan',
      importance: Importance.max,
      priority: Priority.max,
      fullScreenIntent: true,
      bypassDnd: true,
      playSound: true,
      enableVibration: true,
      ongoing: true,
      autoCancel: false,
    );

    await _notifications.show(
      _alarmId,
      '⚠️ Pelanggaran Ujian',
      'Kamu terdeteksi keluar dari layar ujian. Pengawas telah diberitahu.',
      const NotificationDetails(android: androidDetails),
    );
  }

  // Batalkan alarm — dipanggil saat siswa kembali ke ujian atau sesi diterminasi
  static Future<void> cancelAlarm() async {
    await _cancelAlarm();
  }

  // ── Private ──────────────────────────────────────────────────

  static Future<void> _cancelAlarm() async {
    if (!_notificationsInitialized) return;
    await _notifications.cancel(_alarmId);
  }

  static Future<void> _initNotifications() async {
    if (_notificationsInitialized || kIsWeb) return;

    const androidChannel = AndroidNotificationChannel(
      _channelId,
      'Guard Mode Alarm',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      bypassDnd: true,
    );

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(androidChannel);

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _notifications.initialize(initSettings);
    _notificationsInitialized = true;
  }
}
```

- [ ] **Step 5: Commit**

```bash
git add lib/services/guard_mode_platform_stub.dart \
        lib/services/guard_mode_platform_web.dart \
        lib/services/guard_mode_channel.dart \
        lib/services/guard_mode_service.dart
git commit -m "feat: add GuardModeService with platform-aware activation and alarm"
```

---

## Task 8: Android MethodChannel — ScreenPinning (Kotlin)

**Files:**
- Modify: `android/app/src/main/kotlin/com/example/cbt_system/MainActivity.kt`

- [ ] **Step 1: Update MainActivity.kt dengan MethodChannel handler**

Ganti seluruh isi `android/app/src/main/kotlin/com/example/cbt_system/MainActivity.kt` dengan:

```kotlin
package com.example.cbt_system

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.cbt_system/screen_pinning"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "startLockTask" -> {
                    try {
                        startLockTask()
                        result.success(true)
                    } catch (e: Exception) {
                        // Fallback jika tidak bisa screen pinning
                        result.success(false)
                    }
                }
                "stopLockTask" -> {
                    try {
                        stopLockTask()
                        result.success(null)
                    } catch (e: Exception) {
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
```

- [ ] **Step 2: Build dan verifikasi compile**

```bash
flutter build apk --debug 2>&1 | tail -20
```

Expected: BUILD SUCCESSFUL atau minimal tidak ada error Kotlin compilation.

- [ ] **Step 3: Commit**

```bash
git add android/app/src/main/kotlin/com/example/cbt_system/MainActivity.kt
git commit -m "feat: add ScreenPinning MethodChannel to MainActivity"
```

---

## Task 9: GuardModeOverlay Widget

**Files:**
- Create: `lib/screens/student/exam/widgets/guard_mode_overlay.dart`

- [ ] **Step 1: Buat widget overlay**

```dart
// lib/screens/student/exam/widgets/guard_mode_overlay.dart
// Overlay yang muncul di web saat siswa keluar fullscreen
// Memblokir akses ujian sampai siswa klik [Kembali ke Layar Ujian]

import 'package:flutter/material.dart';
import '../../../../services/guard_mode_service.dart';
import '../../../../theme/app_theme.dart';

class GuardModeOverlay extends StatelessWidget {
  final VoidCallback onReturnToExam;

  const GuardModeOverlay({super.key, required this.onReturnToExam});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.92),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Colors.amber,
                size: 72,
              ),
              const SizedBox(height: 24),
              const Text(
                'PERINGATAN',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Kamu terdeteksi keluar dari layar ujian.\nAktivitas ini telah dicatat.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () {
                  GuardModeService.reenterFullscreen();
                  onReturnToExam();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                ),
                icon: const Icon(Icons.fullscreen),
                label: const Text(
                  'Kembali ke Layar Ujian',
                  style: TextStyle(fontSize: 16),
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

- [ ] **Step 2: Commit**

```bash
git add lib/screens/student/exam/widgets/guard_mode_overlay.dart
git commit -m "feat: add GuardModeOverlay widget for web violation detection"
```

---

## Task 10: ExamNotifier — Guard Mode Integration

**Files:**
- Modify: `lib/screens/student/exam/exam_notifier.dart`

- [ ] **Step 1: Tambah field baru di `ExamState`**

Buka `lib/screens/student/exam/exam_notifier.dart`.

Di class `ExamState`, tambahkan setelah `isWarningTime`:

```dart
final bool isWarningTime;
final bool guardModeEnabled;      // ← tambahkan
final bool terminatedByProctor;   // ← tambahkan
final bool showGuardOverlay;      // ← tambahkan (untuk web overlay)
```

Di constructor `const ExamState(...)`, tambahkan:

```dart
this.guardModeEnabled = false,
this.terminatedByProctor = false,
this.showGuardOverlay = false,
```

Di `copyWith(...)`, tambahkan parameter dan assignment:

```dart
// Di parameter:
bool? guardModeEnabled,
bool? terminatedByProctor,
bool? showGuardOverlay,

// Di return:
guardModeEnabled: guardModeEnabled ?? this.guardModeEnabled,
terminatedByProctor: terminatedByProctor ?? this.terminatedByProctor,
showGuardOverlay: showGuardOverlay ?? this.showGuardOverlay,
```

- [ ] **Step 2: Set `guardModeEnabled` saat `loadExam()` berhasil**

Di method `loadExam()`, setelah `state = state.copyWith(...)` yang memuat data ujian, tambahkan:

```dart
state = state.copyWith(
  examDetails: examDetails,
  questions: questions,
  answers: answers,
  examSession: session,
  remainingTime: Duration(minutes: durationMinutes),
  guardModeEnabled: examDetails['guard_mode'] as bool? ?? false, // ← tambahkan
  isLoading: false,
);
```

- [ ] **Step 3: Tambah method `onViolationDetected()`**

Di bagian GROUP: Lifecycle, tambahkan:

```dart
// Dipanggil oleh: exam_screen.dart saat app di-background (mobile)
// atau saat web violation event terdeteksi
void onViolationDetected() {
  if (!state.guardModeEnabled) return;
  if (state.examCompleted) return;

  debugPrint('🚨 [GuardMode] Violation detected!');

  // Web: tampilkan overlay
  if (state.examSession != null) {
    state = state.copyWith(showGuardOverlay: true);
  }

  // Catat pelanggaran di DB (fire and forget)
  if (state.examSession != null) {
    StudentSessionService.recordViolation(_examId).catchError(
      (e) => debugPrint('[GuardMode] recordViolation error: $e'),
    );
  }

  // Trigger alarm (mobile only — GuardModeService cek kIsWeb sendiri)
  GuardModeService.triggerAlarm();
}

// Sembunyikan overlay setelah siswa kembali ke ujian (web)
void dismissGuardOverlay() {
  state = state.copyWith(showGuardOverlay: false);
}
```

- [ ] **Step 4: Tambah cek terminasi di `_onTick()`**

Di method `_onTick()`, tambahkan cek setiap 10 detik:

```dart
void _onTick() {
  if (!mounted) return;

  final newTime = state.remainingTime - const Duration(seconds: 1);
  // ... kode yang sudah ada ...

  // Auto-save ke database setiap 5 detik
  if (secs % 5 == 0) {
    saveRemainingTimeToDatabase();
  }

  // Cek apakah sesi diterminasi oleh guru (setiap 10 detik)
  if (secs % 10 == 0) {
    _checkForTermination();
  }

  if (newTime.inSeconds <= 0) {
    // ... kode yang sudah ada ...
  }
}

// Cek status sesi di DB — jika Terminated, kick siswa keluar
Future<void> _checkForTermination() async {
  if (!mounted) return;
  if (state.examCompleted) return;
  try {
    final status = await StudentSessionService.checkSessionStatus(_examId);
    if (status == 'Terminated' && mounted) {
      debugPrint('🚨 [GuardMode] Session terminated by proctor');
      _timer?.cancel();
      await GuardModeService.deactivate();
      state = state.copyWith(
        examCompleted: true,
        terminatedByProctor: true,
      );
    }
  } catch (e) {
    debugPrint('[GuardMode] _checkForTermination error: $e');
  }
}
```

- [ ] **Step 5: Tambah import yang diperlukan**

Di bagian atas file `exam_notifier.dart`, pastikan ada:

```dart
import 'package:flutter/foundation.dart';
import '../../../services/guard_mode_service.dart';
import '../../../services/student/student_session_service.dart';
```

- [ ] **Step 6: Update `onAppBackgrounded()` untuk Guard Mode**

```dart
void onAppBackgrounded() {
  debugPrint('🕐 [PERSISTENCE] App backgrounded — saving remaining time');
  saveRemainingTimeToDatabase();

  // Guard Mode: catat pelanggaran saat app di-background
  if (state.guardModeEnabled && !state.examCompleted) {
    onViolationDetected();
  } else {
    _ref.read(notificationProvider.notifier).showWarning(
        'Aplikasi dibuka di luar ujian. Aktivitas dicatat!');
  }
}

void onAppResumed() {
  debugPrint('🕐 [PERSISTENCE] App resumed — loading remaining time from DB');
  // Guard Mode: batalkan alarm saat siswa kembali
  if (state.guardModeEnabled) {
    GuardModeService.cancelAlarm();
  } else {
    _ref.read(notificationProvider.notifier).showWarning(
        'Aplikasi dilanjutkan. Waktu dihitung ulang dari database.');
  }
  loadRemainingTimeFromDatabase().then((_) {
    if (mounted) _startTimer();
  });
}
```

- [ ] **Step 7: Commit**

```bash
git add lib/screens/student/exam/exam_notifier.dart
git commit -m "feat: integrate Guard Mode into ExamNotifier — violation detection + termination polling"
```

---

## Task 11: ExamScreen — Guard Mode Lifecycle + Required Screen

**Files:**
- Modify: `lib/screens/student/exam/exam_screen.dart`

- [ ] **Step 1: Tambah import**

Di bagian atas `exam_screen.dart`, tambahkan:

```dart
import 'package:flutter/foundation.dart';
import '../../../services/guard_mode_service.dart';
import '../../../services/student/student_session_service.dart';
import 'widgets/guard_mode_overlay.dart';
```

- [ ] **Step 2: Tambah field `_guardModeActivated` di state**

Di class `_ExamScreenState`, tambahkan:

```dart
bool _guardModeActivated = false;
bool _showGuardRequired = false; // Tampilkan screen "Guard Mode Diperlukan"
```

- [ ] **Step 3: Aktivasi Guard Mode setelah exam load**

Di method `build()`, tambahkan listener untuk mengaktifkan Guard Mode setelah data loaded:

```dart
ref.listen<ExamState>(examProvider(widget.examId), (prev, next) {
  // Sinkronisasi PageController
  if (prev?.currentQuestionIndex != next.currentQuestionIndex) {
    _pageController.animateToPage(
      next.currentQuestionIndex,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  // Navigasi ke hasil setelah ujian selesai
  if (!(prev?.examCompleted ?? false) && next.examCompleted) {
    if (mounted) context.go('/student/exam/${widget.examId}/result');
  }

  // Aktivasi Guard Mode saat data selesai dimuat (satu kali saja)
  if ((prev?.isLoading ?? true) && !next.isLoading && !_guardModeActivated) {
    if (next.guardModeEnabled && next.questions.isNotEmpty) {
      _activateGuardMode(next);
    }
  }
});
```

- [ ] **Step 4: Tambah method `_activateGuardMode()`**

Di class `_ExamScreenState`:

```dart
Future<void> _activateGuardMode(ExamState examState) async {
  _guardModeActivated = true;
  final success = await GuardModeService.activate(
    onViolationDetected: () {
      if (mounted) {
        ref.read(examProvider(widget.examId).notifier).onViolationDetected();
      }
    },
  );

  if (!success && !kIsWeb) {
    // User menolak Screen Pinning — tampilkan required screen
    if (mounted) {
      setState(() => _showGuardRequired = true);
    }
  }
}
```

- [ ] **Step 5: Tambah deaktivasi Guard Mode di `dispose()`**

Di method `deactivate()`, tambahkan:

```dart
@override
void deactivate() {
  final notifier = ref.read(examProvider(widget.examId).notifier);
  notifier.saveRemainingTimeToDatabase();
  notifier.updateSessionOnPageExit();
  // Guard Mode: deactivate jika ujian selesai
  final examState = ref.read(examProvider(widget.examId));
  if (examState.examCompleted && examState.guardModeEnabled) {
    GuardModeService.deactivate();
  }
  super.deactivate();
}
```

- [ ] **Step 6: Wrap Scaffold dengan PopScope untuk blokir back button**

Ganti return di `build()` dari `KeyboardListener(...)` menjadi:

```dart
return PopScope(
  canPop: !state.guardModeEnabled,  // blokir back saat Guard Mode aktif
  onPopInvokedWithResult: (didPop, _) {
    if (!didPop && state.guardModeEnabled) {
      // Tidak melakukan apa-apa — back sudah diblokir
    }
  },
  child: Stack(
    children: [
      KeyboardListener(
        focusNode: _focusNode,
        onKeyEvent: _handleKeyPress,
        child: Scaffold(
          // ... scaffold yang sudah ada ...
        ),
      ),
      // Guard Mode Overlay (web) — tampil di atas saat siswa keluar fullscreen
      if (state.showGuardOverlay)
        GuardModeOverlay(
          onReturnToExam: () {
            ref.read(examProvider(widget.examId).notifier).dismissGuardOverlay();
          },
        ),
    ],
  ),
);
```

- [ ] **Step 7: Handle `_showGuardRequired` di `build()`**

Di awal method `build()`, sebelum loading check, tambahkan:

```dart
if (_showGuardRequired) {
  return _buildGuardRequiredScreen();
}

if (state.isLoading) {
  return _buildLoadingState();
}
```

- [ ] **Step 8: Tambah `_buildGuardRequiredScreen()`**

```dart
Widget _buildGuardRequiredScreen() {
  return Scaffold(
    backgroundColor: Colors.orange.shade900,
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.shield_outlined, color: Colors.white, size: 64),
            const SizedBox(height: 24),
            const Text(
              'Guard Mode Diperlukan',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              'Ujian ini menggunakan Guard Mode.\nKamu harus menerima pengamanan layar untuk melanjutkan.',
              style: TextStyle(color: Colors.white70, fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () async {
                    // Hapus sesi yang sudah dibuat lalu keluar
                    await StudentSessionService.deleteSession(widget.examId);
                    if (mounted) context.go('/student/exams');
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                  ),
                  child: const Text('Keluar'),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: () async {
                    setState(() => _showGuardRequired = false);
                    _guardModeActivated = false;
                    final examState = ref.read(examProvider(widget.examId));
                    await _activateGuardMode(examState);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.orange.shade900,
                  ),
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
```

- [ ] **Step 9: Commit**

```bash
git add lib/screens/student/exam/exam_screen.dart
git commit -m "feat: integrate Guard Mode lifecycle into ExamScreen + GuardModeRequiredScreen"
```

---

## Task 12: ExamMonitorNotifier — Terminate + Sort Flagged

**Files:**
- Modify: `lib/screens/teacher/exam_monitor/exam_monitor_notifier.dart`

- [ ] **Step 1: Tambah method `terminateStudentSession()`**

Di class `ExamMonitorNotifier`, di bagian GROUP: Aksi, tambahkan:

```dart
// Terminasi paksa sesi siswa — hapus jawaban, score=0, kick dari ujian
// Dipanggil oleh: terminate_session_dialog.dart
Future<void> terminateStudentSession(String sessionId) async {
  if (_ref == null) return;
  debugPrint('=== [ExamMonitor] terminateStudentSession() $sessionId ===');
  try {
    await TeacherSessionService.terminateStudentSession(sessionId);
    _ref.read(notificationProvider.notifier)
        .showSuccess('Sesi berhasil dihentikan. Nilai 0 telah diberikan.');
    await loadExamData();
  } catch (e, stackTrace) {
    debugPrint('[ExamMonitor] ERROR terminateStudentSession: $e');
    debugPrint('[ExamMonitor] StackTrace: $stackTrace');
    _ref.read(notificationProvider.notifier)
        .showError('Gagal menghentikan sesi: $e');
  }
}
```

- [ ] **Step 2: Tambah helper `_sortActiveSessions()` dan gunakan saat loadExamData()**

Di class `ExamMonitorNotifier`, tambahkan method private:

```dart
// Urutkan: flagged (is_flagged=true, violation_count desc) di atas,
// lalu non-flagged (start_time asc)
List<Map<String, dynamic>> _sortActiveSessions(
    List<Map<String, dynamic>> sessions) {
  final flagged = sessions.where((s) => s['is_flagged'] == true).toList()
    ..sort((a, b) {
      final aCount = (a['violation_count'] as int?) ?? 0;
      final bCount = (b['violation_count'] as int?) ?? 0;
      return bCount.compareTo(aCount); // descending violation_count
    });
  final normal = sessions.where((s) => s['is_flagged'] != true).toList()
    ..sort((a, b) {
      // ascending start_time
      final aTime = a['start_time']?.toString() ?? '';
      final bTime = b['start_time']?.toString() ?? '';
      return aTime.compareTo(bTime);
    });
  return [...flagged, ...normal];
}
```

Di method `loadExamData()`, ubah assignment `activeSessions`:

```dart
state = state.copyWith(
  exam: exam,
  allSessions: sessions,
  activeSessions: _sortActiveSessions(
    sessions.where((s) => s['status'] == 'In Progress').toList(),
  ),
  completedSessions:
      sessions.where((s) => s['status'] == 'Completed').toList(),
  isLoading: false,
);
```

- [ ] **Step 3: Tulis unit test untuk `_sortActiveSessions()`**

Buat file test:

```dart
// test/exam_monitor_sort_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/teacher/exam_monitor/exam_monitor_notifier.dart';

void main() {
  group('ExamMonitorNotifier sorting', () {
    late ExamMonitorNotifier notifier;

    setUp(() {
      notifier = ExamMonitorNotifier.forTest();
    });

    test('flagged sessions appear before non-flagged', () {
      final sessions = [
        {'id': '1', 'is_flagged': false, 'violation_count': 0, 'start_time': '2026-04-17T08:00:00'},
        {'id': '2', 'is_flagged': true, 'violation_count': 1, 'start_time': '2026-04-17T08:05:00'},
        {'id': '3', 'is_flagged': false, 'violation_count': 0, 'start_time': '2026-04-17T08:01:00'},
      ];

      final sorted = notifier.sortActiveSessions(sessions);

      expect(sorted.first['id'], equals('2')); // flagged first
      expect(sorted[1]['id'], equals('1'));     // then non-flagged by start_time
      expect(sorted[2]['id'], equals('3'));
    });

    test('multiple flagged sorted by violation_count descending', () {
      final sessions = [
        {'id': 'a', 'is_flagged': true, 'violation_count': 1, 'start_time': '2026-04-17T08:00:00'},
        {'id': 'b', 'is_flagged': true, 'violation_count': 3, 'start_time': '2026-04-17T08:01:00'},
        {'id': 'c', 'is_flagged': true, 'violation_count': 2, 'start_time': '2026-04-17T08:02:00'},
      ];

      final sorted = notifier.sortActiveSessions(sessions);

      expect(sorted[0]['id'], equals('b')); // highest violation first
      expect(sorted[1]['id'], equals('c'));
      expect(sorted[2]['id'], equals('a'));
    });
  });
}
```

**Catatan:** Ubah `_sortActiveSessions` menjadi `sortActiveSessions` (public) agar bisa di-test. Panggil `sortActiveSessions` dari `loadExamData()`.

- [ ] **Step 4: Jalankan test**

```bash
flutter test test/exam_monitor_sort_test.dart -v
```

Expected: 2 tests passing.

- [ ] **Step 5: Commit**

```bash
git add lib/screens/teacher/exam_monitor/exam_monitor_notifier.dart \
        test/exam_monitor_sort_test.dart
git commit -m "feat: add terminateStudentSession + flagged session sorting to ExamMonitorNotifier"
```

---

## Task 13: ActiveSessionCard — Flagged UI + TerminateSessionDialog

**Files:**
- Create: `lib/screens/teacher/exam_monitor/sections/session_cards/terminate_session_dialog.dart`
- Modify: `lib/screens/teacher/exam_monitor/sections/session_cards/active_session_card.dart`
- Modify: `lib/screens/teacher/exam_monitor/exam_monitor_screen.dart`

- [ ] **Step 1: Buat `TerminateSessionDialog`**

```dart
// lib/screens/teacher/exam_monitor/sections/session_cards/terminate_session_dialog.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exam_monitor_notifier.dart';

class TerminateSessionDialog extends ConsumerWidget {
  final String examId;
  final String sessionId;
  final String studentName;
  final int violationCount;

  const TerminateSessionDialog({
    super.key,
    required this.examId,
    required this.sessionId,
    required this.studentName,
    required this.violationCount,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.warning_rounded, color: Theme.of(context).colorScheme.error),
          const SizedBox(width: 8),
          const Text('Hentikan Sesi Ujian'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Siswa: $studentName',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          if (violationCount > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Pelanggaran tercatat: $violationCount kali keluar layar',
                style: TextStyle(
                    color: Theme.of(context).colorScheme.error, fontSize: 13),
              ),
            ),
          const SizedBox(height: 16),
          const Text('Tindakan ini akan:'),
          const SizedBox(height: 8),
          _buildConsequence(context, '• Menghapus semua jawaban siswa'),
          _buildConsequence(context, '• Memberikan nilai 0'),
          _buildConsequence(context, '• Mengeluarkan siswa dari ujian'),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Tindakan TIDAK BISA dibatalkan.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onErrorContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            ref
                .read(examMonitorProvider(examId).notifier)
                .terminateStudentSession(sessionId);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          child: const Text('Hentikan & Nilai 0'),
        ),
      ],
    );
  }

  Widget _buildConsequence(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(text,
          style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant)),
    );
  }
}
```

- [ ] **Step 2: Update `ActiveSessionCard` dengan flagged UI**

Ganti seluruh isi `lib/screens/teacher/exam_monitor/sections/session_cards/active_session_card.dart` dengan:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : active_session_card.dart
// Fungsi : Card untuk sesi yang sedang berjalan
//          Tampilkan highlight merah + badge CURANG jika is_flagged=true
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exam_monitor_notifier.dart';
import 'terminate_session_dialog.dart';

class ActiveSessionCard extends ConsumerWidget {
  final String examId;
  final Map<String, dynamic> session;

  const ActiveSessionCard({
    super.key,
    required this.examId,
    required this.session,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(examMonitorProvider(examId).notifier);
    final studentName =
        session['users']?['full_name'] ?? 'Siswa Tidak Diketahui';
    final duration = notifier.getSessionDurationSeconds(session);
    final timeRemaining = session['remaining_time'] ?? 0;
    final currentQuestion = session['current_question'] ?? 0;
    final isFlagged = session['is_flagged'] == true;
    final violationCount = (session['violation_count'] as int?) ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: isFlagged
          ? Colors.red.shade700
          : Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: isFlagged
                      ? Colors.red.shade900
                      : AppTheme.materialOrange.withValues(alpha: 0.1),
                  child: Icon(
                    isFlagged ? Icons.warning_rounded : Icons.person,
                    color: isFlagged
                        ? Colors.white
                        : AppTheme.materialOrange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        studentName,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: isFlagged ? Colors.white : null,
                            ),
                      ),
                      Text(
                        session['users']?['email'] ?? '',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: isFlagged
                                  ? Colors.white70
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                // Badge status
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isFlagged
                        ? Colors.red.shade900
                        : AppTheme.materialOrange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isFlagged ? 'CURANG' : 'Aktif',
                    style: TextStyle(
                      color: isFlagged
                          ? Colors.white
                          : AppTheme.materialOrange,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            // Violation count badge jika flagged
            if (isFlagged && violationCount > 0) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.crisis_alert, color: Colors.amber, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '$violationCount kali keluar layar terdeteksi',
                    style: const TextStyle(
                      color: Colors.amber,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppTheme.spacingMd),
            Row(
              children: [
                _buildSessionInfo(
                    context,
                    Icons.timer,
                    'Durasi',
                    notifier.formatDuration(duration),
                    isFlagged),
                const SizedBox(width: AppTheme.spacingLg),
                _buildSessionInfo(
                    context,
                    Icons.help_outline,
                    'Soal',
                    '$currentQuestion',
                    isFlagged),
                const SizedBox(width: AppTheme.spacingLg),
                _buildSessionInfo(
                    context,
                    Icons.hourglass_top,
                    'Sisa Waktu',
                    notifier.formatDuration(timeRemaining),
                    isFlagged),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => TerminateSessionDialog(
                      examId: examId,
                      sessionId: session['id'],
                      studentName: studentName,
                      violationCount: violationCount,
                    ),
                  ),
                  icon: Icon(
                    Icons.stop_circle_outlined,
                    size: 16,
                    color: isFlagged ? Colors.white : AppTheme.materialRed,
                  ),
                  label: Text(
                    isFlagged ? 'Hentikan & Nilai 0' : 'Akhiri Sesi',
                    style: TextStyle(
                      color: isFlagged ? Colors.white : AppTheme.materialRed,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionInfo(BuildContext context, IconData icon, String label,
      String value, bool isFlagged) {
    return Column(
      children: [
        Icon(icon,
            size: 20,
            color: isFlagged
                ? Colors.white70
                : Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        Text(value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isFlagged ? Colors.white : null,
                )),
        Text(label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: isFlagged
                      ? Colors.white70
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                )),
      ],
    );
  }
}
```

- [ ] **Step 3: Update referensi dialog di `exam_monitor_screen.dart`**

Buka `lib/screens/teacher/exam_monitor/exam_monitor_screen.dart`.
Ganti semua import dan referensi `EndSessionDialog` (jika ada di file ini) menjadi `TerminateSessionDialog`.

Cari dan ganti:
```dart
// Cari:
import 'sections/session_cards/end_session_dialog.dart';
// Ganti dengan:
import 'sections/session_cards/terminate_session_dialog.dart';
```

Catatan: `end_session_dialog.dart` tidak dihapus dulu — biarkan ada sebagai backup sampai semua referensi sudah dipindah.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/teacher/exam_monitor/sections/session_cards/terminate_session_dialog.dart \
        lib/screens/teacher/exam_monitor/sections/session_cards/active_session_card.dart \
        lib/screens/teacher/exam_monitor/exam_monitor_screen.dart
git commit -m "feat: add TerminateSessionDialog + flagged UI in ActiveSessionCard"
```

---

## Task 14: ExamResult — Terminated State Banner

**Files:**
- Modify: `lib/screens/student/exam_result/exam_result_notifier.dart`
- Modify: `lib/screens/student/exam_result/sections/score_card_section.dart`

- [ ] **Step 1: Tambah `terminatedByProctor` di `ExamResultState`**

Buka `lib/screens/student/exam_result/exam_result_notifier.dart`.

Di class `ExamResultState`:

```dart
class ExamResultState {
  final Map<String, dynamic>? examResult;
  final bool isLoading;
  final bool terminatedByProctor;   // ← tambahkan

  const ExamResultState({
    this.examResult,
    this.isLoading = false,
    this.terminatedByProctor = false,  // ← tambahkan
  });

  ExamResultState copyWith({
    Map<String, dynamic>? examResult,
    bool? isLoading,
    bool? terminatedByProctor,         // ← tambahkan
  }) {
    return ExamResultState(
      examResult: examResult,
      isLoading: isLoading ?? this.isLoading,
      terminatedByProctor: terminatedByProctor ?? this.terminatedByProctor, // ← tambahkan
    );
  }
}
```

- [ ] **Step 2: Load status sesi di `loadExamResult()`**

Di method `loadExamResult()`, setelah memuat hasil, tambahkan cek status:

```dart
Future<void> loadExamResult() async {
  debugPrint('=== [ExamResult] loadExamResult() dipanggil ===');
  state = state.copyWith(isLoading: true, examResult: state.examResult);
  try {
    final result = await StudentResultService.getExamResult(_examId);

    // Cek apakah sesi diterminasi oleh guru
    final sessionStatus =
        await StudentSessionService.checkSessionStatus(_examId);
    final isTerminated = sessionStatus == 'Terminated';

    debugPrint('[ExamResult] Data berhasil dimuat. Terminated: $isTerminated');
    state = state.copyWith(
      examResult: result,
      isLoading: false,
      terminatedByProctor: isTerminated,
    );
    debugPrint('=== [ExamResult] loadExamResult() SELESAI ===');
  } catch (e, stackTrace) {
    debugPrint('[ExamResult] ERROR loadExamResult: $e');
    debugPrint('[ExamResult] StackTrace: $stackTrace');
    if (mounted) {
      state = state.copyWith(isLoading: false);
      _ref.read(notificationProvider.notifier)
          .showError('Gagal memuat hasil: ${e.toString()}');
    }
  }
}
```

Tambahkan import `StudentSessionService` di bagian atas file:

```dart
import '../../../services/student/student_session_service.dart';
```

- [ ] **Step 3: Tampilkan banner merah di `ScoreCardSection`**

Buka `lib/screens/student/exam_result/sections/score_card_section.dart`.

Di method `build()`, tambahkan banner di atas card nilai jika `terminatedByProctor`:

```dart
@override
Widget build(BuildContext context, WidgetRef ref) {
  final state = ref.watch(examResultProvider(examId));
  final examResult = state.examResult!;

  final double score = (examResult['percentage'] ?? 0).toDouble();
  final scoreColor = ExamResultNotifier.getScoreColor(score);

  return Column(
    children: [
      // Banner merah jika sesi dihentikan paksa
      if (state.terminatedByProctor)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          decoration: BoxDecoration(
            color: Colors.red.shade700,
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          child: const Row(
            children: [
              Icon(Icons.block, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Sesi ujian Anda telah dihentikan oleh pengawas karena terdeteksi kecurangan.',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      // Card nilai yang sudah ada
      Card(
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
                    score % 1 == 0
                        ? score.toInt().toString()
                        : score.toStringAsFixed(1),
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
                state.terminatedByProctor
                    ? 'Sesi dihentikan oleh pengawas.'
                    : ExamResultNotifier.getScoreMessage(score),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: state.terminatedByProctor
                      ? Colors.red.shade700
                      : Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w500,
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
```

- [ ] **Step 4: Commit**

```bash
git add lib/screens/student/exam_result/exam_result_notifier.dart \
        lib/screens/student/exam_result/sections/score_card_section.dart
git commit -m "feat: show terminated-by-proctor banner in ExamResult screen"
```

---

## Self-Review Checklist

Setelah semua task selesai, verifikasi:

- [ ] `guard_mode` muncul di Supabase tabel `exams`
- [ ] `violation_count` muncul di Supabase tabel `student_exam_sessions`
- [ ] Exam creation: toggle Guard Mode tersimpan ke DB
- [ ] Exam edit: Guard Mode toggle load dari DB + tersimpan
- [ ] Mobile: Screen Pinning dialog muncul saat masuk ujian Guard Mode
- [ ] Mobile: Tombol BATAL → GuardModeRequiredScreen
- [ ] Mobile: App di-background → alarm berbunyi + `is_flagged=true` di DB
- [ ] Web: Masuk ujian Guard Mode → fullscreen otomatis
- [ ] Web: Pindah tab/window → overlay merah muncul
- [ ] Web: Ctrl+W, Ctrl+T, dll diblokir
- [ ] Monitor guru: kartu siswa flagged highlight merah, naik ke atas list
- [ ] Monitor guru: dialog terminate tampilkan nama siswa + violation count + konsekuensi
- [ ] Terminate: jawaban siswa terhapus, score 0, status Terminated
- [ ] Siswa: terdeteksi Terminated dalam ≤10 detik → navigasi ke hasil
- [ ] Hasil ujian: banner merah muncul jika session Terminated
- [ ] `flutter test test/exam_monitor_sort_test.dart` — passing

---

## Urutan Deploy

1. Jalankan SQL migration di Supabase (Task 1)
2. Build dan test pada emulator Android (Task 8 verification)
3. Build dan test pada browser (Task 9 verification)
4. Smoke test alur lengkap: guru buat ujian Guard Mode → siswa masuk → siswa keluar → alarm + highlight → guru terminate → siswa lihat nilai 0
