# Design Spec: Tombol "Bersihkan Semua Soal"

**Tanggal**: 2026-03-22
**Status**: Approved
**Scope**: exam_edit_notifier, exam_creation_notifier, QuestionSection (edit & creation)

---

## Latar Belakang

Saat ini guru harus menghapus soal satu per satu menggunakan tombol delete di setiap item soal. Jika ingin mengganti semua soal sekaligus, ini memakan banyak waktu. Fitur ini menambahkan tombol "Bersihkan Semua Soal" yang menghapus seluruh soal (PG dan essay) dalam satu aksi dengan konfirmasi dialog.

---

## Solusi

### Tombol

- Tipe: `OutlinedButton.icon` dengan warna merah (`Colors.red`)
- Label: `Bersihkan Semua Soal`
- Icon: `Icons.delete_sweep`
- Posisi: paling bawah `QuestionSection`, setelah semua `_QuestionList`
- Visibility: **hanya muncul** jika `mcQuestions.isNotEmpty || essayQuestions.isNotEmpty`

### Dialog Konfirmasi

```
Judul  : "Hapus semua soal?"
Konten : "Semua soal akan dihapus. Tindakan ini tidak bisa dibatalkan."
Tombol : [Batal]  [Hapus Semua]
```

- "Batal": `TextButton`, menutup dialog, tidak ada aksi
- "Hapus Semua": `FilledButton` warna merah, menutup dialog lalu memanggil `clearAllQuestions()`

### Method Notifier

Tambahkan `clearAllQuestions()` di kedua notifier:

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

## File yang Diubah

| File | Perubahan |
|---|---|
| `lib/screens/teacher/exam_edit/exam_edit_notifier.dart` | Tambah method `clearAllQuestions()` |
| `lib/screens/teacher/exam_creation/exam_creation_notifier.dart` | Tambah method `clearAllQuestions()` |
| `lib/screens/teacher/exam_edit/sections/questions/question_section.dart` | Tambah tombol + dialog di `QuestionSection` |
| `lib/screens/teacher/exam_creation/sections/questions/question_section.dart` | Tambah tombol + dialog di `QuestionSection` |

---

## Perubahan Detail

### 1. `exam_edit_notifier.dart`

Tambahkan method setelah `deleteEssayQuestion()`:

```dart
void clearAllQuestions() {
  state = state.copyWith(
    mcQuestions: [],
    essayQuestions: [],
    hasUnsavedData: true,
  );
}
```

### 2. `exam_creation_notifier.dart`

Tambahkan method setelah `deleteEssayQuestion()`:

```dart
void clearAllQuestions() {
  state = state.copyWith(
    mcQuestions: [],
    essayQuestions: [],
  );
}
```

**Catatan:** `ExamCreationState.hasUnsavedData` adalah computed getter (`bool get hasUnsavedData => title.isNotEmpty || ... || mcQuestions.isNotEmpty || ...`), bukan stored field. Tidak ada parameter `hasUnsavedData` di `copyWith()` — menambahkannya akan menyebabkan compile error. Setelah kedua list dikosongkan, getter otomatis mengembalikan nilai yang sesuai.

### 3. `exam_edit/sections/questions/question_section.dart`

Di class `QuestionSection`, tambahkan helper `_confirmClear()` dan tombol di Column:

```dart
class QuestionSection extends ConsumerWidget {
  final String examId;
  const QuestionSection({super.key, required this.examId});

  void _confirmClear(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus semua soal?'),
        content: const Text('Semua soal akan dihapus. Tindakan ini tidak bisa dibatalkan.'),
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examEditProvider(examId));
    final hasQuestions = state.mcQuestions.isNotEmpty || state.essayQuestions.isNotEmpty;

    return Column(
      children: [
        if (state.examType == 'multiple_choice' || state.examType == 'campuran')
          _QuestionList(...),
        if (state.examType == 'campuran') const SizedBox(height: 16),
        if (state.examType == 'essay' || state.examType == 'campuran')
          _QuestionList(...),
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
}
```

### 4. `exam_creation/sections/questions/question_section.dart`

Sama dengan perubahan di exam_edit, dengan perbedaan:
- Tidak ada parameter `examId` (exam_creation tidak menggunakan `examId`)
- Provider: `examCreationProvider` (bukan `examEditProvider(examId)`)

```dart
void _confirmClear(BuildContext context, WidgetRef ref) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus semua soal?'),
      content: const Text('Semua soal akan dihapus. Tindakan ini tidak bisa dibatalkan.'),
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

## Yang Tidak Berubah

- `_QuestionList` — tidak ada perubahan
- State struct (`ExamEditState`, `ExamCreationState`) — tidak ada field baru
- `exam_edit_screen.dart`, `exam_creation_screen.dart` — tidak ada perubahan
- Logika submit/save — tidak terpengaruh

---

## Edge Cases

- **Tipe ujian `multiple_choice`**: hanya `mcQuestions` yang diisi, `essayQuestions` selalu kosong. `clearAllQuestions()` tetap benar (set keduanya ke `[]`)
- **Tipe ujian `essay`**: sama, hanya `essayQuestions` yang diisi
- **Tipe ujian `campuran`**: keduanya bisa terisi, keduanya dibersihkan sekaligus
- **Tombol tidak muncul saat soal sudah kosong**: visibility check `hasQuestions` mencegah double-clear yang tidak perlu
