# Exam Edit Screen Refactor — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Memecah `lib/screens/teacher/exam_edit_screen.dart` (±1.719 baris) menjadi 10 file terstruktur di dalam folder `lib/screens/teacher/exam_edit/` tanpa menghilangkan satu pun fitur yang sudah ada.

**Architecture:** Riverpod `StateNotifier.autoDispose.family<ExamEditNotifier, ExamEditState, String>` menampung seluruh state dan logika bisnis. Setiap section UI adalah `ConsumerWidget` yang menerima `examId` sebagai satu-satunya constructor parameter, lalu lookup provider sendiri via `examEditProvider(examId)` — tidak ada prop drilling. Screen baru hanya berisi Scaffold, AppBar, Form, PopScope, dan susunan sections.

**Tech Stack:** Flutter, Riverpod (StateNotifier.family), Supabase, go_router, intl

**Spec:** `docs/superpowers/specs/2026-03-22-exam-edit-refactor-design.md`
**Blueprint:** `docs/superpowers/plans/refactoring-screen-blueprint.md`

---

## File Map

### File Baru (dibuat)
| Path | Tanggung Jawab |
|---|---|
| `lib/screens/teacher/exam_edit/exam_edit_notifier.dart` | ExamEditState + ExamEditNotifier + examEditProvider |
| `lib/screens/teacher/exam_edit/exam_edit_screen.dart` | Scaffold + AppBar + PopScope + Form + susunan sections |
| `lib/screens/teacher/exam_edit/sections/settings_section.dart` | Toggle acak soal & tampilkan hasil |
| `lib/screens/teacher/exam_edit/sections/basic_info_section.dart` | Form judul & deskripsi |
| `lib/screens/teacher/exam_edit/sections/schedule_section.dart` | Date/time picker WIB → UTC |
| `lib/screens/teacher/exam_edit/sections/config_section.dart` | Dropdown mapel, kelas, jenis, tipe, durasi, status |
| `lib/screens/teacher/exam_edit/sections/status_indicator_section.dart` | Panel status ujian saat ini |
| `lib/screens/teacher/exam_edit/sections/questions/question_section.dart` | Orchestrator MC/Essay/Campuran + bobot |
| `lib/screens/teacher/exam_edit/sections/questions/mc_question_dialog.dart` | Dialog tambah & edit soal MC |
| `lib/screens/teacher/exam_edit/sections/questions/essay_question_dialog.dart` | Dialog tambah & edit soal Essay |

### File Dimodifikasi
| Path | Perubahan |
|---|---|
| `lib/app_router.dart` | Ganti import ke `screens/teacher/exam_edit/exam_edit_screen.dart` |

### File Dihapus (di Task terakhir)
| Path |
|---|
| `lib/screens/teacher/exam_edit_screen.dart` |

---

## Task 1: Buat Struktur Folder

**Files:**
- Create: `lib/screens/teacher/exam_edit/sections/questions/` (folder)

- [ ] **Step 1: Buat folder**

```bash
mkdir -p lib/screens/teacher/exam_edit/sections/questions
```

- [ ] **Step 2: Verifikasi struktur**

```bash
ls lib/screens/teacher/exam_edit/sections/questions
```

Expected: folder kosong tanpa error.

- [ ] **Step 3: Verifikasi versi Riverpod (untuk `mounted` guard di Notifier)**

```bash
grep "flutter_riverpod" pubspec.yaml
```

Jika versi `^2.x` atau lebih tinggi → `StateNotifier.mounted` tersedia, aman digunakan.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/teacher/exam_edit/
git commit -m "chore: create exam_edit folder structure for refactor"
```

---

## Task 2: exam_edit_notifier.dart

**Files:**
- Create: `lib/screens/teacher/exam_edit/exam_edit_notifier.dart`

- [ ] **Step 1: Tulis file lengkap**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_edit_notifier.dart
// Fungsi : State management dan business logic untuk halaman Edit Ujian
// Provider: examEditProvider (autoDispose.family<..., String>)
// State  : ExamEditState
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../providers/notification_provider.dart';

// ─── State ───────────────────────────────────────────────────

class ExamEditState {
  // Identitas
  final String examId;

  // Basic Info
  final String title;
  final String description;

  // Konfigurasi
  final String? selectedSubjectId;
  final String? selectedClassId;
  final String? selectedExamTypeId;
  final String examType;       // 'multiple_choice' | 'essay' | 'campuran'
  final String selectedStatus; // 'Draft' | 'Scheduled' | 'Active' | 'Inactive'
  final int duration;          // menit

  // Jadwal (disimpan UTC)
  final DateTime? startTime;
  final DateTime? endTime;

  // Pengaturan
  final bool randomizeQuestions;
  final bool showResultsImmediately;
  final int mcWeight;

  // Soal
  final List<Map<String, dynamic>> mcQuestions;
  final List<Map<String, dynamic>> essayQuestions;

  // Dropdown data dari Supabase
  final List<Map<String, dynamic>> subjects;
  final List<Map<String, dynamic>> classes;
  final List<Map<String, dynamic>> examTypes;

  // UI State
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;

  // Dirty flag
  final bool hasUnsavedData;

  const ExamEditState({
    required this.examId,
    this.title = '',
    this.description = '',
    this.selectedSubjectId,
    this.selectedClassId,
    this.selectedExamTypeId,
    this.examType = 'multiple_choice',
    this.selectedStatus = 'Draft',
    this.duration = 60,
    this.startTime,
    this.endTime,
    this.randomizeQuestions = false,
    this.showResultsImmediately = true,
    this.mcWeight = 50,
    this.mcQuestions = const [],
    this.essayQuestions = const [],
    this.subjects = const [],
    this.classes = const [],
    this.examTypes = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
    this.hasUnsavedData = false,
  });

  ExamEditState copyWith({
    String? title,
    String? description,
    // nullable clearable fields — pakai sentinel
    Object? selectedSubjectId = _keep,
    Object? selectedClassId = _keep,
    Object? selectedExamTypeId = _keep,
    Object? errorMessage = _keep,
    String? examType,
    String? selectedStatus,
    int? duration,
    Object? startTime = _keep,
    Object? endTime = _keep,
    bool? randomizeQuestions,
    bool? showResultsImmediately,
    int? mcWeight,
    List<Map<String, dynamic>>? mcQuestions,
    List<Map<String, dynamic>>? essayQuestions,
    List<Map<String, dynamic>>? subjects,
    List<Map<String, dynamic>>? classes,
    List<Map<String, dynamic>>? examTypes,
    bool? isLoading,
    bool? isSaving,
    bool? hasUnsavedData,
  }) {
    return ExamEditState(
      examId: examId,
      title: title ?? this.title,
      description: description ?? this.description,
      selectedSubjectId: selectedSubjectId == _keep
          ? this.selectedSubjectId
          : selectedSubjectId as String?,
      selectedClassId: selectedClassId == _keep
          ? this.selectedClassId
          : selectedClassId as String?,
      selectedExamTypeId: selectedExamTypeId == _keep
          ? this.selectedExamTypeId
          : selectedExamTypeId as String?,
      errorMessage:
          errorMessage == _keep ? this.errorMessage : errorMessage as String?,
      examType: examType ?? this.examType,
      selectedStatus: selectedStatus ?? this.selectedStatus,
      duration: duration ?? this.duration,
      startTime: startTime == _keep ? this.startTime : startTime as DateTime?,
      endTime: endTime == _keep ? this.endTime : endTime as DateTime?,
      randomizeQuestions: randomizeQuestions ?? this.randomizeQuestions,
      showResultsImmediately:
          showResultsImmediately ?? this.showResultsImmediately,
      mcWeight: mcWeight ?? this.mcWeight,
      mcQuestions: mcQuestions ?? this.mcQuestions,
      essayQuestions: essayQuestions ?? this.essayQuestions,
      subjects: subjects ?? this.subjects,
      classes: classes ?? this.classes,
      examTypes: examTypes ?? this.examTypes,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      hasUnsavedData: hasUnsavedData ?? this.hasUnsavedData,
    );
  }
}

// Sentinel untuk nullable clearable fields
const _keep = Object();

// ─── Notifier ─────────────────────────────────────────────────

class ExamEditNotifier extends StateNotifier<ExamEditState> {
  final Ref _ref;
  final String _examId;
  static final _supabase = Supabase.instance.client;

  ExamEditNotifier(this._ref, this._examId)
      : super(ExamEditState(examId: _examId)) {
    loadInitialData();
  }

  // ── Inisialisasi ─────────────────────────────────────────────

  Future<void> loadInitialData() async {
    debugPrint('=== [ExamEdit] loadInitialData() ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final examResponse = await _supabase.from('exams').select('''
        id, title, description, start_time, end_time, status,
        randomize_questions, show_results_immediately, mc_weight,
        subject_id, class_id, exam_type_id,
        subjects(name), classes(name, grade_level),
        exam_types(name, duration_minutes)
      ''').eq('id', _examId).single();
      debugPrint('[ExamEdit] Exam loaded: ${examResponse['title']}');

      final subjectsResponse = await _supabase
          .from('subjects')
          .select('id, name')
          .order('name');

      final classesResponse = await _supabase
          .from('classes')
          .select('id, name, grade_level')
          .order('grade_level, name');

      final examTypesResponse = await _supabase
          .from('exam_types')
          .select('id, name, duration_minutes')
          .order('name');

      final questionsResponse = await _supabase.from('questions').select('''
        id, question_text, question_type, points, question_number,
        options(id, option_text, is_correct)
      ''').eq('exam_id', _examId).order('question_number');
      debugPrint('[ExamEdit] Questions loaded: ${questionsResponse.length}');

      // Pisahkan soal MC dan Essay
      final mc = <Map<String, dynamic>>[];
      final essay = <Map<String, dynamic>>[];
      for (final q in questionsResponse) {
        if (q['question_type'] == 'Essay') {
          essay.add(Map<String, dynamic>.from(q));
        } else {
          mc.add(Map<String, dynamic>.from(q));
        }
      }

      // Re-derive examType dari soal (bukan dari kolom DB)
      final String examType;
      if (mc.isNotEmpty && essay.isNotEmpty) {
        examType = 'campuran';
      } else if (essay.isNotEmpty) {
        examType = 'essay';
      } else {
        examType = 'multiple_choice';
      }

      if (!mounted) return;
      state = state.copyWith(
        title: examResponse['title'] as String? ?? '',
        description: examResponse['description'] as String? ?? '',
        selectedSubjectId: examResponse['subject_id'] as String?,
        selectedClassId: examResponse['class_id'] as String?,
        selectedExamTypeId: examResponse['exam_type_id'] as String?,
        selectedStatus: examResponse['status'] as String? ?? 'Draft',
        duration: (examResponse['exam_types']?['duration_minutes'] as int?) ?? 60,
        startTime: examResponse['start_time'] != null
            ? DateTime.parse(examResponse['start_time'] as String)
            : null,
        endTime: examResponse['end_time'] != null
            ? DateTime.parse(examResponse['end_time'] as String)
            : null,
        randomizeQuestions: examResponse['randomize_questions'] as bool? ?? false,
        showResultsImmediately: examResponse['show_results_immediately'] as bool? ?? true,
        mcWeight: examResponse['mc_weight'] as int? ?? 50,
        mcQuestions: mc,
        essayQuestions: essay,
        examType: examType,
        subjects: List<Map<String, dynamic>>.from(subjectsResponse),
        classes: List<Map<String, dynamic>>.from(classesResponse),
        examTypes: List<Map<String, dynamic>>.from(examTypesResponse),
        isLoading: false,
        hasUnsavedData: false, // JANGAN set true di sini
      );
      debugPrint('[ExamEdit] loadInitialData() selesai');
    } catch (e) {
      debugPrint('[ExamEdit] loadInitialData() error: $e');
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  // ── Basic Info ────────────────────────────────────────────────

  void updateTitle(String value) {
    state = state.copyWith(title: value, hasUnsavedData: true);
  }

  void updateDescription(String value) {
    state = state.copyWith(description: value, hasUnsavedData: true);
  }

  // ── Konfigurasi ───────────────────────────────────────────────

  void updateSubject(String subjectId) {
    state = state.copyWith(selectedSubjectId: subjectId, hasUnsavedData: true);
  }

  void updateClass(String classId) {
    state = state.copyWith(selectedClassId: classId, hasUnsavedData: true);
  }

  void updateExamType(String examType) {
    state = state.copyWith(examType: examType, hasUnsavedData: true);
  }

  void updateExamTypeId(String examTypeId) {
    // Auto-sync duration dari exam_types
    final examType = state.examTypes.where((t) => t['id'] == examTypeId).firstOrNull;
    final duration = examType?['duration_minutes'] as int? ?? state.duration;
    state = state.copyWith(
      selectedExamTypeId: examTypeId,
      duration: duration,
      hasUnsavedData: true,
    );
  }

  void updateStatus(String status) {
    state = state.copyWith(selectedStatus: status, hasUnsavedData: true);
  }

  void updateDuration(int duration) {
    state = state.copyWith(duration: duration, hasUnsavedData: true);
  }

  // ── Jadwal ────────────────────────────────────────────────────

  void updateStartTime(DateTime wibDateTime) {
    final utc = _convertWibToUtc(wibDateTime);
    state = state.copyWith(startTime: utc, hasUnsavedData: true);
  }

  void updateEndTime(DateTime wibDateTime) {
    final utc = _convertWibToUtc(wibDateTime);
    state = state.copyWith(endTime: utc, hasUnsavedData: true);
  }

  DateTime _convertWibToUtc(DateTime wib) =>
      wib.subtract(const Duration(hours: 7));

  DateTime toWib(DateTime utc) => utc.add(const Duration(hours: 7));

  // ── Pengaturan ────────────────────────────────────────────────

  void updateRandomizeQuestions(bool value) {
    state = state.copyWith(randomizeQuestions: value, hasUnsavedData: true);
  }

  void updateShowResultsImmediately(bool value) {
    state = state.copyWith(showResultsImmediately: value, hasUnsavedData: true);
  }

  void updateMcWeight(int value) {
    state = state.copyWith(mcWeight: value, hasUnsavedData: true);
  }

  // ── Soal ──────────────────────────────────────────────────────

  void addMcQuestion(Map<String, dynamic> question) {
    state = state.copyWith(
      mcQuestions: [...state.mcQuestions, question],
      hasUnsavedData: true,
    );
  }

  void updateMcQuestion(int index, Map<String, dynamic> question) {
    final updated = [...state.mcQuestions];
    updated[index] = question;
    state = state.copyWith(mcQuestions: updated, hasUnsavedData: true);
  }

  void deleteMcQuestion(int index) {
    final updated = [...state.mcQuestions]..removeAt(index);
    state = state.copyWith(mcQuestions: updated, hasUnsavedData: true);
  }

  void addEssayQuestion(Map<String, dynamic> question) {
    state = state.copyWith(
      essayQuestions: [...state.essayQuestions, question],
      hasUnsavedData: true,
    );
  }

  void updateEssayQuestion(int index, Map<String, dynamic> question) {
    final updated = [...state.essayQuestions];
    updated[index] = question;
    state = state.copyWith(essayQuestions: updated, hasUnsavedData: true);
  }

  void deleteEssayQuestion(int index) {
    final updated = [...state.essayQuestions]..removeAt(index);
    state = state.copyWith(essayQuestions: updated, hasUnsavedData: true);
  }

  // ── Submit ────────────────────────────────────────────────────

  Future<bool> submit() async {
    debugPrint('=== [ExamEdit] submit() ===');
    state = state.copyWith(isSaving: true);

    try {
      // Validasi bisnis
      if (state.startTime != null &&
          state.endTime != null &&
          !state.startTime!.isBefore(state.endTime!)) {
        _ref.read(notificationProvider.notifier)
            .showError('Waktu mulai harus sebelum waktu selesai');
        return false;
      }

      // Hitung mc_weight final
      final int finalMcWeight;
      if (state.mcQuestions.isNotEmpty && state.essayQuestions.isEmpty) {
        finalMcWeight = 100;
      } else if (state.mcQuestions.isEmpty && state.essayQuestions.isNotEmpty) {
        finalMcWeight = 0;
      } else if (state.mcQuestions.isEmpty && state.essayQuestions.isEmpty) {
        finalMcWeight = 50;
      } else {
        finalMcWeight = state.mcWeight;
      }

      await _supabase.from('exams').update({
        'title': state.title.trim(),
        'description': state.description.trim(),
        'subject_id': state.selectedSubjectId,
        'class_id': state.selectedClassId,
        'exam_type_id': state.selectedExamTypeId,
        'start_time': state.startTime?.toIso8601String(),
        'end_time': state.endTime?.toIso8601String(),
        'status': state.selectedStatus,
        'randomize_questions': state.randomizeQuestions,
        'show_results_immediately': state.showResultsImmediately,
        'mc_weight': finalMcWeight,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', _examId);
      debugPrint('[ExamEdit] Exam updated');

      await _updateQuestions();
      debugPrint('[ExamEdit] Questions updated');

      if (mounted) {
        state = state.copyWith(hasUnsavedData: false);
        _ref.read(notificationProvider.notifier)
            .showSuccess('Ujian berhasil diperbarui!');
      }
      return true;
    } catch (e) {
      debugPrint('[ExamEdit] submit() error: $e');
      if (mounted) {
        _ref.read(notificationProvider.notifier)
            .showError('Gagal memperbarui ujian: ${e.toString()}');
      }
      return false;
    } finally {
      if (mounted) {
        state = state.copyWith(isSaving: false);
        debugPrint('[ExamEdit] submit() selesai');
      }
    }
  }

  Future<void> _updateQuestions() async {
    debugPrint('[ExamEdit] _updateQuestions() mulai');

    // Step 1: Fetch id + question_number dari DB
    final existingQuestions = await _supabase
        .from('questions')
        .select('id, question_number')
        .eq('exam_id', _examId);

    // Step 2: currentIds = semua id dari state (yang punya id)
    final currentIds = {
      ...state.mcQuestions
          .where((q) => q['id'] != null)
          .map((q) => q['id'] as String),
      ...state.essayQuestions
          .where((q) => q['id'] != null)
          .map((q) => q['id'] as String),
    };

    // Step 3: toDelete = DB ids yang tidak ada di currentIds
    final toDelete = existingQuestions
        .map((q) => q['id'] as String)
        .where((id) => !currentIds.contains(id))
        .toList();

    // Step 4: Soft-remove (hapus options, set exam_id = null)
    debugPrint('[ExamEdit] toDelete: ${toDelete.length}');
    for (final id in toDelete) {
      await _supabase.from('options').delete().eq('question_id', id);
      await _supabase.from('questions').update({'exam_id': null}).eq('id', id);
    }

    // Step 5: existingMaxNumber — exclude toDelete
    final surviving = existingQuestions
        .where((q) => !toDelete.contains(q['id'] as String))
        .toList();
    final existingMaxNumber = surviving.isEmpty
        ? 0
        : surviving
            .map((q) => q['question_number'] as int? ?? 0)
            .reduce((a, b) => a > b ? a : b);
    debugPrint('[ExamEdit] existingMaxNumber (after exclude toDelete): $existingMaxNumber');

    // Step 6-9: Process questions
    final startNumber = existingMaxNumber + 1;
    await _processQuestionList(state.mcQuestions, 'MultipleChoice',
        startNumber: startNumber);

    final essayStartNumber = startNumber + state.mcQuestions.length;
    await _processQuestionList(state.essayQuestions, 'Essay',
        startNumber: essayStartNumber);

    debugPrint('[ExamEdit] _updateQuestions() selesai');
  }

  Future<void> _processQuestionList(
    List<Map<String, dynamic>> questions,
    String questionType, {
    int startNumber = 1,
  }) async {
    if (questions.isEmpty) return;
    debugPrint('[ExamEdit] Processing ${questions.length} $questionType questions');

    for (int i = 0; i < questions.length; i++) {
      final question = questions[i];

      if (question['id'] != null) {
        // UPDATE existing
        await _supabase.from('questions').update({
          'question_text': question['question_text'],
          'question_type': question['question_type'],
          'points': question['points'],
        }).eq('id', question['id']);

        final options = question['options'] as List?;
        if (options != null && options.isNotEmpty) {
          await _supabase.from('options').delete().eq('question_id', question['id']);
          for (final opt in options) {
            await _supabase.from('options').insert({
              'question_id': question['id'],
              'option_text': opt['option_text'],
              'is_correct': opt['is_correct'],
            });
          }
        }
        debugPrint('[ExamEdit]   Updated $questionType #${i + 1} (id: ${question['id']})');
      } else {
        // INSERT new
        final created = await _supabase.from('questions').insert({
          'exam_id': _examId,
          'question_text': question['question_text'],
          'question_type': question['question_type'],
          'points': question['points'],
          'question_number': startNumber + i,
        }).select().single();

        final options = question['options'] as List? ?? [];
        for (final opt in options) {
          await _supabase.from('options').insert({
            'question_id': created['id'],
            'option_text': opt['option_text'],
            'is_correct': opt['is_correct'],
          });
        }
        debugPrint('[ExamEdit]   Inserted $questionType #${i + 1} (question_number: ${startNumber + i})');
      }
    }
  }
}

// ─── Provider ─────────────────────────────────────────────────

final examEditProvider = StateNotifierProvider.autoDispose
    .family<ExamEditNotifier, ExamEditState, String>(
  (ref, examId) => ExamEditNotifier(ref, examId),
);
```

- [ ] **Step 2: dart analyze**

```bash
dart analyze lib/screens/teacher/exam_edit/exam_edit_notifier.dart
```

Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_edit/exam_edit_notifier.dart
git commit -m "feat: add ExamEditState, ExamEditNotifier, examEditProvider"
```

---

## Task 3: settings_section.dart

**Files:**
- Create: `lib/screens/teacher/exam_edit/sections/settings_section.dart`

- [ ] **Step 1: Tulis file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : settings_section.dart
// SECTION: Pengaturan
// Fungsi : Toggle acak soal dan tampilkan hasil langsung
// State  : ExamEditState via examEditProvider(examId)
// Methods: updateRandomizeQuestions(), updateShowResultsImmediately()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exam_edit_notifier.dart';

class SettingsSection extends ConsumerWidget {
  final String examId;
  const SettingsSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examEditProvider(examId));
    final notifier = ref.read(examEditProvider(examId).notifier);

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
              onChanged: notifier.updateRandomizeQuestions,
            ),
            SwitchListTile(
              title: const Text('Tampilkan Hasil Langsung'),
              subtitle: const Text('Siswa bisa melihat hasil setelah selesai'),
              value: state.showResultsImmediately,
              onChanged: notifier.updateShowResultsImmediately,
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
dart analyze lib/screens/teacher/exam_edit/sections/settings_section.dart
```

Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_edit/sections/settings_section.dart
git commit -m "feat: add SettingsSection for exam edit"
```

---

## Task 4: basic_info_section.dart

**Files:**
- Create: `lib/screens/teacher/exam_edit/sections/basic_info_section.dart`

- [ ] **Step 1: Tulis file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : basic_info_section.dart
// SECTION: Informasi Dasar
// Fungsi : Form input judul dan deskripsi ujian (pre-populated dari state)
// State  : ExamEditState via examEditProvider(examId)
// Methods: updateTitle(), updateDescription()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exam_edit_notifier.dart';

class BasicInfoSection extends ConsumerWidget {
  final String examId;
  const BasicInfoSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examEditProvider(examId));
    final notifier = ref.read(examEditProvider(examId).notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Informasi Dasar',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            // initialValue hanya dibaca sekali saat widget pertama dibuat.
            // Section ini hanya di-mount setelah isLoading == false,
            // sehingga state.title sudah berisi data dari DB.
            TextFormField(
              initialValue: state.title,
              decoration: const InputDecoration(
                labelText: 'Judul Ujian',
                border: OutlineInputBorder(),
              ),
              onChanged: notifier.updateTitle,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Judul ujian harus diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: state.description,
              decoration: const InputDecoration(
                labelText: 'Deskripsi (Opsional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              onChanged: notifier.updateDescription,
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
dart analyze lib/screens/teacher/exam_edit/sections/basic_info_section.dart
```

Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_edit/sections/basic_info_section.dart
git commit -m "feat: add BasicInfoSection for exam edit"
```

---

## Task 5: schedule_section.dart

**Files:**
- Create: `lib/screens/teacher/exam_edit/sections/schedule_section.dart`

- [ ] **Step 1: Tulis file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : schedule_section.dart
// SECTION: Jadwal Ujian
// Fungsi : Date/time picker waktu mulai & selesai (WIB ↔ UTC)
//          Picker tampil WIB, state simpan UTC
// State  : ExamEditState via examEditProvider(examId)
// Methods: updateStartTime(), updateEndTime(), toWib()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../exam_edit_notifier.dart';

class ScheduleSection extends ConsumerWidget {
  final String examId;
  const ScheduleSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examEditProvider(examId));
    final notifier = ref.read(examEditProvider(examId).notifier);

    final fmt = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');

    // Tampilkan WIB; fallback ke now jika null
    final startWib = state.startTime != null
        ? notifier.toWib(state.startTime!)
        : DateTime.now();
    final endWib = state.endTime != null
        ? notifier.toWib(state.endTime!)
        : DateTime.now().add(const Duration(hours: 1));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Jadwal Ujian',
                style: Theme.of(context).textTheme.headlineSmall),
            ListTile(
              title: const Text('Waktu Mulai'),
              subtitle: Text(state.startTime != null
                  ? '${fmt.format(startWib)} WIB'
                  : 'Pilih waktu'),
              trailing: TextButton(
                onPressed: () => _pickDateTime(context, startWib,
                    notifier.updateStartTime),
                child: const Text('Pilih'),
              ),
            ),
            ListTile(
              title: const Text('Waktu Selesai'),
              subtitle: Text(state.endTime != null
                  ? '${fmt.format(endWib)} WIB'
                  : 'Pilih waktu'),
              trailing: TextButton(
                onPressed: () => _pickDateTime(context, endWib,
                    notifier.updateEndTime),
                child: const Text('Pilih'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDateTime(
    BuildContext context,
    DateTime initialWib,
    void Function(DateTime) onSelected,
  ) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initialWib,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !context.mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialWib),
    );
    if (time == null) return;

    onSelected(DateTime(
        date.year, date.month, date.day, time.hour, time.minute));
  }
}
```

- [ ] **Step 2: dart analyze**

```bash
dart analyze lib/screens/teacher/exam_edit/sections/schedule_section.dart
```

Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_edit/sections/schedule_section.dart
git commit -m "feat: add ScheduleSection for exam edit"
```

---

## Task 6: config_section.dart

**Files:**
- Create: `lib/screens/teacher/exam_edit/sections/config_section.dart`

> **Catatan:** Durasi TextFormField menggunakan `key: ValueKey('duration_${state.duration}')` agar widget di-rebuild dan `initialValue` terupdate setiap kali `updateExamTypeId()` mengubah durasi secara otomatis.

- [ ] **Step 1: Tulis file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : config_section.dart
// SECTION: Konfigurasi Ujian
// Fungsi : Dropdown mapel, kelas, jenis ujian, tipe ujian, durasi, status
// State  : ExamEditState via examEditProvider(examId)
// Methods: updateSubject(), updateClass(), updateExamType(),
//          updateExamTypeId(), updateStatus(), updateDuration()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exam_edit_notifier.dart';

class ConfigSection extends ConsumerWidget {
  final String examId;
  const ConfigSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examEditProvider(examId));
    final notifier = ref.read(examEditProvider(examId).notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Konfigurasi Ujian',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),

            // Mata Pelajaran
            DropdownButtonFormField<String>(
              value: state.selectedSubjectId,
              decoration: const InputDecoration(
                  labelText: 'Mata Pelajaran', border: OutlineInputBorder()),
              items: state.subjects
                  .map((s) => DropdownMenuItem<String>(
                        value: s['id'] as String,
                        child: Text(s['name'] as String,
                            overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) notifier.updateSubject(v);
              },
              validator: (v) => v == null ? 'Pilih mata pelajaran' : null,
            ),
            const SizedBox(height: 12),

            // Kelas
            DropdownButtonFormField<String>(
              value: state.selectedClassId,
              decoration: const InputDecoration(
                  labelText: 'Kelas', border: OutlineInputBorder()),
              items: state.classes
                  .map((c) => DropdownMenuItem<String>(
                        value: c['id'] as String,
                        child: Text(
                            '${c['name']} (Kelas ${c['grade_level']})',
                            overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) notifier.updateClass(v);
              },
              validator: (v) => v == null ? 'Pilih kelas' : null,
            ),
            const SizedBox(height: 12),

            // Jenis Ujian (format soal)
            DropdownButtonFormField<String>(
              value: state.examType,
              decoration: const InputDecoration(
                  labelText: 'Jenis Ujian', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(
                    value: 'multiple_choice', child: Text('Pilihan Ganda')),
                DropdownMenuItem(value: 'essay', child: Text('Essay')),
                DropdownMenuItem(
                    value: 'campuran',
                    child: Text('Campuran (MC + Essay)')),
              ],
              onChanged: (v) {
                if (v != null) notifier.updateExamType(v);
              },
            ),
            const SizedBox(height: 12),

            // Tipe Ujian (UTS, UAS, dll dari DB)
            DropdownButtonFormField<String>(
              value: state.selectedExamTypeId,
              decoration: const InputDecoration(
                  labelText: 'Tipe Ujian', border: OutlineInputBorder()),
              items: state.examTypes
                  .map((t) => DropdownMenuItem<String>(
                        value: t['id'] as String,
                        child: Text(
                            '${t['name']} (${t['duration_minutes']} menit)',
                            overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) notifier.updateExamTypeId(v);
              },
              validator: (v) => v == null ? 'Pilih tipe ujian' : null,
            ),
            const SizedBox(height: 12),

            // Durasi — key berubah saat durasi auto-update agar initialValue terupdate
            TextFormField(
              key: ValueKey('duration_${state.duration}'),
              initialValue: state.duration.toString(),
              decoration: const InputDecoration(
                labelText: 'Durasi (menit)',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.timer),
              ),
              keyboardType: TextInputType.number,
              onChanged: (v) {
                final parsed = int.tryParse(v);
                if (parsed != null) notifier.updateDuration(parsed);
              },
              validator: (v) {
                final d = int.tryParse(v ?? '');
                if (d == null || d <= 0) return 'Durasi harus lebih dari 0';
                return null;
              },
            ),
            const SizedBox(height: 12),

            // Status Ujian
            DropdownButtonFormField<String>(
              value: state.selectedStatus,
              decoration: const InputDecoration(
                  labelText: 'Status Ujian', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'Draft', child: Text('Draft')),
                DropdownMenuItem(
                    value: 'Scheduled', child: Text('Terjadwal')),
                DropdownMenuItem(value: 'Active', child: Text('Aktif')),
                DropdownMenuItem(
                    value: 'Inactive', child: Text('Tidak Aktif')),
              ],
              onChanged: (v) {
                if (v != null) notifier.updateStatus(v);
              },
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
dart analyze lib/screens/teacher/exam_edit/sections/config_section.dart
```

Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_edit/sections/config_section.dart
git commit -m "feat: add ConfigSection for exam edit"
```

---

## Task 7: status_indicator_section.dart

**Files:**
- Create: `lib/screens/teacher/exam_edit/sections/status_indicator_section.dart`

- [ ] **Step 1: Tulis file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : status_indicator_section.dart
// SECTION: Status Ujian
// Fungsi : Panel informasi status ujian saat ini (warna + ikon + deskripsi)
// State  : ExamEditState via examEditProvider(examId)
// Helpers: _getStatusLabel, _getStatusDescription, _getStatusColor,
//          _getStatusBackgroundColor, _getStatusBorderColor, _getStatusIcon
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exam_edit_notifier.dart';

class StatusIndicatorSection extends ConsumerWidget {
  final String examId;
  const StatusIndicatorSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examEditProvider(examId));
    final status = state.selectedStatus;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Status Ujian',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _getStatusBackgroundColor(status, context),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: _getStatusBorderColor(status, context)),
              ),
              child: Row(
                children: [
                  Icon(_getStatusIcon(status),
                      color: _getStatusColor(status, context)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Status Saat Ini: ${_getStatusLabel(status)}',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                  color: _getStatusColor(status, context),
                                  fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getStatusDescription(status),
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getStatusLabel(String status) => switch (status) {
        'Draft' => 'Draft',
        'Scheduled' => 'Terjadwal',
        'Active' => 'Aktif',
        'Inactive' => 'Tidak Aktif',
        _ => status,
      };

  String _getStatusDescription(String status) => switch (status) {
        'Draft' =>
          'Ujian belum dipublikasikan. Siswa belum bisa melihat ujian ini.',
        'Scheduled' => 'Ujian akan aktif sesuai jadwal yang ditentukan.',
        'Active' => 'Ujian sedang aktif. Siswa dapat mengikuti ujian sekarang.',
        'Inactive' => 'Ujian tidak aktif. Siswa tidak dapat mengikuti ujian.',
        _ => '',
      };

  Color _getStatusColor(String status, BuildContext context) =>
      switch (status) {
        'Draft' => Colors.grey,
        'Scheduled' => Colors.blue,
        'Active' => Colors.green,
        'Inactive' => Colors.red,
        _ => Theme.of(context).colorScheme.onSurface,
      };

  Color _getStatusBackgroundColor(String status, BuildContext context) =>
      _getStatusColor(status, context).withValues(alpha: 0.08);

  Color _getStatusBorderColor(String status, BuildContext context) =>
      _getStatusColor(status, context).withValues(alpha: 0.3);

  IconData _getStatusIcon(String status) => switch (status) {
        'Draft' => Icons.edit_note,
        'Scheduled' => Icons.schedule,
        'Active' => Icons.play_circle_outline,
        'Inactive' => Icons.pause_circle_outline,
        _ => Icons.info_outline,
      };
}
```

- [ ] **Step 2: dart analyze**

```bash
dart analyze lib/screens/teacher/exam_edit/sections/status_indicator_section.dart
```

Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_edit/sections/status_indicator_section.dart
git commit -m "feat: add StatusIndicatorSection for exam edit"
```

---

## Task 8: mc_question_dialog.dart

**Files:**
- Create: `lib/screens/teacher/exam_edit/sections/questions/mc_question_dialog.dart`

- [ ] **Step 1: Tulis file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : mc_question_dialog.dart
// Fungsi : Dialog tambah dan edit soal pilihan ganda
//          editIndex null = mode tambah, int = mode edit
// Validasi: question_text tidak boleh kosong,
//           minimal satu option tidak boleh kosong
// State  : ExamEditState via examEditProvider(examId)
// Methods: addMcQuestion(), updateMcQuestion()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exam_edit_notifier.dart';

class MCQuestionDialog extends ConsumerStatefulWidget {
  final String examId;
  final int? editIndex;

  const MCQuestionDialog({
    super.key,
    required this.examId,
    this.editIndex,
  });

  @override
  ConsumerState<MCQuestionDialog> createState() => _MCQuestionDialogState();
}

class _MCQuestionDialogState extends ConsumerState<MCQuestionDialog> {
  final _questionController = TextEditingController();
  final _optionControllers = List.generate(4, (_) => TextEditingController());
  int _correctOption = 0;

  @override
  void initState() {
    super.initState();
    if (widget.editIndex != null) {
      final question = ref.read(examEditProvider(widget.examId))
          .mcQuestions[widget.editIndex!];
      _questionController.text = question['question_text'] as String? ?? '';
      final options = question['options'] as List? ?? [];
      for (int i = 0; i < options.length && i < 4; i++) {
        _optionControllers[i].text =
            options[i]['option_text'] as String? ?? '';
        if (options[i]['is_correct'] == true) _correctOption = i;
      }
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    for (final c in _optionControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (_questionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pertanyaan tidak boleh kosong')));
      return;
    }
    final hasOption =
        _optionControllers.any((c) => c.text.trim().isNotEmpty);
    if (!hasOption) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Setidaknya satu opsi harus diisi')));
      return;
    }

    final notifier = ref.read(examEditProvider(widget.examId).notifier);
    final question = {
      if (widget.editIndex != null)
        'id': ref.read(examEditProvider(widget.examId))
            .mcQuestions[widget.editIndex!]['id'],
      'question_text': _questionController.text.trim(),
      'question_type': 'MultipleChoice',
      'points': widget.editIndex != null
          ? (ref.read(examEditProvider(widget.examId))
                  .mcQuestions[widget.editIndex!]['points'] as int? ??
              1)
          : 1,
      'options': List.generate(4, (i) => {
            'option_text': _optionControllers[i].text.trim(),
            'is_correct': i == _correctOption,
          }),
    };

    if (widget.editIndex == null) {
      notifier.addMcQuestion(question);
    } else {
      notifier.updateMcQuestion(widget.editIndex!, question);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title:
          Text(widget.editIndex == null ? 'Tambah Soal PG' : 'Edit Soal PG'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _questionController,
              decoration: const InputDecoration(
                  labelText: 'Pertanyaan', border: OutlineInputBorder()),
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            const Text('Opsi Jawaban:'),
            ...List.generate(4, (i) => Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(children: [
                    Expanded(
                      child: TextFormField(
                        controller: _optionControllers[i],
                        decoration: InputDecoration(
                          labelText:
                              'Opsi ${String.fromCharCode(65 + i)}',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatefulBuilder(
                      builder: (_, setState) => IconButton(
                        icon: Icon(
                          _correctOption == i
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        onPressed: () =>
                            setState(() => _correctOption = i),
                      ),
                    ),
                  ]),
                )),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal')),
        ElevatedButton(
            onPressed: _save,
            child: Text(
                widget.editIndex == null ? 'Tambah' : 'Simpan')),
      ],
    );
  }
}
```

- [ ] **Step 2: dart analyze**

```bash
dart analyze lib/screens/teacher/exam_edit/sections/questions/mc_question_dialog.dart
```

Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_edit/sections/questions/mc_question_dialog.dart
git commit -m "feat: add MCQuestionDialog for exam edit"
```

---

## Task 9: essay_question_dialog.dart

**Files:**
- Create: `lib/screens/teacher/exam_edit/sections/questions/essay_question_dialog.dart`

- [ ] **Step 1: Tulis file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : essay_question_dialog.dart
// Fungsi : Dialog tambah dan edit soal essay
//          editIndex null = mode tambah, int = mode edit
// Validasi: question_text tidak boleh kosong,
//           keywords tidak boleh kosong
// State  : ExamEditState via examEditProvider(examId)
// Methods: addEssayQuestion(), updateEssayQuestion()
// Keyword encoding: disimpan sebagai options rows, is_correct = true
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exam_edit_notifier.dart';

class EssayQuestionDialog extends ConsumerStatefulWidget {
  final String examId;
  final int? editIndex;

  const EssayQuestionDialog({
    super.key,
    required this.examId,
    this.editIndex,
  });

  @override
  ConsumerState<EssayQuestionDialog> createState() =>
      _EssayQuestionDialogState();
}

class _EssayQuestionDialogState extends ConsumerState<EssayQuestionDialog> {
  final _questionController = TextEditingController();
  final _keywordController = TextEditingController();
  int _points = 1;

  @override
  void initState() {
    super.initState();
    if (widget.editIndex != null) {
      final question = ref.read(examEditProvider(widget.examId))
          .essayQuestions[widget.editIndex!];
      _questionController.text = question['question_text'] as String? ?? '';
      _points = (question['points'] as int?) ?? 1;

      // Baca keywords dari field 'keywords' (state lokal) atau dari 'options' (DB)
      final keywords = question['keywords'];
      if (keywords != null) {
        _keywordController.text =
            (keywords as List).map((k) => k.toString()).join(', ');
      } else if (question['options'] != null) {
        final opts = question['options'] as List;
        final kws = opts
            .where((o) => o['is_correct'] == true)
            .map((o) => o['option_text'].toString())
            .toList();
        _keywordController.text = kws.join(', ');
      }
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    _keywordController.dispose();
    super.dispose();
  }

  void _save() {
    if (_questionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pertanyaan tidak boleh kosong')));
      return;
    }
    if (_keywordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kata kunci tidak boleh kosong')));
      return;
    }

    final keywords = _keywordController.text
        .split(',')
        .map((k) => k.trim())
        .where((k) => k.isNotEmpty)
        .toList();

    final notifier = ref.read(examEditProvider(widget.examId).notifier);
    final question = {
      if (widget.editIndex != null)
        'id': ref.read(examEditProvider(widget.examId))
            .essayQuestions[widget.editIndex!]['id'],
      'question_text': _questionController.text.trim(),
      'question_type': 'Essay',
      'points': _points,
      'keywords': keywords,
      'options': keywords
          .map((k) => {'option_text': k, 'is_correct': true})
          .toList(),
    };

    if (widget.editIndex == null) {
      notifier.addEssayQuestion(question);
    } else {
      notifier.updateEssayQuestion(widget.editIndex!, question);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return StatefulBuilder(
      builder: (_, setState) => AlertDialog(
        title: Text(widget.editIndex == null
            ? 'Tambah Soal Essay'
            : 'Edit Soal Essay'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _questionController,
                decoration: const InputDecoration(
                    labelText: 'Pertanyaan Essay',
                    border: OutlineInputBorder()),
                maxLines: 4,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _keywordController,
                decoration: const InputDecoration(
                  labelText: 'Kata Kunci (pisahkan dengan koma)',
                  hintText: 'contoh: fotosintesis, klorofil, cahaya',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              Row(children: [
                const Text('Poin: '),
                IconButton(
                  icon: const Icon(Icons.remove),
                  onPressed:
                      _points > 1 ? () => setState(() => _points--) : null,
                ),
                Text('$_points'),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => setState(() => _points++),
                ),
              ]),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
              onPressed: _save,
              child: Text(
                  widget.editIndex == null ? 'Tambah' : 'Simpan')),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: dart analyze**

```bash
dart analyze lib/screens/teacher/exam_edit/sections/questions/essay_question_dialog.dart
```

Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_edit/sections/questions/essay_question_dialog.dart
git commit -m "feat: add EssayQuestionDialog for exam edit"
```

---

## Task 10: question_section.dart

**Files:**
- Create: `lib/screens/teacher/exam_edit/sections/questions/question_section.dart`

- [ ] **Step 1: Tulis file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : question_section.dart
// SECTION: Soal
// Fungsi : Orchestrator yang merender daftar soal sesuai examType
//          - 'multiple_choice' → daftar MC saja
//          - 'essay'           → daftar Essay saja
//          - 'campuran'        → keduanya + input bobot PG
// State  : ExamEditState via examEditProvider(examId)
// Methods: deleteMcQuestion(), deleteEssayQuestion(), updateMcWeight()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exam_edit_notifier.dart';
import 'mc_question_dialog.dart';
import 'essay_question_dialog.dart';

class QuestionSection extends ConsumerWidget {
  final String examId;
  const QuestionSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examEditProvider(examId));

    return Column(
      children: [
        if (state.examType == 'multiple_choice' ||
            state.examType == 'campuran')
          _QuestionList(
            examId: examId,
            title: 'Soal Pilihan Ganda',
            icon: Icons.radio_button_checked,
            questions: state.mcQuestions,
            isMC: true,
            showWeight: state.examType == 'campuran',
            weight: state.mcWeight,
          ),
        if (state.examType == 'campuran') const SizedBox(height: 16),
        if (state.examType == 'essay' || state.examType == 'campuran')
          _QuestionList(
            examId: examId,
            title: 'Soal Essay',
            icon: Icons.edit_note,
            questions: state.essayQuestions,
            isMC: false,
            showWeight: state.examType == 'campuran',
            weight: 100 - state.mcWeight,
            isWeightReadOnly: true,
          ),
      ],
    );
  }
}

// CATATAN: _QuestionList adalah ConsumerWidget biasa — JANGAN tambahkan
// `final WidgetRef ref` sebagai field constructor. ConsumerWidget sudah
// menerima `ref` segar di setiap build(). Menyimpan WidgetRef lama di
// constructor menyebabkan compile error dan Riverpod anti-pattern.
class _QuestionList extends ConsumerWidget {
  final String examId;
  final String title;
  final IconData icon;
  final List<Map<String, dynamic>> questions;
  final bool isMC;
  final bool showWeight;
  final int weight;
  final bool isWeightReadOnly;

  const _QuestionList({
    required this.examId,
    required this.title,
    required this.icon,
    required this.questions,
    required this.isMC,
    required this.showWeight,
    required this.weight,
    this.isWeightReadOnly = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void openAddDialog() => showDialog(
          context: context,
          builder: (_) => isMC
              ? MCQuestionDialog(examId: examId)
              : EssayQuestionDialog(examId: examId),
        );

    void openEditDialog(int index) => showDialog(
          context: context,
          builder: (_) => isMC
              ? MCQuestionDialog(examId: examId, editIndex: index)
              : EssayQuestionDialog(examId: examId, editIndex: index),
        );

    void delete(int index) {
      final notifier = ref.read(examEditProvider(examId).notifier);
      if (isMC) {
        notifier.deleteMcQuestion(index);
      } else {
        notifier.deleteEssayQuestion(index);
      }
    }

    void onWeightChanged(int value) {
      ref.read(examEditProvider(examId).notifier).updateMcWeight(value);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 8),
                Text(title,
                    style: Theme.of(context).textTheme.headlineSmall),
                const Spacer(),
                TextButton.icon(
                  onPressed: openAddDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah'),
                ),
              ],
            ),

            // Weight input (campuran mode)
            if (showWeight) ...[
              const SizedBox(height: 8),
              if (isWeightReadOnly)
                Text('Bobot Essay: $weight%',
                    style: Theme.of(context).textTheme.bodyMedium)
              else
                Row(
                  children: [
                    const Text('Bobot PG (%): '),
                    SizedBox(
                      width: 80,
                      child: TextFormField(
                        key: ValueKey('mcweight_$weight'),
                        initialValue: weight.toString(),
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        ),
                        onChanged: (v) {
                          final parsed = int.tryParse(v);
                          if (parsed != null &&
                              parsed >= 0 &&
                              parsed <= 100) {
                            onWeightChanged(parsed);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                          'Essay: ${100 - weight}%',
                          style: Theme.of(context).textTheme.bodySmall),
                    ),
                  ],
                ),
            ],

            const SizedBox(height: 8),

            // Daftar soal
            if (questions.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: Text('Belum ada soal')),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: questions.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1),
                itemBuilder: (context, index) {
                  final q = questions[index];
                  return ListTile(
                    leading: CircleAvatar(child: Text('${index + 1}')),
                    title: Text(
                      q['question_text'] as String? ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                        '${q['points'] ?? 1} poin',
                        style: Theme.of(context).textTheme.bodySmall),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, size: 20),
                          onPressed: () => openEditDialog(index),
                          tooltip: 'Edit',
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 20),
                          onPressed: () => delete(index),
                          tooltip: 'Hapus',
                        ),
                      ],
                    ),
                  );
                },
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
dart analyze lib/screens/teacher/exam_edit/sections/questions/question_section.dart
```

Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_edit/sections/questions/question_section.dart
git commit -m "feat: add QuestionSection for exam edit"
```

---

## Task 11: exam_edit_screen.dart (baru)

**Files:**
- Create: `lib/screens/teacher/exam_edit/exam_edit_screen.dart`

- [ ] **Step 1: Tulis file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_edit_screen.dart
// Fungsi : Entry point halaman Edit Ujian
//          Scaffold + AppBar + PopScope + Form + susunan sections
// State  : ExamEditState via examEditProvider(examId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';
import 'exam_edit_notifier.dart';
import 'sections/basic_info_section.dart';
import 'sections/config_section.dart';
import 'sections/schedule_section.dart';
import 'sections/settings_section.dart';
import 'sections/status_indicator_section.dart';
import 'sections/questions/question_section.dart';

class TeacherExamEditScreen extends ConsumerStatefulWidget {
  final String examId;
  const TeacherExamEditScreen({super.key, required this.examId});

  @override
  ConsumerState<TeacherExamEditScreen> createState() =>
      _TeacherExamEditScreenState();
}

class _TeacherExamEditScreenState
    extends ConsumerState<TeacherExamEditScreen> {
  final _formKey = GlobalKey<FormState>();

  // Tidak ada TextEditingController di sini.
  // Semua text field dikelola oleh masing-masing section via onChanged.

  Future<void> _handleBack() async {
    final hasUnsaved =
        ref.read(examEditProvider(widget.examId)).hasUnsavedData;
    if (!hasUnsaved) {
      context.pop();
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ada perubahan yang belum disimpan'),
        content: const Text(
            'Keluar sekarang akan membatalkan semua perubahan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Lanjut Edit'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx); // tutup dialog
              context.pop();      // pop screen
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final notifier = ref.read(examEditProvider(widget.examId).notifier);
    final success = await notifier.submit();

    if (success && mounted) {
      context.go('/teacher/exams/${widget.examId}');
    }
    // Jika gagal: tetap di halaman edit — error sudah ditampilkan
    // via notificationProvider di notifier.
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(examEditProvider(widget.examId));
    final bool isSmallScreen = MediaQuery.of(context).size.width < 400;

    final layout = Scaffold(
      appBar: AppBar(
        title: const Text('Edit Ujian'),
        leading: IconButton(
          onPressed: _handleBack,
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
        ),
        actions: [
          IconButton(
            onPressed: state.isSaving ? null : _handleSubmit,
            icon: state.isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            tooltip: 'Simpan',
          ),
        ],
      ),
      body: _buildBody(state, isSmallScreen),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: ResponsiveLayoutWrapper(
        mobileChild: layout,
        webChild: layout,
      ),
    );
  }

  Widget _buildBody(ExamEditState state, bool isSmallScreen) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline,
                size: 64, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 16),
            Text('Terjadi Kesalahan',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.error)),
            const SizedBox(height: 8),
            Text(state.errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => ref
                  .read(examEditProvider(widget.examId).notifier)
                  .loadInitialData(),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(
            isSmallScreen ? 16.0 : AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BasicInfoSection(examId: widget.examId),
            const SizedBox(height: AppTheme.spacingLg),
            ConfigSection(examId: widget.examId),
            const SizedBox(height: AppTheme.spacingLg),
            ScheduleSection(examId: widget.examId),
            const SizedBox(height: AppTheme.spacingLg),
            SettingsSection(examId: widget.examId),
            const SizedBox(height: AppTheme.spacingLg),
            QuestionSection(examId: widget.examId),
            const SizedBox(height: AppTheme.spacingLg),
            StatusIndicatorSection(examId: widget.examId),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: dart analyze**

```bash
dart analyze lib/screens/teacher/exam_edit/exam_edit_screen.dart
```

Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_edit/exam_edit_screen.dart
git commit -m "feat: add new TeacherExamEditScreen using Riverpod StateNotifier.family"
```

---

## Task 12: Update app_router.dart

**Files:**
- Modify: `lib/app_router.dart`

> Cari baris `import 'screens/teacher/exam_edit_screen.dart';` dan ganti dengan import baru.

- [ ] **Step 1: Update import di app_router.dart**

```bash
# Lokasi baris di app_router.dart (grep untuk menemukan nomor baris pasti):
grep -n "exam_edit_screen" lib/app_router.dart
```

Ganti:
```dart
import 'screens/teacher/exam_edit_screen.dart';
```
Dengan:
```dart
import 'screens/teacher/exam_edit/exam_edit_screen.dart';
```

- [ ] **Step 2: dart analyze seluruh project**

```bash
dart analyze lib/
```

Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add lib/app_router.dart
git commit -m "feat: update app_router import to new exam_edit folder"
```

---

## Task 13: Test Manual, Docs, Cleanup, dan Final Commit

**Files:**
- Delete: `lib/screens/teacher/exam_edit_screen.dart`
- Create: `docs/Fitur/Teacher/exam_edit_refactor_design.md`
- Modify: `docs/superpowers/plans/refactoring-screen-blueprint.md` (tabel riwayat)

- [ ] **Step 1: Hot restart dan test manual**

Jalankan app Flutter, navigasikan ke halaman Edit Ujian. Verifikasi:

```
□ Halaman load tanpa error — data ujian tampil di semua field
□ Semua dropdown terisi (mapel, kelas, tipe ujian, status)
□ Waktu mulai & selesai tampil dalam WIB
□ Soal-soal yang sudah ada tampil di QuestionSection
□ Ubah judul → simpan → reload → judul baru tersimpan
□ Tambah soal MC baru → simpan → soal baru ada di DB
□ Edit soal MC yang ada → simpan → perubahan tersimpan
□ Hapus soal MC → simpan → soal tidak ada di DB (exam_id = null)
□ hasUnsavedData: ubah sesuatu → tekan back → muncul dialog konfirmasi
□ Dialog back: "Lanjut Edit" → tetap di halaman
□ Dialog back: "Keluar" → keluar tanpa save
□ mc_weight auto-calc: hanya MC → 100; hanya Essay → 0; campuran → user value
□ Ganti tipe ujian (exam_type_id) → durasi auto-update di field
□ dart analyze lib/ — no new errors or warnings
```

- [ ] **Step 2: Tulis dokumentasi fitur**

Buat `docs/Fitur/Teacher/exam_edit_refactor_design.md` dengan ringkasan:
- Overview refactor
- Struktur folder baru
- Daftar file dan tanggung jawabnya
- Perubahan yang dilakukan vs screen lama

- [ ] **Step 3: Hapus file lama**

```bash
rm lib/screens/teacher/exam_edit_screen.dart
dart analyze lib/
```

Expected: no errors setelah hapus file lama.

- [ ] **Step 4: Update tabel riwayat di blueprint**

Buka `docs/superpowers/plans/refactoring-screen-blueprint.md`, tambahkan baris ke tabel riwayat:

```
| TeacherExamEditScreen | 2026-03-22 | ±1.719 baris → 10 file | Riverpod StateNotifier.family |
```

- [ ] **Step 5: Final commit**

```bash
git add -A
git commit -m "feat: complete exam_edit screen refactor to Riverpod StateNotifier.family

- Pecah exam_edit_screen.dart (1719 baris) menjadi 10 file terstruktur
- Tambah ExamEditState + ExamEditNotifier dengan autoDispose.family
- Tambah PopScope + hasUnsavedData dirty flag
- Fix _updateQuestions: exclude toDelete IDs saat hitung existingMaxNumber
- Update app_router.dart import
- Hapus file monolitik lama"
```

---

## Checklist Selesai

```
□ dart analyze tanpa error atau warning baru
□ Semua fitur screen lama berjalan di screen baru
□ hasUnsavedData + dialog konfirmasi back berfungsi
□ mc_weight auto-calculation berjalan benar (100/0/50/user-input)
□ File lama (exam_edit_screen.dart) sudah dihapus
□ Route sudah mengarah ke file baru
□ Dokumentasi fitur ditulis di docs/Fitur/Teacher/exam_edit_refactor_design.md
□ Tabel riwayat di blueprint sudah diupdate
□ Commit sudah dibuat
```
