# Admin Guard Mode Monitoring — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tambahkan halaman Monitor Ujian live untuk admin + Guard Mode toggle di edit ujian admin.

**Architecture:** 2 file baru (`AdminExamMonitorNotifier` + `AdminExamMonitorScreen`) + 8 modifikasi. Session card widgets di-refactor supaya utility functions diinline (tidak bergantung pada notifier) sehingga bisa dipakai admin tanpa coupling ke teacher's `examMonitorProvider`. Teacher behavior tidak berubah.

**Tech Stack:** Flutter + Riverpod (StateNotifier.autoDispose.family) + Supabase + go_router

---

## File Structure

**Dibuat:**
- `lib/screens/admin/exam_monitor/exam_monitor_notifier.dart` — AdminExamMonitorState + AdminExamMonitorNotifier + adminExamMonitorProvider
- `lib/screens/admin/exam_monitor/exam_monitor_screen.dart` — TabBar screen + inline sections + exam header

**Dimodifikasi:**
- `lib/services/admin/admin_exam_detail_service.dart` — tambah `is_flagged`, `violation_count`, `email` ke `getExamSessions()`; tambah `guard_mode` ke `loadExamForEdit()`
- `lib/screens/admin/exam_edit/exam_edit_notifier.dart` — tambah `guardMode` ke ExamEditState + `toggleGuardMode()` + load/save
- `lib/screens/admin/exam_edit/sections/settings_section.dart` — tambah SwitchListTile Guard Mode
- `lib/screens/admin/exam_detail/exam_detail_screen.dart` — tambah IconButton "Pantau Live" di AppBar
- `lib/screens/teacher/exam_monitor/sections/session_cards/active_session_card.dart` — inline format utils, hapus ConsumerWidget, tambah optional `onTerminate` callback
- `lib/screens/teacher/exam_monitor/sections/session_cards/completed_session_card.dart` — inline formatDateTime, hapus ConsumerWidget
- `lib/screens/teacher/exam_monitor/sections/session_cards/terminate_session_dialog.dart` — tambah optional `onConfirm` callback
- `lib/app_router.dart` — tambah route `:examId/monitor` di bawah admin exams

**Test:**
- `test/admin_exam_monitor_sort_test.dart` — unit test `sortActiveSessions()` di `AdminExamMonitorNotifier`

---

## Task 1: Extend AdminExamDetailService

**Files:**
- Modify: `lib/services/admin/admin_exam_detail_service.dart:65-82` (`getExamSessions`)
- Modify: `lib/services/admin/admin_exam_detail_service.dart:103-112` (`loadExamForEdit`)

> Tidak ada unit test untuk service layer ini — thin DB wrapper yang tidak bisa ditest tanpa Supabase.

- [ ] **Step 1: Update `getExamSessions()` — tambah kolom Guard Mode**

  Di `getExamSessions()`, ganti blok `.select(...)` menjadi:

  ```dart
  final result = await _supabase
      .from('student_exam_sessions')
      .select('''
        id,
        student_id,
        start_time,
        end_time,
        status,
        remaining_time,
        current_question,
        is_flagged,
        violation_count,
        users!inner(full_name, email),
        student_results(score)
      ''')
      .eq('exam_id', examId)
      .order('start_time', ascending: false);
  ```

- [ ] **Step 2: Update `loadExamForEdit()` — tambah `guard_mode`**

  Ganti blok `.select(...)` menjadi:

  ```dart
  final result = await _supabase.from('exams').select('''
    id, title, description, start_time, end_time, status,
    randomize_questions, show_results_immediately, mc_weight,
    guard_mode,
    subject_id, class_id, exam_type_id,
    subjects(name), classes(name, grade_level),
    exam_types(name, duration_minutes)
  ''').eq('id', examId).single();
  ```

- [ ] **Step 3: Commit**

  ```bash
  git add lib/services/admin/admin_exam_detail_service.dart
  git commit -m "feat(admin): extend getExamSessions + loadExamForEdit dengan kolom Guard Mode"
  ```

---

## Task 2: Add guardMode ke admin ExamEditState + Notifier

**Files:**
- Modify: `lib/screens/admin/exam_edit/exam_edit_notifier.dart`

- [ ] **Step 1: Tambah `guardMode` field ke `ExamEditState`**

  Di `ExamEditState`, tambah field setelah `showResultsImmediately`:

  ```dart
  final bool guardMode;
  ```

  Di constructor, tambah:

  ```dart
  this.guardMode = false,
  ```

  Di `copyWith`, tambah parameter:

  ```dart
  bool? guardMode,
  ```

  Di body `copyWith` (return statement), tambah:

  ```dart
  guardMode: guardMode ?? this.guardMode,
  ```

- [ ] **Step 2: Tambah `toggleGuardMode()` ke `AdminExamEditNotifier`**

  Tambah method di bagian `// ── Pengaturan ─` setelah `updateShowResultsImmediately`:

  ```dart
  void toggleGuardMode() =>
      state = state.copyWith(guardMode: !state.guardMode, hasUnsavedData: true);
  ```

- [ ] **Step 3: Load `guard_mode` dari DB di `loadInitialData()`**

  Di `loadInitialData()`, dalam blok `state = state.copyWith(...)` setelah baris `showResultsImmediately:`, tambah:

  ```dart
  guardMode: examResponse['guard_mode'] as bool? ?? false,
  ```

- [ ] **Step 4: Include `guard_mode` di payload `submit()`**

  Di `submit()`, dalam map yang dikirim ke `AdminExamDetailService.updateExam(...)`, tambah setelah `'mc_weight': finalMcWeight,`:

  ```dart
  'guard_mode': state.guardMode,
  ```

- [ ] **Step 5: Commit**

  ```bash
  git add lib/screens/admin/exam_edit/exam_edit_notifier.dart
  git commit -m "feat(admin): tambah guardMode ke ExamEditState + toggleGuardMode + load/save"
  ```

---

## Task 3: Add Guard Mode toggle ke admin settings_section.dart

**Files:**
- Modify: `lib/screens/admin/exam_edit/sections/settings_section.dart`

- [ ] **Step 1: Tambah SwitchListTile Guard Mode**

  Di `SettingsSection.build()`, setelah SwitchListTile `showResultsImmediately`, tambah:

  ```dart
  SwitchListTile(
    secondary: const Icon(Icons.shield_outlined),
    title: const Text('Guard Mode'),
    subtitle: const Text(
      'Aktifkan keamanan anti-kecurangan. Siswa tidak dapat keluar dari layar ujian.',
    ),
    value: state.guardMode,
    onChanged: (_) => notifier.toggleGuardMode(),
  ),
  ```

- [ ] **Step 2: Verifikasi build kompilasi**

  ```bash
  flutter analyze lib/screens/admin/exam_edit/sections/settings_section.dart
  ```

  Expected: no issues.

- [ ] **Step 3: Commit**

  ```bash
  git add lib/screens/admin/exam_edit/sections/settings_section.dart
  git commit -m "feat(admin): tambah SwitchListTile Guard Mode ke settings section"
  ```

---

## Task 4: Refactor teacher session cards — hapus coupling ke notifier

**Files:**
- Modify: `lib/screens/teacher/exam_monitor/sections/session_cards/completed_session_card.dart`
- Modify: `lib/screens/teacher/exam_monitor/sections/session_cards/active_session_card.dart`
- Modify: `lib/screens/teacher/exam_monitor/sections/session_cards/terminate_session_dialog.dart`

**Tujuan:** Agar admin bisa pakai card yang sama tanpa menciptakan `examMonitorProvider` yang tidak perlu.
- `CompletedSessionCard` dan `ActiveSessionCard` dikonversi ke `StatelessWidget` dengan inlined utility methods.
- `TerminateSessionDialog` dapat optional `onConfirm` callback — jika diberikan, pakai itu; jika null (teacher default), tetap baca `examMonitorProvider`.
- Teacher sections tidak perlu diubah (backward compatible).

- [ ] **Step 1: Tulis ulang `completed_session_card.dart`**

  Ganti seluruh isi file dengan:

  ```dart
  // ══════════════════════════════════════════════════════════════
  // FILE   : completed_session_card.dart
  // Fungsi : Card untuk sesi yang sudah selesai
  // Note   : StatelessWidget — formatDateTime diinline, tidak depend on notifier
  // ══════════════════════════════════════════════════════════════

  import 'package:flutter/material.dart';
  import '../../../../../theme/app_theme.dart';

  class CompletedSessionCard extends StatelessWidget {
    final String examId;
    final Map<String, dynamic> session;

    const CompletedSessionCard({
      super.key,
      required this.examId,
      required this.session,
    });

    @override
    Widget build(BuildContext context) {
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
                Text('Mulai: ${_formatDateTime(session['start_time'])}'),
              if (session['end_time'] != null)
                Text('Selesai: ${_formatDateTime(session['end_time'])}'),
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
                            color: passed == true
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

    // Format datetime string ke dd/MM/yyyy HH:mm WIB
    // DB menyimpan WIB time dengan UTC timezone indicator — komponen waktu dipakai langsung
    String _formatDateTime(String? dateTimeStr) {
      if (dateTimeStr == null) return 'N/A';
      final dt = DateTime.parse(dateTimeStr);
      final d = dt.isUtc
          ? DateTime(dt.year, dt.month, dt.day, dt.hour, dt.minute)
          : dt;
      return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
          '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')} WIB';
    }
  }
  ```

- [ ] **Step 2: Tulis ulang `active_session_card.dart`**

  Ganti seluruh isi file dengan:

  ```dart
  // ══════════════════════════════════════════════════════════════
  // FILE   : active_session_card.dart
  // Fungsi : Card untuk sesi yang sedang berjalan
  //          Highlight merah + badge CURANG jika is_flagged=true
  // Note   : StatelessWidget — format utils diinline, tidak depend on notifier
  //          onTerminate optional: jika null, TerminateSessionDialog baca examMonitorProvider
  // ══════════════════════════════════════════════════════════════

  import 'package:flutter/material.dart';
  import '../../../../../theme/app_theme.dart';
  import 'terminate_session_dialog.dart';

  class ActiveSessionCard extends StatelessWidget {
    final String examId;
    final Map<String, dynamic> session;

    /// Callback terminate — diperlukan saat dipakai oleh admin.
    /// Jika null (default untuk teacher), TerminateSessionDialog membaca examMonitorProvider.
    final Future<void> Function(String sessionId)? onTerminate;

    const ActiveSessionCard({
      super.key,
      required this.examId,
      required this.session,
      this.onTerminate,
    });

    @override
    Widget build(BuildContext context) {
      final studentName =
          session['users']?['full_name'] ?? 'Siswa Tidak Diketahui';
      final duration = _getSessionDurationSeconds(session);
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
                      color:
                          isFlagged ? Colors.white : AppTheme.materialOrange,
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
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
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
              if (isFlagged && violationCount > 0) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.crisis_alert,
                        color: Colors.amber, size: 16),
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
                      _formatDuration(duration),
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
                      _formatDuration(timeRemaining),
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
                        onConfirm: onTerminate,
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

    // Format detik ke string Xj Ym Zd
    static String _formatDuration(dynamic seconds) {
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
    static int _getSessionDurationSeconds(Map<String, dynamic> session) {
      if (session['start_time'] == null) return 0;
      try {
        final startStr = session['start_time'].toString();
        final localStart = DateTime.parse(startStr.split('.')[0]);
        final duration = DateTime.now().difference(localStart).inSeconds;
        return duration > 0 ? duration : 0;
      } catch (_) {
        return 0;
      }
    }
  }
  ```

- [ ] **Step 3: Update `terminate_session_dialog.dart` — tambah optional `onConfirm`**

  Tambah field `onConfirm` di class:

  ```dart
  final Future<void> Function(String sessionId)? onConfirm;
  ```

  Tambah ke constructor:

  ```dart
  this.onConfirm,
  ```

  Ganti `onPressed` di tombol "Hentikan & Nilai 0":

  ```dart
  onPressed: () {
    Navigator.pop(context);
    if (onConfirm != null) {
      onConfirm!(sessionId);
    } else {
      ref
          .read(examMonitorProvider(examId).notifier)
          .terminateStudentSession(sessionId);
    }
  },
  ```

  Catatan: import `exam_monitor_notifier.dart` dan `flutter_riverpod` tetap ada (masih dipakai saat `onConfirm == null`).

- [ ] **Step 4: Verifikasi tidak ada error**

  ```bash
  flutter analyze lib/screens/teacher/exam_monitor/sections/session_cards/
  ```

  Expected: no issues.

- [ ] **Step 5: Commit**

  ```bash
  git add lib/screens/teacher/exam_monitor/sections/session_cards/
  git commit -m "refactor(teacher): session cards hapus notifier coupling — inline utils, tambah onTerminate/onConfirm callback"
  ```

---

## Task 5: Create AdminExamMonitorNotifier

**Files:**
- Create: `lib/screens/admin/exam_monitor/exam_monitor_notifier.dart`
- Create (test): `test/admin_exam_monitor_sort_test.dart`

- [ ] **Step 1: Tulis test untuk `sortActiveSessions()` terlebih dahulu**

  Buat file `test/admin_exam_monitor_sort_test.dart`:

  ```dart
  // test/admin_exam_monitor_sort_test.dart
  // Unit test untuk sortActiveSessions() di AdminExamMonitorNotifier
  // Tidak butuh Supabase — method adalah pure logic

  import 'package:flutter_test/flutter_test.dart';
  import 'package:flutter_riverpod/flutter_riverpod.dart';
  import 'package:cbt_system/screens/admin/exam_monitor/exam_monitor_notifier.dart';

  void main() {
    late AdminExamMonitorNotifier notifier;

    setUp(() {
      final container = ProviderContainer();
      notifier = container.read(adminExamMonitorProvider('test-exam').notifier);
      addTearDown(container.dispose);
    });

    test('flagged sessions muncul di atas non-flagged', () {
      final sessions = [
        {'id': '1', 'is_flagged': false, 'violation_count': 0, 'start_time': '2026-01-01T08:00:00'},
        {'id': '2', 'is_flagged': true, 'violation_count': 1, 'start_time': '2026-01-01T09:00:00'},
        {'id': '3', 'is_flagged': false, 'violation_count': 0, 'start_time': '2026-01-01T07:00:00'},
      ];
      final sorted = notifier.sortActiveSessions(sessions);
      expect(sorted[0]['id'], '2');      // flagged pertama
      expect(sorted[1]['id'], '3');      // non-flagged, start_time lebih awal
      expect(sorted[2]['id'], '1');
    });

    test('multiple flagged diurutkan violation_count desc', () {
      final sessions = [
        {'id': '1', 'is_flagged': true, 'violation_count': 2, 'start_time': '2026-01-01T08:00:00'},
        {'id': '2', 'is_flagged': true, 'violation_count': 5, 'start_time': '2026-01-01T09:00:00'},
        {'id': '3', 'is_flagged': true, 'violation_count': 1, 'start_time': '2026-01-01T07:00:00'},
      ];
      final sorted = notifier.sortActiveSessions(sessions);
      expect(sorted[0]['id'], '2');  // violation_count 5
      expect(sorted[1]['id'], '1');  // violation_count 2
      expect(sorted[2]['id'], '3');  // violation_count 1
    });
  }
  ```

- [ ] **Step 2: Jalankan test — harus FAIL (file belum ada)**

  ```bash
  cd E:/Kuliah/Repo/cbt_system/.worktrees/guard-mode && flutter test test/admin_exam_monitor_sort_test.dart
  ```

  Expected: FAIL dengan error `Target of URI doesn't exist`.

- [ ] **Step 3: Buat `lib/screens/admin/exam_monitor/exam_monitor_notifier.dart`**

  ```dart
  // ══════════════════════════════════════════════════════════════
  // FILE   : exam_monitor_notifier.dart  (admin)
  // Fungsi : State management monitoring ujian untuk Admin
  // Provider: adminExamMonitorProvider (autoDispose.family<..., String>)
  // Perbedaan dari teacher: query via AdminExamDetailService (no created_by filter)
  // ══════════════════════════════════════════════════════════════

  import 'dart:async';
  import 'package:flutter/foundation.dart';
  import 'package:flutter_riverpod/flutter_riverpod.dart';
  import '../../../providers/notification_provider.dart';
  import '../../../services/admin/admin_exam_detail_service.dart';
  import '../../../services/teacher/teacher_session_service.dart';

  // ─── State ───────────────────────────────────────────────────

  class AdminExamMonitorState {
    final Map<String, dynamic>? exam;
    final List<Map<String, dynamic>> activeSessions;
    final List<Map<String, dynamic>> completedSessions;
    final List<Map<String, dynamic>> allSessions;
    final bool isLoading;
    final String? errorMessage;

    const AdminExamMonitorState({
      this.exam,
      this.activeSessions = const [],
      this.completedSessions = const [],
      this.allSessions = const [],
      this.isLoading = false,
      this.errorMessage,
    });

    AdminExamMonitorState copyWith({
      Map<String, dynamic>? exam,
      List<Map<String, dynamic>>? activeSessions,
      List<Map<String, dynamic>>? completedSessions,
      List<Map<String, dynamic>>? allSessions,
      bool? isLoading,
      String? errorMessage,
      bool clearError = false,
    }) {
      return AdminExamMonitorState(
        exam: exam ?? this.exam,
        activeSessions: activeSessions ?? this.activeSessions,
        completedSessions: completedSessions ?? this.completedSessions,
        allSessions: allSessions ?? this.allSessions,
        isLoading: isLoading ?? this.isLoading,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
    }
  }

  // ─── Notifier ─────────────────────────────────────────────────

  class AdminExamMonitorNotifier extends StateNotifier<AdminExamMonitorState> {
    final Ref _ref;
    final String _examId;
    Timer? _pollingTimer;

    AdminExamMonitorNotifier(Ref ref, String examId)
        : _ref = ref,
          _examId = examId,
          super(const AdminExamMonitorState()) {
      loadExamData();
      _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (mounted) loadExamData();
      });
    }

    @override
    void dispose() {
      _pollingTimer?.cancel();
      super.dispose();
    }

    // ========= GROUP: Inisialisasi =========

    // Memuat data exam dan semua sesi dari Supabase (tanpa filter created_by)
    Future<void> loadExamData() async {
      debugPrint('=== [AdminExamMonitor] loadExamData() dipanggil ===');
      try {
        state = state.copyWith(isLoading: true, clearError: true);

        final exam = await AdminExamDetailService.getExamWithDetails(_examId);
        final sessions = await AdminExamDetailService.getExamSessions(_examId);

        if (!mounted) return;
        state = state.copyWith(
          exam: exam,
          allSessions: sessions,
          activeSessions: sortActiveSessions(
            sessions.where((s) => s['status'] == 'In Progress').toList(),
          ),
          completedSessions:
              sessions.where((s) => s['status'] == 'Completed').toList(),
          isLoading: false,
        );
        debugPrint('[AdminExamMonitor] Data dimuat: ${sessions.length} sesi');
      } catch (e, stackTrace) {
        debugPrint('[AdminExamMonitor] ERROR loadExamData: $e');
        debugPrint('[AdminExamMonitor] StackTrace: $stackTrace');
        if (!mounted) return;
        state = state.copyWith(isLoading: false, errorMessage: e.toString());
      }
    }

    // ========= GROUP: Aksi =========

    // Terminasi paksa sesi siswa — hapus jawaban, score=0
    // Dipanggil oleh: ActiveSessionCard via onTerminate callback
    Future<void> terminateStudentSession(String sessionId) async {
      debugPrint('=== [AdminExamMonitor] terminateStudentSession() $sessionId ===');
      try {
        await TeacherSessionService.terminateStudentSession(sessionId);
        _ref
            .read(notificationProvider.notifier)
            .showSuccess('Sesi berhasil dihentikan. Nilai 0 telah diberikan.');
        await loadExamData();
      } catch (e, stackTrace) {
        debugPrint('[AdminExamMonitor] ERROR terminateStudentSession: $e');
        debugPrint('[AdminExamMonitor] StackTrace: $stackTrace');
        _ref
            .read(notificationProvider.notifier)
            .showError('Gagal menghentikan sesi: $e');
      }
    }

    // ========= GROUP: Utilities =========

    // Urutkan: flagged (violation_count desc) di atas, lalu non-flagged (start_time asc)
    List<Map<String, dynamic>> sortActiveSessions(
        List<Map<String, dynamic>> sessions) {
      final flagged = sessions.where((s) => s['is_flagged'] == true).toList()
        ..sort((a, b) {
          final aCount = (a['violation_count'] as int?) ?? 0;
          final bCount = (b['violation_count'] as int?) ?? 0;
          return bCount.compareTo(aCount);
        });
      final normal = sessions.where((s) => s['is_flagged'] != true).toList()
        ..sort((a, b) {
          final aTime = a['start_time']?.toString() ?? '';
          final bTime = b['start_time']?.toString() ?? '';
          return aTime.compareTo(bTime);
        });
      return [...flagged, ...normal];
    }
  }

  // ─── Provider ─────────────────────────────────────────────────

  final adminExamMonitorProvider = StateNotifierProvider.autoDispose
      .family<AdminExamMonitorNotifier, AdminExamMonitorState, String>(
    (ref, examId) => AdminExamMonitorNotifier(ref, examId),
  );
  ```

- [ ] **Step 4: Jalankan test — harus PASS**

  ```bash
  flutter test test/admin_exam_monitor_sort_test.dart
  ```

  Expected: 2 tests passed.

- [ ] **Step 5: Commit**

  ```bash
  git add lib/screens/admin/exam_monitor/exam_monitor_notifier.dart test/admin_exam_monitor_sort_test.dart
  git commit -m "feat(admin): tambah AdminExamMonitorNotifier + adminExamMonitorProvider"
  ```

---

## Task 6: Create AdminExamMonitorScreen

**Files:**
- Create: `lib/screens/admin/exam_monitor/exam_monitor_screen.dart`

Screen ini menggunakan `adminExamMonitorProvider`, mengambil `ActiveSessionCard`, `CompletedSessionCard` (yang sudah StatelessWidget setelah Task 4), dan meneruskan `onTerminate` callback ke `ActiveSessionCard`.

- [ ] **Step 1: Buat direktori (jika belum ada)**

  ```bash
  ls lib/screens/admin/exam_monitor/ 2>/dev/null || echo "Direktori belum ada"
  ```

  Direktori dibuat otomatis saat file dibuat.

- [ ] **Step 2: Buat `lib/screens/admin/exam_monitor/exam_monitor_screen.dart`**

  ```dart
  // ══════════════════════════════════════════════════════════════
  // FILE   : exam_monitor_screen.dart  (admin)
  // Fungsi : Halaman monitoring ujian live untuk Admin
  //          TabBar 3 tab: Aktif / Selesai / Semua
  // Provider: adminExamMonitorProvider(examId)
  // Reuse  : ActiveSessionCard + CompletedSessionCard dari teacher
  //          (onTerminate callback diteruskan ke admin notifier)
  // ══════════════════════════════════════════════════════════════

  import 'package:flutter/material.dart';
  import 'package:flutter_riverpod/flutter_riverpod.dart';
  import 'package:go_router/go_router.dart';
  import '../../../theme/app_theme.dart';
  import '../../../widgets/responsive_layout_wrapper.dart';
  import '../../teacher/exam_monitor/sections/empty_state_widget.dart';
  import '../../teacher/exam_monitor/sections/session_cards/active_session_card.dart';
  import '../../teacher/exam_monitor/sections/session_cards/completed_session_card.dart';
  import 'exam_monitor_notifier.dart';

  class AdminExamMonitorScreen extends ConsumerStatefulWidget {
    final String examId;
    const AdminExamMonitorScreen({super.key, required this.examId});

    @override
    ConsumerState<AdminExamMonitorScreen> createState() =>
        _AdminExamMonitorScreenState();
  }

  class _AdminExamMonitorScreenState
      extends ConsumerState<AdminExamMonitorScreen>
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
      final state = ref.watch(adminExamMonitorProvider(widget.examId));

      if (state.isLoading && state.exam == null) {
        return const Scaffold(
            body: Center(child: CircularProgressIndicator()));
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
            title: const Text('Monitor Ujian'),
            backgroundColor: AppTheme.primaryBlue,
            foregroundColor: AppTheme.pureWhite,
            leading: MediaQuery.sizeOf(context).width < 768
                ? IconButton(
                    onPressed: _handleBack,
                    icon: const Icon(Icons.arrow_back),
                    tooltip: 'Kembali',
                  )
                : null,
            actions: [
              IconButton(
                onPressed: () =>
                    context.go('/admin/exams/${widget.examId}'),
                icon: const Icon(Icons.info_outline),
                tooltip: 'Lihat Detail',
              ),
              if (MediaQuery.sizeOf(context).width < 768)
                IconButton(
                  onPressed: () => ref
                      .read(adminExamMonitorProvider(widget.examId).notifier)
                      .loadExamData(),
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh',
                ),
            ],
            bottom: TabBar(
              controller: _tabController,
              labelColor: AppTheme.pureWhite,
              unselectedLabelColor:
                  AppTheme.navyDarkGray.withValues(alpha: 0.6),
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
              _buildExamHeader(context, state),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildActiveTab(context, state),
                    _buildCompletedTab(context, state),
                    _buildAllTab(context, state),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

      return ResponsiveLayoutWrapper(mobileChild: layout, webChild: layout);
    }

    // ─── Exam Header ──────────────────────────────────────────────

    Widget _buildExamHeader(
        BuildContext context, AdminExamMonitorState state) {
      if (state.exam == null) return const SizedBox.shrink();
      final exam = state.exam!;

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
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${exam['subjects']?['name'] ?? 'N/A'} — ${exam['classes']?['name'] ?? 'N/A'}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: exam['status'] == 'Active'
                        ? AppTheme.materialGreen
                        : AppTheme.grey500,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    exam['status'] ?? '',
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
                _buildStatCard(context, 'Total', '${state.allSessions.length}',
                    Icons.people_outline),
                const SizedBox(width: AppTheme.spacingMd),
                _buildStatCard(
                    context,
                    'Aktif',
                    '${state.activeSessions.length}',
                    Icons.live_help,
                    AppTheme.materialOrange),
                const SizedBox(width: AppTheme.spacingMd),
                _buildStatCard(
                    context,
                    'Selesai',
                    '${state.completedSessions.length}',
                    Icons.check_circle,
                    AppTheme.materialGreen),
              ],
            ),
          ],
        ),
      );
    }

    Widget _buildStatCard(
        BuildContext context, String label, String value, IconData icon,
        [Color? color]) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            border: Border.all(
              color: (color ?? Theme.of(context).colorScheme.primary)
                  .withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            children: [
              Icon(icon,
                  color: color ?? Theme.of(context).colorScheme.primary,
                  size: 24),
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
                      color:
                          Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    // ─── Tab Aktif ────────────────────────────────────────────────

    Widget _buildActiveTab(
        BuildContext context, AdminExamMonitorState state) {
      if (state.activeSessions.isEmpty) {
        return const EmptyStateWidget(
            message: 'Tidak ada siswa yang sedang mengerjakan ujian');
      }
      final notifier =
          ref.read(adminExamMonitorProvider(widget.examId).notifier);
      return ListView.builder(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        itemCount: state.activeSessions.length,
        itemBuilder: (_, index) => ActiveSessionCard(
          examId: widget.examId,
          session: state.activeSessions[index],
          onTerminate: notifier.terminateStudentSession,
        ),
      );
    }

    // ─── Tab Selesai ──────────────────────────────────────────────

    Widget _buildCompletedTab(
        BuildContext context, AdminExamMonitorState state) {
      if (state.completedSessions.isEmpty) {
        return const EmptyStateWidget(
            message: 'Belum ada siswa yang selesai mengerjakan');
      }
      return ListView.builder(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        itemCount: state.completedSessions.length,
        itemBuilder: (_, index) => CompletedSessionCard(
          examId: widget.examId,
          session: state.completedSessions[index],
        ),
      );
    }

    // ─── Tab Semua ────────────────────────────────────────────────

    Widget _buildAllTab(BuildContext context, AdminExamMonitorState state) {
      if (state.allSessions.isEmpty) {
        return const EmptyStateWidget(message: 'Belum ada sesi ujian');
      }
      final activeIds =
          state.activeSessions.map((s) => s['id']).toSet();
      final notifier =
          ref.read(adminExamMonitorProvider(widget.examId).notifier);
      return ListView.builder(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        itemCount: state.allSessions.length,
        itemBuilder: (_, index) {
          final session = state.allSessions[index];
          if (activeIds.contains(session['id'])) {
            return ActiveSessionCard(
              examId: widget.examId,
              session: session,
              onTerminate: notifier.terminateStudentSession,
            );
          }
          return CompletedSessionCard(
              examId: widget.examId, session: session);
        },
      );
    }

    // ─── Error State ──────────────────────────────────────────────

    Widget _buildErrorState(BuildContext context, String message) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline,
                size: 64, color: Theme.of(context).colorScheme.error),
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
              onPressed: () => ref
                  .read(adminExamMonitorProvider(widget.examId).notifier)
                  .loadExamData(),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    void _handleBack() => context.go('/admin/exams/${widget.examId}');
  }
  ```

- [ ] **Step 3: Verifikasi build kompilasi**

  ```bash
  flutter analyze lib/screens/admin/exam_monitor/
  ```

  Expected: no issues.

- [ ] **Step 4: Commit**

  ```bash
  git add lib/screens/admin/exam_monitor/exam_monitor_screen.dart
  git commit -m "feat(admin): tambah AdminExamMonitorScreen dengan TabBar 3 tab"
  ```

---

## Task 7: Add "Pantau Live" button ke AdminExamDetailScreen

**Files:**
- Modify: `lib/screens/admin/exam_detail/exam_detail_screen.dart`

- [ ] **Step 1: Tambah import `AdminExamDetailState`**

  Pastikan `exam_detail_notifier.dart` sudah diimport (sudah ada). Perlu diketahui state yang dipakai adalah `adminExamDetailProvider(examId)`.

  Baca file `lib/screens/admin/exam_detail/exam_detail_notifier.dart` untuk tahu nama class state-nya.

- [ ] **Step 2: Tambah IconButton "Pantau Live" di AppBar**

  Di `AdminExamDetailScreen.build()`, dalam `actions` list di AppBar, tambah **sebelum** `IconButton(Icons.edit, ...)`:

  ```dart
  if (state.exam?['status'] == 'Active')
    IconButton(
      onPressed: () => context.go('/admin/exams/$examId/monitor'),
      icon: const Icon(Icons.monitor),
      tooltip: 'Pantau Live',
    ),
  ```

  `state` di sini adalah hasil `ref.watch(adminExamDetailProvider(examId))`. File yang ada sudah melakukan `final state = ref.watch(adminExamDetailProvider(examId));` di dalam `build()`.

- [ ] **Step 3: Verifikasi build kompilasi**

  ```bash
  flutter analyze lib/screens/admin/exam_detail/exam_detail_screen.dart
  ```

  Expected: no issues.

- [ ] **Step 4: Commit**

  ```bash
  git add lib/screens/admin/exam_detail/exam_detail_screen.dart
  git commit -m "feat(admin): tambah tombol Pantau Live di AppBar exam detail"
  ```

---

## Task 8: Add route `/admin/exams/:examId/monitor` ke app_router.dart

**Files:**
- Modify: `lib/app_router.dart:324-345`

- [ ] **Step 1: Tambah import `AdminExamMonitorScreen`**

  Di `lib/app_router.dart`, tambah import setelah baris import admin exam detail:

  ```dart
  import 'screens/admin/exam_monitor/exam_monitor_screen.dart';
  ```

- [ ] **Step 2: Tambah GoRoute di dalam blok admin exams routes**

  Di `app_router.dart`, cari blok:

  ```dart
  GoRoute(
    path: 'exams',
    name: 'admin_exams',
    builder: (context, state) => const AdminExamsScreen(),
    routes: [
      GoRoute(
        path: ':examId',
        ...
      ),
      GoRoute(
        path: ':examId/edit',
        ...
      ),
    ],
  ),
  ```

  Tambahkan GoRoute baru sebagai sibling dari `:examId/edit` di dalam `routes`:

  ```dart
  GoRoute(
    path: ':examId/monitor',
    name: 'admin_exam_monitor',
    builder: (context, state) {
      final examId = state.pathParameters['examId']!;
      return AdminExamMonitorScreen(examId: examId);
    },
  ),
  ```

- [ ] **Step 3: Verifikasi build**

  ```bash
  flutter analyze lib/app_router.dart
  ```

  Expected: no issues.

- [ ] **Step 4: Jalankan semua test untuk memastikan tidak ada regresi**

  ```bash
  flutter test
  ```

  Expected: semua test pass (minimal: `exam_monitor_sort_test.dart` + `admin_exam_monitor_sort_test.dart`).

- [ ] **Step 5: Commit**

  ```bash
  git add lib/app_router.dart
  git commit -m "feat(admin): tambah route /admin/exams/:examId/monitor"
  ```

---

## Ringkasan Perubahan

| File | Aksi |
|---|---|
| `lib/services/admin/admin_exam_detail_service.dart` | Modify — tambah kolom Guard Mode |
| `lib/screens/admin/exam_edit/exam_edit_notifier.dart` | Modify — guardMode field + toggleGuardMode |
| `lib/screens/admin/exam_edit/sections/settings_section.dart` | Modify — SwitchListTile Guard Mode |
| `lib/screens/admin/exam_detail/exam_detail_screen.dart` | Modify — tombol Pantau Live |
| `lib/screens/teacher/exam_monitor/sections/session_cards/active_session_card.dart` | Modify — inline utils, optional onTerminate |
| `lib/screens/teacher/exam_monitor/sections/session_cards/completed_session_card.dart` | Modify — inline formatDateTime |
| `lib/screens/teacher/exam_monitor/sections/session_cards/terminate_session_dialog.dart` | Modify — optional onConfirm |
| `lib/app_router.dart` | Modify — tambah route monitor admin |
| `lib/screens/admin/exam_monitor/exam_monitor_notifier.dart` | **Create** |
| `lib/screens/admin/exam_monitor/exam_monitor_screen.dart` | **Create** |
| `test/admin_exam_monitor_sort_test.dart` | **Create** |
