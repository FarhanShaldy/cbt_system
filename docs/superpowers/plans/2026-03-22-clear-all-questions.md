# Bersihkan Semua Soal Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tambahkan tombol "Bersihkan Semua Soal" di footer QuestionSection yang menghapus seluruh soal (PG + essay) sekaligus via dialog konfirmasi.

**Architecture:** Method `clearAllQuestions()` ditambahkan ke kedua notifier. UI tombol ditambahkan di `QuestionSection` (bukan `_QuestionList`) karena tombol berlaku untuk semua tipe soal sekaligus. Tombol hanya muncul jika ada minimal 1 soal.

**Tech Stack:** Flutter, Riverpod 2.4.9 (StateNotifier + ConsumerWidget)

**Spec:** `docs/superpowers/specs/2026-03-22-clear-all-questions-design.md`

---

## File yang Diubah

| File | Perubahan |
|---|---|
| `lib/screens/teacher/exam_edit/exam_edit_notifier.dart` | Tambah `clearAllQuestions()` setelah baris 376 |
| `lib/screens/teacher/exam_creation/exam_creation_notifier.dart` | Tambah `clearAllQuestions()` setelah baris 549 |
| `lib/screens/teacher/exam_edit/sections/questions/question_section.dart` | Tambah `_confirmClear()` + tombol di `QuestionSection.build()` |
| `lib/screens/teacher/exam_creation/sections/questions/question_section.dart` | Tambah `_confirmClear()` + tombol di `QuestionSection.build()` |
| `test/exam_edit_notifier_test.dart` | Tambah test untuk `clearAllQuestions()` via `ExamEditState.copyWith()` |

---

## Task 1: `clearAllQuestions()` di `exam_edit_notifier.dart` + unit test

**Files:**
- Modify: `lib/screens/teacher/exam_edit/exam_edit_notifier.dart:376-377`
- Modify: `test/exam_edit_notifier_test.dart`

### Konteks

`ExamEditState` menyimpan `mcQuestions` dan `essayQuestions` sebagai `List<Map<String,dynamic>>` dan `hasUnsavedData` sebagai stored field. `copyWith()` menerima ketiga field ini sebagai parameter. Method baru `clearAllQuestions()` cukup satu baris `copyWith`.

---

- [ ] **Step 1: Tulis failing test terlebih dahulu**

Buka `test/exam_edit_notifier_test.dart`. Tambahkan test group baru di bawah test yang sudah ada:

```dart
group('clearAllQuestions', () {
  const examId = 'test-exam-id';

  test('clearAllQuestions: mcQuestions dan essayQuestions dikosongkan', () {
    final initial = ExamEditState(
      examId: examId,
      mcQuestions: [
        {'question_text': 'Soal PG 1', 'options': [], 'correct_answer': 'A'},
      ],
      essayQuestions: [
        {'question_text': 'Soal Essay 1'},
      ],
      hasUnsavedData: false,
    );

    final cleared = initial.copyWith(
      mcQuestions: [],
      essayQuestions: [],
      hasUnsavedData: true,
    );

    expect(cleared.mcQuestions, isEmpty);
    expect(cleared.essayQuestions, isEmpty);
    expect(cleared.hasUnsavedData, isTrue);
  });

  test('clearAllQuestions: jika sudah kosong, tetap kosong', () {
    final initial = ExamEditState(
      examId: examId,
      mcQuestions: const [],
      essayQuestions: const [],
      hasUnsavedData: false,
    );

    final cleared = initial.copyWith(
      mcQuestions: [],
      essayQuestions: [],
      hasUnsavedData: true,
    );

    expect(cleared.mcQuestions, isEmpty);
    expect(cleared.essayQuestions, isEmpty);
    expect(cleared.hasUnsavedData, isTrue);
  });
});
```

---

- [ ] **Step 2: Jalankan test — pastikan PASS**

Test ini menggunakan `ExamEditState.copyWith()` langsung (bukan notifier) karena notifier membutuhkan Supabase client. Ini adalah pola yang sudah digunakan di test file ini.

```bash
cd E:/Kuliah/Repo/cbt_system
flutter test test/exam_edit_notifier_test.dart --reporter expanded
```

Expected: semua test PASS (termasuk test yang sudah ada sebelumnya).

---

- [ ] **Step 3: Tambahkan `clearAllQuestions()` di notifier**

Di `lib/screens/teacher/exam_edit/exam_edit_notifier.dart`, tambahkan method setelah `deleteEssayQuestion()` (setelah baris 376), sebelum komentar `// ── Submit ──`:

```dart
void clearAllQuestions() {
  state = state.copyWith(
    mcQuestions: [],
    essayQuestions: [],
    hasUnsavedData: true,
  );
}
```

---

- [ ] **Step 4: Verifikasi method ada dan tidak ada typo**

```bash
grep -n "clearAllQuestions" lib/screens/teacher/exam_edit/exam_edit_notifier.dart
```

Expected: 1 baris output menunjukkan definisi method.

---

- [ ] **Step 5: Commit**

```bash
git add lib/screens/teacher/exam_edit/exam_edit_notifier.dart \
        test/exam_edit_notifier_test.dart
git commit -m "feat: tambah clearAllQuestions() di exam_edit_notifier"
```

---

## Task 2: `clearAllQuestions()` di `exam_creation_notifier.dart`

**Files:**
- Modify: `lib/screens/teacher/exam_creation/exam_creation_notifier.dart:549-550`

### Konteks

`ExamCreationState.hasUnsavedData` adalah **computed getter** (`bool get hasUnsavedData => title.isNotEmpty || ... || mcQuestions.isNotEmpty || ...`), bukan stored field. Jangan tambahkan `hasUnsavedData: true` ke `copyWith()` — tidak ada parameter tersebut dan akan menyebabkan compile error. Cukup kosongkan kedua list.

---

- [ ] **Step 1: Tambahkan `clearAllQuestions()` di notifier**

Di `lib/screens/teacher/exam_creation/exam_creation_notifier.dart`, tambahkan method setelah `deleteEssayQuestion()` (setelah baris 549), sebelum komentar `// ========= GROUP: File Upload =========`:

```dart
void clearAllQuestions() {
  state = state.copyWith(
    mcQuestions: [],
    essayQuestions: [],
  );
}
```

---

- [ ] **Step 2: Verifikasi method ada**

```bash
grep -n "clearAllQuestions" lib/screens/teacher/exam_creation/exam_creation_notifier.dart
```

Expected: 1 baris output.

---

- [ ] **Step 3: Verifikasi tidak ada `hasUnsavedData` di method baru**

```bash
grep -A5 "void clearAllQuestions" lib/screens/teacher/exam_creation/exam_creation_notifier.dart
```

Expected: output method TIDAK mengandung `hasUnsavedData`.

---

- [ ] **Step 4: Pastikan app masih compile**

```bash
flutter analyze lib/screens/teacher/exam_creation/exam_creation_notifier.dart
```

Expected: `No issues found!` atau hanya info (bukan error).

---

- [ ] **Step 5: Commit**

```bash
git add lib/screens/teacher/exam_creation/exam_creation_notifier.dart
git commit -m "feat: tambah clearAllQuestions() di exam_creation_notifier"
```

---

## Task 3: Tombol + dialog di `exam_edit` QuestionSection

**Files:**
- Modify: `lib/screens/teacher/exam_edit/sections/questions/question_section.dart`

### Konteks

`QuestionSection` adalah `ConsumerWidget` dengan parameter `examId`. Di `build()`, ia merender Column berisi `_QuestionList` untuk MC dan/atau essay tergantung `examType`. Tombol baru ditambahkan di bawah semua `_QuestionList`, hanya jika ada soal.

`_QuestionList` adalah private widget — jangan modifikasi. Tombol dan dialog ada di `QuestionSection` level.

**Penting — anti-pattern yang harus dihindari:** Jangan simpan `WidgetRef` sebagai field constructor di `_QuestionList`. `ConsumerWidget` menerima `ref` segar di setiap `build()`. Komentar di file sudah memperingatkan ini.

---

- [ ] **Step 1: Tambahkan method `_confirmClear()` di `QuestionSection`**

Di class `QuestionSection` (bukan `_QuestionList`), tambahkan method sebelum `@override Widget build(...)`:

```dart
void _confirmClear(BuildContext context, WidgetRef ref) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus semua soal?'),
      content: const Text(
          'Semua soal akan dihapus. Tindakan ini tidak bisa dibatalkan.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () {
            Navigator.pop(ctx);
            ref.read(examEditProvider(examId).notifier).clearAllQuestions();
          },
          child: const Text('Hapus Semua'),
        ),
      ],
    ),
  );
}
```

---

- [ ] **Step 2: Tambahkan tombol di `build()` — bawah Column**

Di `build()` method `QuestionSection`, tambahkan variabel `hasQuestions` dan kondisional tombol di akhir children Column:

```dart
@override
Widget build(BuildContext context, WidgetRef ref) {
  final state = ref.watch(examEditProvider(examId));
  final bool hasQuestions =
      state.mcQuestions.isNotEmpty || state.essayQuestions.isNotEmpty;

  return Column(
    children: [
      if (state.examType == 'multiple_choice' || state.examType == 'campuran')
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
      if (hasQuestions) ...[
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => _confirmClear(context, ref),
          icon: const Icon(Icons.delete_sweep, color: Colors.red),
          label: const Text(
            'Bersihkan Semua Soal',
            style: TextStyle(color: Colors.red),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Colors.red),
          ),
        ),
      ],
    ],
  );
}
```

---

- [ ] **Step 3: Verifikasi tidak ada import baru yang diperlukan**

`Colors` sudah tersedia dari `package:flutter/material.dart` yang sudah di-import. Tidak perlu import tambahan.

```bash
flutter analyze lib/screens/teacher/exam_edit/sections/questions/question_section.dart
```

Expected: `No issues found!`

---

- [ ] **Step 4: Commit**

```bash
git add lib/screens/teacher/exam_edit/sections/questions/question_section.dart
git commit -m "feat: tombol Bersihkan Semua Soal di exam_edit QuestionSection"
```

---

## Task 4: Tombol + dialog di `exam_creation` QuestionSection

**Files:**
- Modify: `lib/screens/teacher/exam_creation/sections/questions/question_section.dart`

### Konteks

Sama dengan Task 3, tapi:
- `QuestionSection` tidak punya parameter `examId`
- Provider: `examCreationProvider` (bukan `examEditProvider(examId)`)
- `_QuestionList` tidak punya parameter `examId`

---

- [ ] **Step 1: Tambahkan method `_confirmClear()` di `QuestionSection`**

```dart
void _confirmClear(BuildContext context, WidgetRef ref) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus semua soal?'),
      content: const Text(
          'Semua soal akan dihapus. Tindakan ini tidak bisa dibatalkan.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () {
            Navigator.pop(ctx);
            ref.read(examCreationProvider.notifier).clearAllQuestions();
          },
          child: const Text('Hapus Semua'),
        ),
      ],
    ),
  );
}
```

---

- [ ] **Step 2: Tambahkan `hasQuestions` dan tombol di `build()`**

```dart
@override
Widget build(BuildContext context, WidgetRef ref) {
  final state = ref.watch(examCreationProvider);
  final bool hasQuestions =
      state.mcQuestions.isNotEmpty || state.essayQuestions.isNotEmpty;

  return Column(
    children: [
      if (state.examType == 'multiple_choice' || state.examType == 'campuran')
        _QuestionList(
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
          title: 'Soal Essay',
          icon: Icons.edit_note,
          questions: state.essayQuestions,
          isMC: false,
          showWeight: state.examType == 'campuran',
          weight: 100 - state.mcWeight,
          isWeightReadOnly: true,
        ),
      if (hasQuestions) ...[
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => _confirmClear(context, ref),
          icon: const Icon(Icons.delete_sweep, color: Colors.red),
          label: const Text(
            'Bersihkan Semua Soal',
            style: TextStyle(color: Colors.red),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Colors.red),
          ),
        ),
      ],
    ],
  );
}
```

---

- [ ] **Step 3: Analyze**

```bash
flutter analyze lib/screens/teacher/exam_creation/sections/questions/question_section.dart
```

Expected: `No issues found!`

---

- [ ] **Step 4: Commit**

```bash
git add lib/screens/teacher/exam_creation/sections/questions/question_section.dart
git commit -m "feat: tombol Bersihkan Semua Soal di exam_creation QuestionSection"
```

---

## Verifikasi Manual (Setelah Semua Task Selesai)

Jalankan app dan verifikasi:

- [ ] **Skenario 1 — Tombol muncul saat ada soal:** Tambah minimal 1 soal di exam_edit → scroll ke bawah QuestionSection → tombol merah "Bersihkan Semua Soal" muncul
- [ ] **Skenario 2 — Tombol tidak muncul saat kosong:** Buka exam baru tanpa soal → tombol tidak muncul
- [ ] **Skenario 3 — Dialog konfirmasi:** Klik tombol → dialog "Hapus semua soal?" muncul → klik "Batal" → dialog tutup, soal tetap ada
- [ ] **Skenario 4 — Hapus semua:** Klik tombol → dialog → klik "Hapus Semua" → semua soal hilang → tombol menghilang
- [ ] **Skenario 5 — Tipe campuran:** Tambah soal PG dan essay → klik "Bersihkan Semua Soal" → keduanya terhapus sekaligus
- [ ] **Skenario 6 — exam_creation:** Sama dengan skenario 1-5 di halaman buat ujian
