# Exam Monitor Screen Refactor — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor `exam_monitor_screen.dart` (871 baris, monolitik) menjadi struktur folder modular sesuai blueprint: notifier terpisah, 7 section/card widget, dan screen hanya berisi UI struktural.

**Architecture:** `StateNotifierProvider.autoDispose.family` untuk state + polling timer yang ter-manage. Screen tetap `ConsumerStatefulWidget` karena butuh `TabController`. Sections baca state via `ref.watch(examMonitorProvider(examId))`.

**Tech Stack:** Flutter, Riverpod (`StateNotifier`, `autoDispose.family`), Supabase, GoRouter, `dart:async` (Timer)

**Branch:** `refactor/exam-monitor-screen`

**Spec:** `docs/superpowers/specs/2026-03-23-exam-monitor-refactor-design.md`

---

## File Map

| Aksi | Path |
|---|---|
| Create | `lib/screens/teacher/exam_monitor/exam_monitor_notifier.dart` |
| Create | `lib/screens/teacher/exam_monitor/exam_monitor_screen.dart` |
| Create | `lib/screens/teacher/exam_monitor/sections/exam_header_section.dart` |
| Create | `lib/screens/teacher/exam_monitor/sections/active_sessions_section.dart` |
| Create | `lib/screens/teacher/exam_monitor/sections/completed_sessions_section.dart` |
| Create | `lib/screens/teacher/exam_monitor/sections/all_sessions_section.dart` |
| Create | `lib/screens/teacher/exam_monitor/sections/session_cards/end_session_dialog.dart` |
| Create | `lib/screens/teacher/exam_monitor/sections/session_cards/completed_session_card.dart` |
| Create | `lib/screens/teacher/exam_monitor/sections/session_cards/active_session_card.dart` |
| Modify | `lib/app_router.dart` (ganti 1 baris import) |
| Delete | `lib/screens/teacher/exam_monitor_screen.dart` |
| Create | `test/exam_monitor_notifier_test.dart` |
| Create | `docs/Fitur/Teacher/exam_monitor_refactor_design.md` |
| Modify | `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` (update tabel riwayat) |

---

## Fase 1 — Setup Struktur & Notifier

### Task 1: Buat folder struktur

**Files:**
- Create folder: `lib/screens/teacher/exam_monitor/sections/session_cards/`

- [ ] **Step 1: Buat folder**

```bash
mkdir -p lib/screens/teacher/exam_monitor/sections/session_cards
```

---

### Task 2: Tulis ExamMonitorState + tes copyWith

**Files:**
- Create (bagian awal): `lib/screens/teacher/exam_monitor/exam_monitor_notifier.dart`
- Create: `test/exam_monitor_notifier_test.dart`

- [ ] **Step 1: Tulis tes copyWith terlebih dahulu**

Buat `test/exam_monitor_notifier_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/teacher/exam_monitor/exam_monitor_notifier.dart';

void main() {
  group('ExamMonitorState.copyWith', () {
    test('clearExam: true → exam menjadi null meskipun nilai baru dikirim', () {
      final initial = ExamMonitorState(exam: {'title': 'Ujian A'});
      final result = initial.copyWith(clearExam: true);
      expect(result.exam, isNull);
    });

    test('clearError: true → errorMessage menjadi null', () {
      final initial = ExamMonitorState(errorMessage: 'Error!');
      final result = initial.copyWith(clearError: true);
      expect(result.errorMessage, isNull);
    });

    test('tanpa flag → nilai lama dipertahankan jika tidak dikirim', () {
      final initial = ExamMonitorState(
        exam: {'title': 'A'},
        isLoading: false,
        errorMessage: 'err',
      );
      final result = initial.copyWith(isLoading: true);
      expect(result.exam, equals({'title': 'A'}));
      expect(result.errorMessage, equals('err'));
      expect(result.isLoading, isTrue);
    });

    test('activeSessions diupdate dengan list baru', () {
      final sessions = [{'id': '1', 'status': 'In Progress'}];
      final result = const ExamMonitorState().copyWith(activeSessions: sessions);
      expect(result.activeSessions, equals(sessions));
    });
  });

  group('ExamMonitorNotifier.formatDuration', () {
    late ExamMonitorNotifier notifier;

    setUp(() {
      notifier = ExamMonitorNotifier.forTest();
    });

    tearDown(() {
      notifier.dispose();
    });

    test('null → "0d"', () => expect(notifier.formatDuration(null), '0d'));
    test('0 → "0d"', () => expect(notifier.formatDuration(0), '0d'));
    test('30 → "30d"', () => expect(notifier.formatDuration(30), '30d'));
    test('90 → "1m 30d"', () => expect(notifier.formatDuration(90), '1m 30d'));
    test('3661 → "1j 1m 1d"', () => expect(notifier.formatDuration(3661), '1j 1m 1d'));
    test('double 90.5 → "1m 30d"', () => expect(notifier.formatDuration(90.5), '1m 30d'));
    test('string "60" → "1m 0d"', () => expect(notifier.formatDuration('60'), '1m 0d'));
    test('string tidak valid → "0d"', () => expect(notifier.formatDuration('abc'), '0d'));
  });

  group('ExamMonitorNotifier.formatDateTime', () {
    late ExamMonitorNotifier notifier;

    setUp(() {
      notifier = ExamMonitorNotifier.forTest();
    });

    tearDown(() {
      notifier.dispose();
    });

    test('null → "N/A"', () => expect(notifier.formatDateTime(null), 'N/A'));

    test('UTC string → format dd/MM/yyyy HH:mm WIB', () {
      final result = notifier.formatDateTime('2026-03-23T08:30:00.000Z');
      expect(result, equals('23/03/2026 08:30 WIB'));
    });
  });

  group('ExamMonitorNotifier.getSessionDurationSeconds', () {
    late ExamMonitorNotifier notifier;

    setUp(() {
      notifier = ExamMonitorNotifier.forTest();
    });

    tearDown(() {
      notifier.dispose();
    });

    test('start_time null → 0', () {
      expect(notifier.getSessionDurationSeconds({}), 0);
    });

    test('start_time valid → durasi positif', () {
      final oneMinuteAgo = DateTime.now().subtract(const Duration(minutes: 1));
      final session = {
        'start_time': oneMinuteAgo.toIso8601String().split('.')[0],
      };
      final result = notifier.getSessionDurationSeconds(session);
      expect(result, greaterThan(50));
      expect(result, lessThan(70));
    });
  });
}
```

- [ ] **Step 2: Jalankan tes — pastikan FAIL karena file belum ada**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter test test/exam_monitor_notifier_test.dart
```

Expected: Error `Target of URI doesn't exist`

- [ ] **Step 3: Buat `exam_monitor_notifier.dart` dengan State + Notifier lengkap**

Buat `lib/screens/teacher/exam_monitor/exam_monitor_notifier.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_monitor_notifier.dart
// Fungsi : State management dan business logic untuk Monitoring Ujian
// Provider: examMonitorProvider (autoDispose.family<..., String>)
// State  : ExamMonitorState
// ══════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../providers/notification_provider.dart';

// ─── State ───────────────────────────────────────────────────

class ExamMonitorState {
  final Map<String, dynamic>? exam;
  final List<Map<String, dynamic>> activeSessions;
  final List<Map<String, dynamic>> completedSessions;
  final List<Map<String, dynamic>> allSessions;
  final bool isLoading;
  final String? errorMessage;

  const ExamMonitorState({
    this.exam,
    this.activeSessions = const [],
    this.completedSessions = const [],
    this.allSessions = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  ExamMonitorState copyWith({
    Map<String, dynamic>? exam,
    List<Map<String, dynamic>>? activeSessions,
    List<Map<String, dynamic>>? completedSessions,
    List<Map<String, dynamic>>? allSessions,
    bool? isLoading,
    String? errorMessage,
    bool clearExam = false,
    bool clearError = false,
  }) {
    return ExamMonitorState(
      exam: clearExam ? null : (exam ?? this.exam),
      activeSessions: activeSessions ?? this.activeSessions,
      completedSessions: completedSessions ?? this.completedSessions,
      allSessions: allSessions ?? this.allSessions,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────

class ExamMonitorNotifier extends StateNotifier<ExamMonitorState> {
  final Ref? _ref;
  final String _examId;
  static final _supabase = Supabase.instance.client;
  Timer? _pollingTimer;

  ExamMonitorNotifier(Ref ref, String examId)
      : _ref = ref,
        _examId = examId,
        super(const ExamMonitorState()) {
    loadExamData();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) loadExamData();
    });
  }

  // Constructor khusus untuk unit test — tidak start polling, tidak butuh Supabase
  ExamMonitorNotifier.forTest()
      : _ref = null,
        _examId = 'test',
        super(const ExamMonitorState());

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat data exam dan semua sesi dari Supabase
  // Dipanggil otomatis saat notifier dibuat dan setiap 5 detik (polling)
  Future<void> loadExamData() async {
    debugPrint('=== [ExamMonitor] loadExamData() dipanggil ===');
    try {
      state = state.copyWith(isLoading: true, clearError: true);

      final examResponse = await _supabase
          .from('exams')
          .select('''
            id,
            title,
            status,
            start_time,
            end_time,
            subjects(name),
            classes(name, grade_level)
          ''')
          .eq('id', _examId)
          .single();

      final sessionsResponse = await _supabase
          .from('student_exam_sessions')
          .select('''
            id,
            student_id,
            start_time,
            end_time,
            status,
            remaining_time,
            student_results(
              percentage,
              score,
              grade,
              passed
            )
          ''')
          .eq('exam_id', _examId)
          .order('start_time', ascending: false);

      final sessions = List<Map<String, dynamic>>.from(sessionsResponse);

      // Enrich tiap sesi: user data + normalisasi student_results
      for (var session in sessions) {
        final studentId = session['student_id'];

        // Fetch user data — students table dulu, fallback users table, lalu truncated ID
        Map<String, dynamic>? userData;
        try {
          final studentResponse = await _supabase
              .from('students')
              .select('user_id, users(full_name, email)')
              .eq('user_id', studentId)
              .single();
          userData = studentResponse['users'];
        } catch (_) {
          try {
            userData = await _supabase
                .from('users')
                .select('full_name, email, role')
                .eq('id', studentId)
                .single();
          } catch (_) {
            final shortId = studentId.toString().substring(0, 8);
            userData = {'full_name': 'Siswa $shortId...', 'email': 'N/A'};
          }
        }
        session['users'] = userData;

        // Normalisasi student_results: list → Map<String, dynamic>? (Rule 2)
        final rawResults = session['student_results'];
        if (rawResults is List && rawResults.isNotEmpty) {
          session['student_results'] = rawResults.first as Map<String, dynamic>;
        } else if (rawResults is! Map<String, dynamic>?) {
          session['student_results'] = null;
        }
      }

      state = state.copyWith(
        exam: examResponse,
        allSessions: sessions,
        activeSessions: sessions.where((s) => s['status'] == 'In Progress').toList(),
        completedSessions: sessions.where((s) => s['status'] == 'Completed').toList(),
        isLoading: false,
      );
      debugPrint('[ExamMonitor] Data berhasil dimuat: ${sessions.length} sesi');
    } catch (e, stackTrace) {
      debugPrint('[ExamMonitor] ERROR loadExamData: $e');
      debugPrint('[ExamMonitor] StackTrace: $stackTrace');
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  // ========= GROUP: Aksi =========

  // Mengakhiri sesi ujian siswa — set status ke 'completed' dan end_time ke sekarang
  // Dipanggil oleh: end_session_dialog.dart
  Future<void> endStudentSession(String sessionId) async {
    debugPrint('=== [ExamMonitor] endStudentSession() dipanggil: $sessionId ===');
    try {
      await _supabase
          .from('student_exam_sessions')
          .update({
            'status': 'completed',
            'end_time': DateTime.now().toIso8601String(),
          })
          .eq('id', sessionId);
      _ref!.read(notificationProvider.notifier).showSuccess('Sesi berhasil diakhiri');
      await loadExamData();
      debugPrint('=== [ExamMonitor] endStudentSession() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[ExamMonitor] ERROR endStudentSession: $e');
      debugPrint('[ExamMonitor] StackTrace: $stackTrace');
      _ref!.read(notificationProvider.notifier).showError('Gagal mengakhiri sesi: $e');
    }
  }

  // ========= GROUP: Utilities =========

  // Format datetime string ke format tampilan dd/MM/yyyy HH:mm WIB
  // Dipanggil oleh: completed_session_card.dart
  // Catatan: DB menyimpan WIB time dengan UTC timezone indicator —
  //          komponen waktu dipakai langsung tanpa konversi timezone
  String formatDateTime(String? dateTimeStr) {
    if (dateTimeStr == null) return 'N/A';
    final dt = DateTime.parse(dateTimeStr);
    final d = dt.isUtc
        ? DateTime(dt.year, dt.month, dt.day, dt.hour, dt.minute)
        : dt;
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')} WIB';
  }

  // Format detik ke string Xj Ym Zd
  // Dipanggil oleh: active_session_card.dart
  String formatDuration(dynamic seconds) {
    if (seconds == null) return '0d';
    int s;
    if (seconds is int) {
      s = seconds;
    } else if (seconds is double) {
      s = seconds.toInt();
    } else if (seconds is String) {
      s = int.tryParse(seconds) ?? 0;
    } else {
      s = 0;
    }
    if (s <= 0) return '0d';
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    if (h > 0) return '${h}j ${m}m ${sec}d';
    if (m > 0) return '${m}m ${sec}d';
    return '${sec}d';
  }

  // Hitung durasi sesi aktif dari start_time hingga sekarang (dalam detik)
  // Dipanggil oleh: active_session_card.dart
  int getSessionDurationSeconds(Map<String, dynamic> session) {
    if (session['start_time'] == null) return 0;
    try {
      final startStr = session['start_time'].toString();
      // Parse tanpa timezone agar tidak ada konversi otomatis
      final localStart = DateTime.parse(startStr.split('.')[0]);
      final duration = DateTime.now().difference(localStart).inSeconds;
      return duration > 0 ? duration : 0;
    } catch (_) {
      return 0;
    }
  }
}

// ─── Provider ─────────────────────────────────────────────────

final examMonitorProvider = StateNotifierProvider.autoDispose
    .family<ExamMonitorNotifier, ExamMonitorState, String>(
  (ref, examId) => ExamMonitorNotifier(ref, examId),
);
```

- [ ] **Step 4: Jalankan tes — pastikan PASS**

```bash
flutter test test/exam_monitor_notifier_test.dart
```

Expected: `All tests passed`

- [ ] **Step 5: dart analyze**

```bash
dart analyze lib/screens/teacher/exam_monitor/exam_monitor_notifier.dart
```

Expected: `No issues found`

- [ ] **Step 6: Commit**

```bash
git add lib/screens/teacher/exam_monitor/exam_monitor_notifier.dart test/exam_monitor_notifier_test.dart
git commit -m "feat: tambah ExamMonitorState, ExamMonitorNotifier, dan unit tests (Fase 1)"
```

---

## Fase 2 — Section Widgets

### Task 3: exam_header_section.dart

**Files:**
- Create: `lib/screens/teacher/exam_monitor/sections/exam_header_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_header_section.dart
// SECTION: Exam Header
// Fungsi : Menampilkan info ujian (judul, status) dan 3 stat cards
// State  : ExamMonitorState via examMonitorProvider(examId)
// Methods: -
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_monitor_notifier.dart';

class ExamHeaderSection extends ConsumerWidget {
  final String examId;
  const ExamHeaderSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examMonitorProvider(examId));

    if (state.exam == null) return const SizedBox.shrink();
    final exam = state.exam!;

    final now = DateTime.now();
    final startTime = DateTime.parse(exam['start_time']);
    final endTime = DateTime.parse(exam['end_time']);
    final isActive = now.isAfter(startTime) && now.isBefore(endTime);

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.05),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exam['title'] ?? 'Tanpa Judul',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${exam['subjects']?['name'] ?? 'N/A'} - ${exam['classes']?['name'] ?? 'N/A'}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isActive ? AppTheme.materialGreen : AppTheme.grey500,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  isActive ? 'Aktif' : 'Tidak Aktif',
                  style: const TextStyle(
                    color: AppTheme.pureWhite,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingMd),
          Row(
            children: [
              _buildStatCard(context, 'Total Peserta', '${state.allSessions.length}', Icons.people_outline),
              const SizedBox(width: AppTheme.spacingMd),
              _buildStatCard(context, 'Sedang Mengerjakan', '${state.activeSessions.length}', Icons.live_help, AppTheme.materialOrange),
              const SizedBox(width: AppTheme.spacingMd),
              _buildStatCard(context, 'Selesai', '${state.completedSessions.length}', Icons.check_circle, AppTheme.materialGreen),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String label, String value, IconData icon, [Color? color]) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: (color ?? Theme.of(context).colorScheme.primary).withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color ?? Theme.of(context).colorScheme.primary, size: 24),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: color ?? Theme.of(context).colorScheme.primary,
                  ),
            ),
            Text(
              label,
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

- [ ] **Step 2: dart analyze**

```bash
dart analyze lib/screens/teacher/exam_monitor/sections/exam_header_section.dart
```

Expected: `No issues found`

---

### Task 4: active_sessions_section.dart

**Files:**
- Create: `lib/screens/teacher/exam_monitor/sections/active_sessions_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : active_sessions_section.dart
// SECTION: Tab Aktif
// Fungsi : Menampilkan list sesi yang sedang berjalan
// State  : ExamMonitorState via examMonitorProvider(examId)
// Methods: -
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_monitor_notifier.dart';
import 'session_cards/active_session_card.dart';

class ActiveSessionsSection extends ConsumerWidget {
  final String examId;
  const ActiveSessionsSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examMonitorProvider(examId));

    if (state.activeSessions.isEmpty) {
      return _buildEmptyState(context, 'Tidak ada siswa yang sedang mengerjakan ujian');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.activeSessions.length,
      itemBuilder: (_, index) => ActiveSessionCard(
        examId: examId,
        session: state.activeSessions[index],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.hourglass_empty, size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text(message,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: dart analyze**

```bash
dart analyze lib/screens/teacher/exam_monitor/sections/active_sessions_section.dart
```

Expected: Error karena `ActiveSessionCard` belum ada — ini normal, lanjutkan.

---

### Task 5: completed_sessions_section.dart

**Files:**
- Create: `lib/screens/teacher/exam_monitor/sections/completed_sessions_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : completed_sessions_section.dart
// SECTION: Tab Selesai
// Fungsi : Menampilkan list sesi yang sudah selesai
// State  : ExamMonitorState via examMonitorProvider(examId)
// Methods: -
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_monitor_notifier.dart';
import 'session_cards/completed_session_card.dart';

class CompletedSessionsSection extends ConsumerWidget {
  final String examId;
  const CompletedSessionsSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examMonitorProvider(examId));

    if (state.completedSessions.isEmpty) {
      return _buildEmptyState(context, 'Belum ada siswa yang selesai mengerjakan');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.completedSessions.length,
      itemBuilder: (_, index) => CompletedSessionCard(
        examId: examId,
        session: state.completedSessions[index],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.hourglass_empty, size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text(message,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
```

---

### Task 6: all_sessions_section.dart

**Files:**
- Create: `lib/screens/teacher/exam_monitor/sections/all_sessions_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : all_sessions_section.dart
// SECTION: Tab Semua
// Fungsi : Menampilkan semua sesi (aktif + selesai) dalam satu list
// State  : ExamMonitorState via examMonitorProvider(examId)
// Methods: -
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_monitor_notifier.dart';
import 'session_cards/active_session_card.dart';
import 'session_cards/completed_session_card.dart';

class AllSessionsSection extends ConsumerWidget {
  final String examId;
  const AllSessionsSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examMonitorProvider(examId));

    if (state.allSessions.isEmpty) {
      return _buildEmptyState(context, 'Belum ada sesi ujian');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.allSessions.length,
      itemBuilder: (_, index) {
        final session = state.allSessions[index];
        if (session['status'] == 'In Progress') {
          return ActiveSessionCard(examId: examId, session: session);
        }
        return CompletedSessionCard(examId: examId, session: session);
      },
    );
  }

  Widget _buildEmptyState(BuildContext context, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.hourglass_empty, size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text(message,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
```

---

### Task 7: end_session_dialog.dart

**Files:**
- Create: `lib/screens/teacher/exam_monitor/sections/session_cards/end_session_dialog.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : end_session_dialog.dart
// Fungsi : Dialog konfirmasi untuk mengakhiri sesi ujian siswa
// State  : ExamMonitorState via examMonitorProvider(examId)
// Methods: endStudentSession(sessionId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exam_monitor_notifier.dart';

class EndSessionDialog extends ConsumerWidget {
  final String examId;
  final String sessionId;

  const EndSessionDialog({
    super.key,
    required this.examId,
    required this.sessionId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AlertDialog(
      title: const Text('Akhiri Sesi'),
      content: const Text('Apakah Anda yakin ingin mengakhiri sesi ujian siswa ini?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            ref.read(examMonitorProvider(examId).notifier).endStudentSession(sessionId);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          child: const Text('Akhiri'),
        ),
      ],
    );
  }
}
```

---

### Task 8: completed_session_card.dart

**Files:**
- Create: `lib/screens/teacher/exam_monitor/sections/session_cards/completed_session_card.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : completed_session_card.dart
// Fungsi : Card untuk sesi yang sudah selesai
// State  : ExamMonitorState via examMonitorProvider(examId)
// Methods: formatDateTime()
// Note   : student_results sudah dinormalisasi di Notifier (Rule 2)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exam_monitor_notifier.dart';

class CompletedSessionCard extends ConsumerWidget {
  final String examId;
  final Map<String, dynamic> session;

  const CompletedSessionCard({
    super.key,
    required this.examId,
    required this.session,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(examMonitorProvider(examId).notifier);
    final studentName = session['users']?['full_name'] ?? 'Siswa Tidak Diketahui';
    final results = session['student_results'] as Map<String, dynamic>?;
    final percentage = results?['percentage'] as double?;
    final passed = results?['passed'] as bool?;

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.materialGreen.withValues(alpha: 0.1),
          child: const Icon(Icons.check_circle, color: AppTheme.materialGreen),
        ),
        title: Text(studentName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (session['start_time'] != null)
              Text('Mulai: ${notifier.formatDateTime(session['start_time'])}'),
            if (session['end_time'] != null)
              Text('Selesai: ${notifier.formatDateTime(session['end_time'])}'),
          ],
        ),
        trailing: SizedBox(
          width: 60,
          child: Align(
            alignment: Alignment.centerRight,
            child: percentage != null
                ? Text(
                    '${percentage.toStringAsFixed(0)}%',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: (passed == true || percentage >= 70)
                              ? AppTheme.materialGreen
                              : AppTheme.materialOrange,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
      ),
    );
  }
}
```

---

### Task 9: active_session_card.dart

**Files:**
- Create: `lib/screens/teacher/exam_monitor/sections/session_cards/active_session_card.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : active_session_card.dart
// Fungsi : Card untuk sesi yang sedang berjalan
// State  : ExamMonitorState via examMonitorProvider(examId)
// Methods: getSessionDurationSeconds(), formatDuration()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exam_monitor_notifier.dart';
import 'end_session_dialog.dart';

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
    final studentName = session['users']?['full_name'] ?? 'Siswa Tidak Diketahui';
    final duration = notifier.getSessionDurationSeconds(session);
    final timeRemaining = session['remaining_time'] ?? 0;
    final currentQuestion = session['current_question'] ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.materialOrange.withValues(alpha: 0.1),
                  child: const Icon(Icons.person, color: AppTheme.materialOrange),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        studentName,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      Text(
                        session['users']?['email'] ?? '',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.materialOrange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Aktif',
                    style: TextStyle(
                      color: AppTheme.materialOrange,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Row(
              children: [
                _buildSessionInfo(context, Icons.timer, 'Durasi', notifier.formatDuration(duration)),
                const SizedBox(width: AppTheme.spacingLg),
                _buildSessionInfo(context, Icons.help_outline, 'Soal', '$currentQuestion'),
                const SizedBox(width: AppTheme.spacingLg),
                _buildSessionInfo(context, Icons.hourglass_top, 'Sisa Waktu', notifier.formatDuration(timeRemaining)),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => EndSessionDialog(
                      examId: examId,
                      sessionId: session['id'],
                    ),
                  ),
                  icon: const Icon(Icons.stop, size: 16),
                  label: const Text('Akhiri Sesi'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.materialRed,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionInfo(BuildContext context, IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        Text(value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        Text(label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                )),
      ],
    );
  }
}
```

- [ ] **Step 2: dart analyze semua section sekaligus**

```bash
dart analyze lib/screens/teacher/exam_monitor/
```

Expected: `No issues found`

- [ ] **Step 3: Commit Fase 2**

```bash
git add lib/screens/teacher/exam_monitor/sections/
git commit -m "feat: tambah section widgets ExamMonitor (Fase 2)"
```

---

## Fase 3 — Screen Baru

### Task 10: exam_monitor_screen.dart (baru)

**Files:**
- Create: `lib/screens/teacher/exam_monitor/exam_monitor_screen.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_monitor_screen.dart
// Fungsi : Entry point halaman Monitoring Ujian
//          Hanya berisi Scaffold, AppBar, TabBar, dan susunan section
// Provider: examMonitorProvider(examId)
// Note   : ConsumerStatefulWidget karena butuh TabController
//          (SingleTickerProviderStateMixin)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'exam_monitor_notifier.dart';
import 'sections/exam_header_section.dart';
import 'sections/active_sessions_section.dart';
import 'sections/completed_sessions_section.dart';
import 'sections/all_sessions_section.dart';

class ExamMonitorScreen extends ConsumerStatefulWidget {
  final String examId;
  const ExamMonitorScreen({super.key, required this.examId});

  @override
  ConsumerState<ExamMonitorScreen> createState() => _ExamMonitorScreenState();
}

class _ExamMonitorScreenState extends ConsumerState<ExamMonitorScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(examMonitorProvider(widget.examId));

    if (state.isLoading && state.exam == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (state.errorMessage != null && state.exam == null) {
      return Scaffold(body: _buildErrorState(context, state.errorMessage!));
    }

    final layout = PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Monitoring Ujian'),
          leading: MediaQuery.sizeOf(context).width < 768
              ? IconButton(
                  onPressed: _handleBack,
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Kembali',
                )
              : null,
          actions: [
            IconButton(
              onPressed: () => context.go('/teacher/exams/${widget.examId}'),
              icon: const Icon(Icons.info_outline),
              tooltip: 'Lihat Detail',
            ),
            if (MediaQuery.sizeOf(context).width < 768)
              IconButton(
                onPressed: () =>
                    ref.read(examMonitorProvider(widget.examId).notifier).loadExamData(),
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh',
              ),
          ],
          bottom: TabBar(
            controller: _tabController,
            labelColor: AppTheme.pureWhite,
            unselectedLabelColor: AppTheme.navyDarkGray.withValues(alpha: 0.6),
            tabs: [
              Tab(
                icon: Icon(
                  Icons.live_help,
                  size: 20,
                  color: _tabController.index == 0
                      ? AppTheme.pureWhite
                      : AppTheme.navyDarkGray.withValues(alpha: 0.6),
                ),
                text: 'Aktif',
              ),
              Tab(
                icon: Icon(
                  Icons.check_circle,
                  size: 20,
                  color: _tabController.index == 1
                      ? AppTheme.pureWhite
                      : AppTheme.navyDarkGray.withValues(alpha: 0.6),
                ),
                text: 'Selesai',
              ),
              Tab(
                icon: Icon(
                  Icons.list,
                  size: 20,
                  color: _tabController.index == 2
                      ? AppTheme.pureWhite
                      : AppTheme.navyDarkGray.withValues(alpha: 0.6),
                ),
                text: 'Semua',
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            ExamHeaderSection(examId: widget.examId),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  ActiveSessionsSection(examId: widget.examId),
                  CompletedSessionsSection(examId: widget.examId),
                  AllSessionsSection(examId: widget.examId),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: layout,
      webChild: layout,
    );
  }

  // Kembali ke halaman daftar ujian
  // Dipanggil oleh: AppBar leading + PopScope
  void _handleBack() => context.go('/teacher/exams');

  // Tampilkan error state saat data awal gagal dimuat
  // Dipanggil oleh: build() saat errorMessage != null && exam == null
  Widget _buildErrorState(BuildContext context, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Theme.of(context).colorScheme.error),
          const SizedBox(height: 16),
          Text(
            'Terjadi Kesalahan',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
          ),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () =>
                ref.read(examMonitorProvider(widget.examId).notifier).loadExamData(),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: dart analyze**

```bash
dart analyze lib/screens/teacher/exam_monitor/exam_monitor_screen.dart
```

Expected: `No issues found`

- [ ] **Step 3: Commit Fase 3**

```bash
git add lib/screens/teacher/exam_monitor/exam_monitor_screen.dart
git commit -m "feat: tambah ExamMonitorScreen baru dalam folder modular (Fase 3)"
```

---

## Fase 4 — Switch Router & Test Manual

### Task 11: Update app_router.dart

**Files:**
- Modify: `lib/app_router.dart` line 23

- [ ] **Step 1: Ganti import di app_router.dart**

Cari baris:
```dart
import 'screens/teacher/exam_monitor_screen.dart';
```

Ganti dengan:
```dart
import 'screens/teacher/exam_monitor/exam_monitor_screen.dart';
```

- [ ] **Step 2: dart analyze app_router.dart**

```bash
dart analyze lib/app_router.dart
```

Expected: `No issues found`

- [ ] **Step 3: dart analyze seluruh project**

```bash
dart analyze lib/
```

Expected: `No issues found`

- [ ] **Step 4: Test manual — checklist**

Lakukan hot restart, buka halaman monitor ujian, dan verifikasi:

```
□ Halaman bisa dibuka dari ExamDetail → tombol Monitor
□ AppBar menampilkan "Monitoring Ujian" + TabBar 3 tab
□ Tab "Aktif" tampil — jika ada sesi aktif, card muncul dengan nama siswa, durasi, sisa waktu
□ Tab "Selesai" tampil — jika ada sesi selesai, card muncul dengan nama + persentase
□ Tab "Semua" tampil — gabungan kedua jenis card
□ Tombol "Akhiri Sesi" → dialog konfirmasi muncul
□ Dialog "Akhiri" → sesi berakhir + notifikasi sukses + data refresh
□ Dialog "Batal" → tidak ada perubahan
□ Tombol Refresh (mobile) → data reload
□ Tombol Info → navigasi ke ExamDetail
□ Tombol Back / gesture back → navigasi ke /teacher/exams
□ Data auto-refresh setiap ±5 detik (lihat di console: "[ExamMonitor] loadExamData() dipanggil")
□ Buka halaman, tunggu 10 detik, navigasi keluar → tidak ada error "setState after dispose"
```

- [ ] **Step 5: Commit Fase 4**

```bash
git add lib/app_router.dart
git commit -m "feat: update router ke ExamMonitorScreen folder baru (Fase 4)"
```

---

## Fase 5 — Dokumentasi & Cleanup

### Task 12: Annotate file lama, tulis docs, update blueprint, hapus file lama

**Files:**
- Modify (sementara): `lib/screens/teacher/exam_monitor_screen.dart`
- Create: `docs/Fitur/Teacher/exam_monitor_refactor_design.md`
- Modify: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`
- Delete: `lib/screens/teacher/exam_monitor_screen.dart`

- [ ] **Step 1: Annotate file lama**

Tambahkan komentar section di `lib/screens/teacher/exam_monitor_screen.dart` sebelum menghapus:

```dart
// ========= SECTION: State Variables =========
// Fungsi : Menyimpan data exam, sesi (active/completed/all), loading, error
// Fields : _exam, _activeSessions, _completedSessions, _allSessions, _isLoading, _error
// Methods: _loadExamData(), _setupRealtimeSubscription()
// =========================================

// ========= SECTION: Exam Header =========
// Fungsi : Menampilkan judul ujian, mata pelajaran, badge status, 3 stat cards
// Fields : _exam, _activeSessions, _completedSessions, _allSessions
// Methods: _buildExamHeader(), _buildStatCard()
// =========================================

// ========= SECTION: Tab Sections =========
// Fungsi : Menampilkan 3 tab — Aktif, Selesai, Semua
// Fields : _activeSessions, _completedSessions, _allSessions
// Methods: _buildActiveSessionsTab(), _buildCompletedSessionsTab(), _buildAllSessionsTab()
// =========================================

// ========= SECTION: Session Cards =========
// Fungsi : Render card per sesi — berbeda untuk aktif vs selesai
// Fields : session data map
// Methods: _buildActiveSessionCard(), _buildCompletedSessionCard(), _buildSessionInfo()
// =========================================

// ========= SECTION: Actions =========
// Fungsi : Mengakhiri sesi siswa via Supabase update
// Methods: _endStudentSession()
// =========================================

// ========= SECTION: Utilities =========
// Fungsi : Format datetime dan durasi untuk display
// Methods: _formatDateTime(), _formatDuration()
// =========================================
```

- [ ] **Step 2: Buat dokumentasi fitur**

Buat `docs/Fitur/Teacher/exam_monitor_refactor_design.md`:

```markdown
# Exam Monitor Screen — Refactor Design

**Tanggal:** 2026-03-23
**Role:** Teacher
**Screen:** ExamMonitorScreen
**Spec:** `docs/superpowers/specs/2026-03-23-exam-monitor-refactor-design.md`

## Lokasi File

```
lib/screens/teacher/exam_monitor/
├── exam_monitor_screen.dart
├── exam_monitor_notifier.dart
└── sections/
    ├── exam_header_section.dart
    ├── active_sessions_section.dart
    ├── completed_sessions_section.dart
    ├── all_sessions_section.dart
    └── session_cards/
        ├── active_session_card.dart
        ├── completed_session_card.dart
        └── end_session_dialog.dart
```

## Ringkasan Perubahan

- Dipecah dari 1 file monolitik (871 baris) menjadi 9 file modular
- State + business logic dipindah ke `ExamMonitorNotifier`
- Timer.periodic leak diperbaiki — objek Timer kini disimpan dan di-cancel di `dispose()`
- `student_results` normalisasi (list → Map?) dilakukan di Notifier, bukan di widget
- `formatDateTime`, `formatDuration`, `getSessionDurationSeconds` dipindah ke Notifier
- Semua `print()` diganti `debugPrint()`
- Provider: `autoDispose.family` dengan `examId` sebagai parameter

## Provider

```dart
final examMonitorProvider = StateNotifierProvider.autoDispose
    .family<ExamMonitorNotifier, ExamMonitorState, String>(
  (ref, examId) => ExamMonitorNotifier(ref, examId),
);
```
```

- [ ] **Step 3: Update tabel riwayat di blueprint**

Buka `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`, cari tabel `## Riwayat Implementasi`, tambah baris:

```markdown
| 2026-03-23 | ExamMonitorScreen | Teacher | `docs/Fitur/Teacher/exam_monitor_refactor_design.md` |
```

- [ ] **Step 4: Hapus file lama**

```bash
rm lib/screens/teacher/exam_monitor_screen.dart
```

- [ ] **Step 5: dart analyze — pastikan tidak ada import rusak**

```bash
dart analyze lib/
```

Expected: `No issues found`

- [ ] **Step 6: Jalankan semua tests**

```bash
flutter test
```

Expected: `All tests passed`

- [ ] **Step 7: Commit Fase 5**

```bash
git add -A
git commit -m "feat: docs, hapus file lama exam_monitor_screen (Fase 5)"
```

---

## Checklist Final

```
□ dart analyze tanpa error atau warning baru
□ flutter test semua passing
□ Semua fitur screen lama berjalan di screen baru
□ Timer polling berjalan dan ter-cancel saat keluar halaman (tidak ada "setState after dispose")
□ File lama lib/screens/teacher/exam_monitor_screen.dart sudah dihapus
□ Route di app_router.dart mengarah ke file baru
□ Dokumentasi fitur sudah ditulis di docs/Fitur/Teacher/
□ Tabel riwayat di blueprint sudah diupdate
□ Semua commit sudah dibuat dengan pesan yang jelas
```
