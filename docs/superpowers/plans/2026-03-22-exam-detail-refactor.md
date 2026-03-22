# TeacherExamDetailScreen Refactor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor `lib/screens/teacher/exam_detail_screen.dart` (823 baris) menjadi folder `lib/screens/teacher/exam_detail/` dengan notifier, screen, dan 3 section widget sesuai blueprint.

**Architecture:** State dan business logic dipindahkan ke `ExamDetailNotifier` (StateNotifier + autoDispose.family). Screen menjadi `ConsumerWidget` murni. Tiga section (`ExamInfoSection`, `QuestionsSection`, `SessionsSection`) masing-masing akses state via `ref.watch(examDetailProvider(examId))`.

**Tech Stack:** Flutter, Riverpod (StateNotifier + autoDispose.family), Supabase, go_router

**Spec:** `docs/superpowers/specs/2026-03-22-exam-detail-refactor-design.md`

---

## File Map

| Aksi | Path |
|------|------|
| Create | `lib/screens/teacher/exam_detail/exam_detail_notifier.dart` |
| Create | `lib/screens/teacher/exam_detail/sections/exam_info_section.dart` |
| Create | `lib/screens/teacher/exam_detail/sections/sessions_section.dart` |
| Create | `lib/screens/teacher/exam_detail/sections/questions_section.dart` |
| Create | `lib/screens/teacher/exam_detail/exam_detail_screen.dart` |
| Modify | `lib/app_router.dart` (ganti import line 21) |
| Create | `docs/Fitur/Teacher/exam_detail_refactor_design.md` |
| Delete | `lib/screens/teacher/exam_detail_screen.dart` |

---

## Task 1: Buat Folder & Notifier

**Files:**
- Create: `lib/screens/teacher/exam_detail/exam_detail_notifier.dart`

- [ ] **Step 1: Buat folder struktur**

```bash
mkdir -p lib/screens/teacher/exam_detail/sections
```

- [ ] **Step 2: Tulis `exam_detail_notifier.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_detail_notifier.dart
// Fungsi : State management dan business logic untuk Detail Ujian
// Provider: examDetailProvider (autoDispose.family<..., String>)
// State  : ExamDetailState
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../providers/notification_provider.dart';

// ─── State ───────────────────────────────────────────────────

class ExamDetailState {
  final Map<String, dynamic>? exam;
  final List<Map<String, dynamic>> questions;
  final List<Map<String, dynamic>> mcQuestions;
  final List<Map<String, dynamic>> essayQuestions;
  final List<Map<String, dynamic>> examSessions;
  final bool mcSectionExpanded;
  final bool essaySectionExpanded;
  final bool isLoading;
  final String? errorMessage;

  const ExamDetailState({
    this.exam,
    this.questions = const [],
    this.mcQuestions = const [],
    this.essayQuestions = const [],
    this.examSessions = const [],
    this.mcSectionExpanded = true,
    this.essaySectionExpanded = true,
    this.isLoading = false,
    this.errorMessage,
  });

  ExamDetailState copyWith({
    Map<String, dynamic>? exam,
    List<Map<String, dynamic>>? questions,
    List<Map<String, dynamic>>? mcQuestions,
    List<Map<String, dynamic>>? essayQuestions,
    List<Map<String, dynamic>>? examSessions,
    bool? mcSectionExpanded,
    bool? essaySectionExpanded,
    bool? isLoading,
    String? errorMessage,
  }) {
    return ExamDetailState(
      exam: exam ?? this.exam,
      questions: questions ?? this.questions,
      mcQuestions: mcQuestions ?? this.mcQuestions,
      essayQuestions: essayQuestions ?? this.essayQuestions,
      examSessions: examSessions ?? this.examSessions,
      mcSectionExpanded: mcSectionExpanded ?? this.mcSectionExpanded,
      essaySectionExpanded: essaySectionExpanded ?? this.essaySectionExpanded,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // null → clear error (intentional)
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────

class ExamDetailNotifier extends StateNotifier<ExamDetailState> {
  final Ref _ref;
  final String _examId;
  static final _supabase = Supabase.instance.client;

  ExamDetailNotifier(this._ref, this._examId) : super(const ExamDetailState()) {
    loadExamDetails();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat data exam, questions, dan sessions dari Supabase
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadExamDetails() async {
    debugPrint('=== [ExamDetail] loadExamDetails() dipanggil ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      debugPrint('[ExamDetail] Fetching exam data...');
      final examResponse = await _supabase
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
            created_at,
            subjects(name),
            classes(name, grade_level),
            exam_types(name, duration_minutes)
          ''')
          .eq('id', _examId)
          .single();
      debugPrint('[ExamDetail] Exam loaded: ${examResponse['title']}');

      debugPrint('[ExamDetail] Fetching questions...');
      final questionsResponse = await _supabase
          .from('questions')
          .select('''
            id,
            question_text,
            question_type,
            points,
            question_number,
            options(id, option_text, is_correct)
          ''')
          .eq('exam_id', _examId)
          .order('question_number');
      debugPrint('[ExamDetail] Questions loaded: ${questionsResponse.length}');

      debugPrint('[ExamDetail] Fetching sessions...');
      final sessionsResponse = await _supabase
          .from('student_exam_sessions')
          .select('''
            id,
            student_id,
            start_time,
            end_time,
            status,
            remaining_time,
            score,
            users!inner(full_name)
          ''')
          .eq('exam_id', _examId)
          .order('start_time', ascending: false);
      debugPrint('[ExamDetail] Sessions loaded: ${sessionsResponse.length}');

      final mcQuestions = <Map<String, dynamic>>[];
      final essayQuestions = <Map<String, dynamic>>[];
      for (final q in questionsResponse) {
        if (q['question_type'] == 'Essay') {
          essayQuestions.add(q);
        } else {
          mcQuestions.add(q);
        }
      }

      state = state.copyWith(
        exam: examResponse,
        questions: List<Map<String, dynamic>>.from(questionsResponse),
        mcQuestions: List<Map<String, dynamic>>.from(mcQuestions),
        essayQuestions: List<Map<String, dynamic>>.from(essayQuestions),
        examSessions: List<Map<String, dynamic>>.from(sessionsResponse),
        isLoading: false,
      );
      debugPrint('=== [ExamDetail] loadExamDetails() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[ExamDetail] ERROR loadExamDetails: $e');
      debugPrint('[ExamDetail] StackTrace: $stackTrace');
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  // ========= GROUP: Aksi =========

  // Refresh data — delegate ke loadExamDetails
  // Dipanggil oleh: exam_detail_screen.dart → RefreshIndicator.onRefresh
  Future<void> refresh() => loadExamDetails();

  // Toggle expand/collapse MC section
  // Dipanggil oleh: questions_section.dart → InkWell.onTap
  void toggleMcSection() {
    state = state.copyWith(mcSectionExpanded: !state.mcSectionExpanded);
  }

  // Toggle expand/collapse Essay section
  // Dipanggil oleh: questions_section.dart → InkWell.onTap
  void toggleEssaySection() {
    state = state.copyWith(essaySectionExpanded: !state.essaySectionExpanded);
  }

  // Hapus ujian dari Supabase
  // Dipanggil oleh: exam_detail_screen.dart → _handleDelete() (setelah konfirmasi)
  // Return: true jika berhasil, false jika gagal
  Future<bool> deleteExam() async {
    debugPrint('=== [ExamDetail] deleteExam() dipanggil ===');
    try {
      await _supabase.from('exams').delete().eq('id', _examId);
      debugPrint('=== [ExamDetail] deleteExam() SELESAI ===');
      _ref.read(notificationProvider.notifier).showSuccess('Ujian berhasil dihapus');
      return true;
    } catch (e, stackTrace) {
      debugPrint('[ExamDetail] ERROR deleteExam: $e');
      debugPrint('[ExamDetail] StackTrace: $stackTrace');
      _ref.read(notificationProvider.notifier).showError('Gagal menghapus ujian: $e');
      return false;
    }
  }

  // ========= GROUP: Helpers =========

  // Format tanggal untuk tampilan — hasilkan string 'dd/MM/yyyy HH:mm WIB'
  // Dipanggil oleh: exam_info_section.dart (convertToWib: true, default)
  //                 sessions_section.dart (convertToWib: false)
  String formatDateTime(String? dateTimeStr, {bool convertToWib = true}) {
    if (dateTimeStr == null) return 'N/A';
    final dateTime = DateTime.parse(dateTimeStr);
    final displayTime = convertToWib ? _convertUtcToWib(dateTime) : dateTime;
    return '${displayTime.day.toString().padLeft(2, '0')}/'
        '${displayTime.month.toString().padLeft(2, '0')}/'
        '${displayTime.year} '
        '${displayTime.hour.toString().padLeft(2, '0')}:'
        '${displayTime.minute.toString().padLeft(2, '0')} WIB';
  }

  // Konversi UTC ke WIB (UTC+7)
  DateTime _convertUtcToWib(DateTime utcDateTime) {
    return utcDateTime.add(const Duration(hours: 7));
  }
}

// ─── Provider ─────────────────────────────────────────────────

final examDetailProvider = StateNotifierProvider.autoDispose
    .family<ExamDetailNotifier, ExamDetailState, String>(
  (ref, examId) => ExamDetailNotifier(ref, examId),
);
```

- [ ] **Step 3: Verifikasi dengan dart analyze**

```bash
dart analyze lib/screens/teacher/exam_detail/exam_detail_notifier.dart
```

Expected: `No issues found!`

- [ ] **Step 4: Commit**

```bash
git add lib/screens/teacher/exam_detail/exam_detail_notifier.dart
git commit -m "feat: tambah ExamDetailNotifier + ExamDetailState (Fase 1)"
```

---

## Task 2: Buat `exam_info_section.dart`

**Files:**
- Create: `lib/screens/teacher/exam_detail/sections/exam_info_section.dart`

- [ ] **Step 1: Tulis file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_info_section.dart
// SECTION: Informasi Ujian
// Fungsi : Menampilkan detail ujian (judul, status badge, info grid)
// State  : ExamDetailState via examDetailProvider(examId)
// Methods: formatDateTime()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_detail_notifier.dart';

class ExamInfoSection extends ConsumerWidget {
  final String examId;
  const ExamInfoSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examDetailProvider(examId));
    final notifier = ref.read(examDetailProvider(examId).notifier);

    // Guard: state.exam bisa null saat autoDispose cycling atau rebuild race
    if (state.exam == null) return const SizedBox.shrink();
    final exam = state.exam!;

    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    exam['title'] ?? 'Tanpa Judul',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _buildStatusBadge(context, exam['status'] ?? 'Draft'),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            if (exam['description'] != null &&
                exam['description'].toString().isNotEmpty)
              Text(
                exam['description'],
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: AppTheme.spacingMd),
            _buildInfoGrid(context, exam, state, notifier),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context, String status) {
    final color = _getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        _getExamStatus(status),
        style: TextStyle(color: color, fontWeight: FontWeight.w500),
      ),
    );
  }

  Widget _buildInfoGrid(
    BuildContext context,
    Map<String, dynamic> exam,
    ExamDetailState state,
    ExamDetailNotifier notifier,
  ) {
    return Column(
      children: [
        _buildInfoRow(context, Icons.book_outlined, 'Mata Pelajaran',
            exam['subjects']?['name'] ?? 'N/A'),
        _buildInfoRow(
          context,
          Icons.people_outline,
          'Kelas',
          '${exam['classes']?['name'] ?? 'N/A'} (Kelas ${exam['classes']?['grade_level'] ?? 'N/A'})',
        ),
        _buildInfoRow(context, Icons.category_outlined, 'Tipe Ujian',
            exam['exam_types']?['name'] ?? 'N/A'),
        _buildInfoRow(context, Icons.timer_outlined, 'Durasi',
            '${exam['exam_types']?['duration_minutes'] ?? 60} menit'),
        _buildInfoRow(context, Icons.schedule_outlined, 'Waktu Mulai',
            notifier.formatDateTime(exam['start_time'])),
        _buildInfoRow(context, Icons.event_available_outlined, 'Waktu Selesai',
            notifier.formatDateTime(exam['end_time'])),
        _buildInfoRow(context, Icons.help_outline, 'Jumlah Soal',
            '${state.questions.length} soal'),
        _buildInfoRow(context, Icons.person_outline, 'Peserta',
            '${state.examSessions.length} siswa'),
        _buildInfoRow(context, Icons.shuffle, 'Acak Soal',
            exam['randomize_questions'] == true ? 'Ya' : 'Tidak'),
        _buildInfoRow(
          context,
          Icons.visibility_outlined,
          'Tampilkan Hasil',
          exam['show_results_immediately'] == true ? 'Langsung' : 'Setelah Selesai',
        ),
      ],
    );
  }

  Widget _buildInfoRow(
      BuildContext context, IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getExamStatus(String status) {
    switch (status) {
      case 'Active': return 'Aktif';
      case 'Draft': return 'Draft';
      case 'Completed': return 'Selesai';
      case 'Scheduled': return 'Terjadwal';
      default: return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Active': return AppTheme.materialGreen;
      case 'Draft': return AppTheme.grey500;
      case 'Completed': return AppTheme.materialBlue;
      case 'Scheduled': return AppTheme.materialOrange;
      default: return AppTheme.grey500;
    }
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/teacher/exam_detail/sections/exam_info_section.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_detail/sections/exam_info_section.dart
git commit -m "feat: tambah ExamInfoSection (Fase 2)"
```

---

## Task 3: Buat `sessions_section.dart`

**Files:**
- Create: `lib/screens/teacher/exam_detail/sections/sessions_section.dart`

- [ ] **Step 1: Tulis file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : sessions_section.dart
// SECTION: Sesi Ujian
// Fungsi : Menampilkan daftar sesi ujian siswa dengan status & skor
// State  : ExamDetailState via examDetailProvider(examId)
// Methods: formatDateTime()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_detail_notifier.dart';

class SessionsSection extends ConsumerWidget {
  final String examId;
  const SessionsSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examDetailProvider(examId));
    final notifier = ref.read(examDetailProvider(examId).notifier);

    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.people_outline,
                    color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Sesi Ujian (${state.examSessions.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            if (state.examSessions.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('Belum ada siswa yang mengerjakan ujian ini'),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: state.examSessions.length,
                itemBuilder: (context, index) =>
                    _buildSessionItem(context, state.examSessions[index], notifier),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionItem(
    BuildContext context,
    Map<String, dynamic> session,
    ExamDetailNotifier notifier,
  ) {
    final studentName = session['users']?['full_name'] ?? 'Siswa Tidak Diketahui';
    final status = _getSessionStatus(session['status'] ?? 'not_started');
    final statusColor = _getSessionStatusColor(session['status'] ?? 'not_started');
    final score = session['score'];

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingSm),
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor:
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
          child: Text(
            studentName.isNotEmpty ? studentName[0].toUpperCase() : 'S',
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        title: Text(studentName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mulai: ${notifier.formatDateTime(session['start_time'], convertToWib: false)}'),
            if (session['end_time'] != null)
              Text('Selesai: ${notifier.formatDateTime(session['end_time'], convertToWib: false)}'),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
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
            if (score != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Skor: $score',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: (score as num) >= 70
                        ? AppTheme.materialGreen
                        : AppTheme.materialOrange,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _getSessionStatus(String status) {
    switch (status) {
      case 'in_progress': return 'Sedang Berlangsung';
      case 'completed': return 'Selesai';
      case 'not_started': return 'Belum Dimulai';
      case 'expired': return 'Kadaluarsa';
      default: return status;
    }
  }

  Color _getSessionStatusColor(String status) {
    switch (status) {
      case 'in_progress': return AppTheme.materialOrange;
      case 'completed': return AppTheme.materialGreen;
      case 'not_started': return AppTheme.materialBlue;
      case 'expired': return AppTheme.materialRed;
      default: return AppTheme.grey500;
    }
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/teacher/exam_detail/sections/sessions_section.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_detail/sections/sessions_section.dart
git commit -m "feat: tambah SessionsSection (Fase 2)"
```

---

## Task 4: Buat `questions_section.dart`

**Files:**
- Create: `lib/screens/teacher/exam_detail/sections/questions_section.dart`

- [ ] **Step 1: Tulis file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : questions_section.dart
// SECTION: Soal Ujian
// Fungsi : Menampilkan soal MC dan Essay dalam section collapsible
// State  : ExamDetailState via examDetailProvider(examId)
// Methods: toggleMcSection(), toggleEssaySection()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_detail_notifier.dart';

class QuestionsSection extends ConsumerWidget {
  final String examId;
  const QuestionsSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examDetailProvider(examId));
    final notifier = ref.read(examDetailProvider(examId).notifier);

    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (state.mcQuestions.isNotEmpty) ...[
              _buildSectionHeader(
                context,
                label: 'Soal Pilihan Ganda (${state.mcQuestions.length})',
                icon: Icons.radio_button_checked,
                color: Theme.of(context).colorScheme.primary,
                isExpanded: state.mcSectionExpanded,
                onTap: notifier.toggleMcSection,
              ),
              AnimatedCrossFade(
                firstChild: const SizedBox.shrink(),
                secondChild: Column(
                  children: [
                    const SizedBox(height: AppTheme.spacingSm),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: state.mcQuestions.length,
                      itemBuilder: (context, index) =>
                          _buildQuestionItem(context, state.mcQuestions[index], index + 1),
                    ),
                  ],
                ),
                crossFadeState: state.mcSectionExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 200),
              ),
              const SizedBox(height: AppTheme.spacingLg),
            ],
            if (state.essayQuestions.isNotEmpty) ...[
              _buildSectionHeader(
                context,
                label: 'Soal Essay (${state.essayQuestions.length})',
                icon: Icons.edit_note,
                color: Theme.of(context).colorScheme.secondary,
                isExpanded: state.essaySectionExpanded,
                onTap: notifier.toggleEssaySection,
              ),
              AnimatedCrossFade(
                firstChild: const SizedBox.shrink(),
                secondChild: Column(
                  children: [
                    const SizedBox(height: AppTheme.spacingSm),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: state.essayQuestions.length,
                      itemBuilder: (context, index) =>
                          _buildQuestionItem(context, state.essayQuestions[index], index + 1),
                    ),
                  ],
                ),
                crossFadeState: state.essaySectionExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 200),
              ),
            ],
            if (state.questions.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('Belum ada soal'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color color,
    required bool isExpanded,
    required VoidCallback onTap,
  }) {
    return Row(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Row(
              children: [
                Icon(
                  isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: color,
                ),
                const SizedBox(width: 8),
                Icon(icon, color: color),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionItem(
    BuildContext context,
    Map<String, dynamic> question,
    int questionNumber,
  ) {
    final options = question['options'] as List? ?? [];
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingSm),
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      '$questionNumber',
                      style: const TextStyle(
                        color: AppTheme.pureWhite,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    question['question_text'] ?? 'Tanpa pertanyaan',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  '${question['points'] ?? 1} poin',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingSm),
            ...options.map<Widget>((option) {
              final isCorrect = option['is_correct'] == true;
              return Padding(
                padding: const EdgeInsets.only(left: 40, top: 4),
                child: Row(
                  children: [
                    Icon(
                      isCorrect ? Icons.check_circle : Icons.radio_button_unchecked,
                      size: 16,
                      color: isCorrect ? AppTheme.materialGreen : AppTheme.grey500,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        option['option_text'] ?? 'Tanpa opsi',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: isCorrect ? AppTheme.materialGreen : null,
                          fontWeight: isCorrect ? FontWeight.w500 : null,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/teacher/exam_detail/sections/questions_section.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_detail/sections/questions_section.dart
git commit -m "feat: tambah QuestionsSection (Fase 2)"
```

---

## Task 5: Buat Screen Baru

**Files:**
- Create: `lib/screens/teacher/exam_detail/exam_detail_screen.dart`

- [ ] **Step 1: Tulis file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_detail_screen.dart
// Fungsi : Entry point halaman Detail Ujian
//          Hanya berisi Scaffold, AppBar, dan susunan section
// Provider: examDetailProvider(examId)
// Note   : ConsumerWidget — tidak ada form atau local mutable state
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'exam_detail_notifier.dart';
import 'sections/exam_info_section.dart';
import 'sections/questions_section.dart';
import 'sections/sessions_section.dart';

class TeacherExamDetailScreen extends ConsumerWidget {
  final String examId;
  const TeacherExamDetailScreen({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examDetailProvider(examId));

    final layout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail Ujian'),
        leading: MediaQuery.of(context).size.width < 768
            ? IconButton(
                onPressed: () => _handleBack(context),
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Kembali',
              )
            : null,
        actions: [
          IconButton(
            onPressed: () => context.push('/teacher/exams/$examId/edit'),
            icon: const Icon(Icons.edit),
            tooltip: 'Edit Ujian',
          ),
          IconButton(
            onPressed: () => context.go('/teacher/exams/$examId/monitor'),
            icon: const Icon(Icons.visibility),
            tooltip: 'Monitor Ujian',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'delete') _handleDelete(context, ref);
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, color: AppTheme.materialRed),
                    SizedBox(width: 8),
                    Text('Hapus Ujian'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _buildBody(context, ref, state),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack(context);
      },
      child: ResponsiveLayoutWrapper(
        mobileChild: layout,
        webChild: layout,
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, ExamDetailState state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return _buildErrorState(context, ref, state.errorMessage!);
    }

    if (state.exam == null) {
      return const Center(child: Text('Data ujian tidak ditemukan'));
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(examDetailProvider(examId).notifier).refresh(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExamInfoSection(examId: examId),
            const SizedBox(height: AppTheme.spacingLg),
            QuestionsSection(examId: examId),
            const SizedBox(height: AppTheme.spacingLg),
            SessionsSection(examId: examId),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, WidgetRef ref, String message) {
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
            onPressed: () => ref.read(examDetailProvider(examId).notifier).refresh(),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  // Kembali ke halaman sebelumnya di stack
  // Screen read-only — tidak ada unsaved data, tidak perlu konfirmasi
  void _handleBack(BuildContext context) {
    context.pop();
  }

  // Tampilkan dialog konfirmasi hapus, lalu panggil notifier.deleteExam()
  // Navigasi ke /teacher/exams ditangani di sini (bukan di notifier)
  // karena context.go() harus dipanggil dari widget, bukan notifier
  Future<void> _handleDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Ujian'),
        content: const Text(
          'Apakah Anda yakin ingin menghapus ujian ini? Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.materialRed,
              foregroundColor: AppTheme.pureWhite,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final success = await ref.read(examDetailProvider(examId).notifier).deleteExam();
      if (success && context.mounted) {
        context.go('/teacher/exams');
      }
    }
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/teacher/exam_detail/exam_detail_screen.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_detail/exam_detail_screen.dart
git commit -m "feat: tambah TeacherExamDetailScreen baru (folder exam_detail/) (Fase 3)"
```

---

## Task 6: Update Router & Test Manual

**Files:**
- Modify: `lib/app_router.dart` (baris 21)

- [ ] **Step 1: Update import di `app_router.dart`**

Ganti:
```dart
import 'screens/teacher/exam_detail_screen.dart';
```
Menjadi:
```dart
import 'screens/teacher/exam_detail/exam_detail_screen.dart';
```

> Nama class `TeacherExamDetailScreen` tidak berubah, hanya path import yang berubah.

- [ ] **Step 2: Verifikasi seluruh project**

```bash
dart analyze
```

Expected: `No issues found!` (atau tidak ada error/warning baru)

- [ ] **Step 3: Test manual checklist**

Hot restart app, buka halaman Detail Ujian, verifikasi:

```
□ Halaman bisa dibuka dari list ujian
□ Data exam termuat (judul, status, info grid)
□ Soal MC dan Essay tampil, expand/collapse berfungsi
□ Daftar sesi siswa tampil (atau empty state jika kosong)
□ Tombol Edit → menuju halaman edit
□ Tombol Monitor → menuju halaman monitor
□ Pull-to-refresh berfungsi (data dimuat ulang)
□ Hapus ujian → dialog konfirmasi muncul → setelah konfirm, navigasi ke /teacher/exams
□ Tombol back (mobile) → kembali ke halaman sebelumnya
□ Error state → tombol "Coba Lagi" berfungsi
```

- [ ] **Step 4: Commit**

```bash
git add lib/app_router.dart
git commit -m "feat: update router ke TeacherExamDetailScreen folder baru (Fase 4)"
```

---

## Task 7: Dokumentasi, Cleanup & Final Commit

**Files:**
- Create: `docs/Fitur/Teacher/exam_detail_refactor_design.md`
- Delete: `lib/screens/teacher/exam_detail_screen.dart`

- [ ] **Step 1: Tulis dokumentasi fitur**

Buat `docs/Fitur/Teacher/exam_detail_refactor_design.md`:

```markdown
# Refactor: TeacherExamDetailScreen

**Tanggal:** 2026-03-22
**Screen lama:** `lib/screens/teacher/exam_detail_screen.dart` (823 baris, dihapus)
**Screen baru:** `lib/screens/teacher/exam_detail/` (folder)

## Struktur Baru

```
lib/screens/teacher/exam_detail/
├── exam_detail_screen.dart       # ConsumerWidget, ~150 baris
├── exam_detail_notifier.dart     # StateNotifier + autoDispose.family, ~180 baris
└── sections/
    ├── exam_info_section.dart    # Info ujian + status badge + info grid
    ├── questions_section.dart    # Soal MC & Essay (collapsible)
    └── sessions_section.dart     # Sesi siswa + status + skor
```

## Perubahan Penting

- Provider menggunakan `autoDispose.family<..., String>` — examId dioper sebagai parameter
- Field `score` ditambahkan ke SELECT `student_exam_sessions` (tidak ada di versi lama)
- `deleteExam()` mengembalikan `bool` — navigasi ditangani di screen setelah dapat result
- Back navigation: dari `context.go('/teacher/exams')` → `context.pop()` (lebih konvensional)
- Expand/collapse state soal dipindahkan ke Notifier (dari local StatefulWidget state)
```

- [ ] **Step 2: Hapus file lama**

Pastikan tidak ada import yang masih menunjuk ke file lama:

```bash
dart analyze
```

Lalu hapus:

```bash
rm lib/screens/teacher/exam_detail_screen.dart
```

- [ ] **Step 3: Verifikasi final**

```bash
dart analyze
```

Expected: `No issues found!`

- [ ] **Step 4: Final commit**

```bash
git add docs/Fitur/Teacher/exam_detail_refactor_design.md
git rm lib/screens/teacher/exam_detail_screen.dart
git commit -m "feat: selesai refactor TeacherExamDetailScreen ke folder exam_detail/ (Fase 5)"
```
