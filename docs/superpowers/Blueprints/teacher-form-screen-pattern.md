# Blueprint: Teacher Form Screen Pattern

**Berlaku untuk**: Semua halaman form guru di CBT System (exam_edit, exam_creation, dan halaman serupa di masa depan)

**Dibuat**: 2026-03-22

---

## Tujuan Blueprint Ini

Blueprint ini mendokumentasikan pola standar untuk halaman form guru agar semua implementasi konsisten. Baca ini sebelum membuat atau memodifikasi teacher form screen.

---

## 1. Struktur Folder

Setiap teacher form screen yang kompleks menggunakan feature folder:

```
lib/screens/teacher/<feature_name>/
├── <feature_name>_screen.dart        ← UI utama (ConsumerStatefulWidget)
├── <feature_name>_notifier.dart      ← State management (StateNotifier)
└── sections/
    ├── basic_info_section.dart
    ├── config_section.dart
    ├── schedule_section.dart
    ├── settings_section.dart
    ├── status_indicator_section.dart
    └── questions/
        ├── question_section.dart
        ├── mc_question_dialog.dart
        └── essay_question_dialog.dart
```

Jika halaman hanya memiliki 1-2 section atau form sangat sederhana, tidak perlu subfolder — cukup satu file screen.

---

## 2. State Management

**Pattern wajib**: `ConsumerStatefulWidget` + Riverpod `StateNotifierProvider`

```dart
// Notifier
final featureProvider = StateNotifierProvider.autoDispose<FeatureNotifier, FeatureState>(
  (ref) => FeatureNotifier(ref),
);

// State
class FeatureState {
  final String someField;
  final bool hasUnsavedData;
  // ...

  const FeatureState({required this.someField, this.hasUnsavedData = false});

  // copyWith dengan sentinel pattern untuk nullable fields
  FeatureState copyWith({
    String? someField,
    bool? hasUnsavedData,
    Object? nullableField = _keep,
  }) {
    return FeatureState(
      someField: someField ?? this.someField,
      hasUnsavedData: hasUnsavedData ?? this.hasUnsavedData,
      nullableField: nullableField == _keep
          ? this.nullableField
          : nullableField as DateTime?,
    );
  }
}

const _keep = Object();
```

**Cara pakai di screen:**
- `ref.watch(featureProvider)` — untuk membaca state reaktif (rebuild saat berubah)
- `ref.read(featureProvider.notifier)` — untuk memanggil method (di dalam callback/handler)

---

## 3. Navigasi — Aturan `push` vs `go`

### Prinsip Dasar

| Situasi | Gunakan | Alasan |
|---|---|---|
| Parent membuka form screen | `context.push()` | Menambah entry ke GoRouter stack → `pop()` bisa bekerja |
| Form screen setelah save | `context.go()` | Clean navigation, tidak perlu history sebelumnya |
| Form screen cancel/back | `_goBack()` helper | Defensive: cek stack dulu, fallback jika kosong |
| Kembali ke list dari detail | `context.go()` | Intentional — detail tidak punya stack entry |

### Kenapa ini penting?

GoRouter **tidak punya history stack** jika halaman dibuka via `context.go()` atau via URL langsung (deep link, browser reload). Jika `context.pop()` dipanggil saat stack kosong → `GoError: There is nothing to pop`.

Solusi kombinasi:
1. **Parent pakai `context.push()`** → stack terisi untuk flow normal
2. **Child pakai defensive pop** → aman untuk akses langsung via URL

---

## 4. Defensive Pop Helper — `_goBack()`

Setiap teacher form screen **wajib** memiliki helper ini:

```dart
// exam_edit_screen.dart — fallback ke exam detail
void _goBack() {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/teacher/exams/${widget.examId}');  // sesuaikan dengan halaman parent
  }
}

// exam_creation_screen.dart — fallback ke exams list
void _goBack() {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/teacher/exams');  // sesuaikan dengan halaman parent
  }
}
```

**Aturan fallback route:**
- Pilih halaman yang **semantically tepat** sebagai parent — biasanya halaman list atau dashboard
- Jika halaman bisa dibuka dari beberapa tempat (exams list & dashboard), pilih halaman yang paling relevan

---

## 5. Responsive Back Button di AppBar

Tombol back di AppBar **hanya ditampilkan di mobile** (width < 768px). Di desktop, guru menggunakan tombol "Batal" di actions AppBar.

```dart
AppBar(
  automaticallyImplyLeading: false,  // wajib — tanpa ini Flutter auto-inject back button saat stack terisi
  leading: MediaQuery.of(context).size.width < 768
      ? IconButton(
          onPressed: _handleBack,
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
        )
      : null,
  title: const Text('Judul Halaman'),
  actions: [
    // Tombol "Batal" di actions SELALU ditampilkan (mobile & desktop)
    TextButton(
      onPressed: _handleBack,
      child: const Text('Batal'),
    ),
    // Tombol Save/Submit
    ElevatedButton(
      onPressed: _handleSubmit,
      child: const Text('Simpan'),
    ),
  ],
),
```

**Breakpoint 768** — konsisten di seluruh proyek. Jangan gunakan nilai lain.

---

## 6. `_handleBack()` — Back Handler dengan Unsaved Data Warning

Back handler harus memeriksa unsaved data sebelum menutup halaman:

```dart
// Async (exam_edit pattern) — jika menggunakan await showDialog
Future<void> _handleBack() async {
  final hasUnsaved = ref.read(featureProvider).hasUnsavedData;
  if (!hasUnsaved) {
    _goBack();
    return;
  }
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Ada perubahan yang belum disimpan'),
      content: const Text('Yakin ingin keluar? Perubahan akan hilang.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(ctx);
            _goBack();  // gunakan _goBack(), bukan context.pop() langsung
          },
          child: const Text('Keluar'),
        ),
      ],
    ),
  );
}

// Sync (exam_creation pattern)
void _handleBack() {
  final hasData = ref.read(featureProvider).hasUnsavedData;
  if (!hasData) {
    _goBack();
    return;
  }
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      // ...sama seperti di atas...
    ),
  );
}
```

---

## 7. `PopScope` — Android Hardware Back Button

Setiap teacher form screen **wajib** menggunakan `PopScope` untuk mengintersep hardware back button di Android:

```dart
@override
Widget build(BuildContext context) {
  return PopScope(
    canPop: false,  // selalu false — kita handle sendiri
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) {
        _handleBack();  // delegasikan ke handler yang sudah punya unsaved data check
      }
    },
    child: Scaffold(
      appBar: AppBar(...),
      body: ...,
    ),
  );
}
```

**Catatan**: `canPop: false` tetap diperlukan meski parent kini menggunakan `context.push()`. Ini memastikan unsaved data warning muncul saat hardware back ditekan, bukan langsung pop.

---

## 8. `_handleSubmit()` — Navigasi Setelah Save

Gunakan `context.go()` setelah berhasil save — ini adalah clean navigation:

```dart
// Form edit → navigasi ke detail item yang diedit
void _handleSubmit() async {
  // ... save logic ...
  if (mounted) {
    context.go('/teacher/exams/${widget.examId}');  // go, bukan push
  }
}

// Form creation → navigasi ke list atau dashboard
void _handleSubmit() async {
  // ... save logic ...
  if (mounted) {
    context.go('/teacher/dashboard');  // atau '/teacher/exams'
  }
}
```

`context.go()` setelah save menggantikan seluruh stack — tidak ada stack accumulation yang perlu dikhawatirkan.

---

## 9. Checklist Implementasi

Saat membuat teacher form screen baru, pastikan:

- [ ] Parent screen menggunakan `context.push()` saat membuka form screen
- [ ] Form screen memiliki `_goBack()` helper dengan fallback route yang tepat
- [ ] Form screen memiliki `_handleBack()` yang memeriksa `hasUnsavedData`
- [ ] `PopScope(canPop: false)` membungkus Scaffold
- [ ] `automaticallyImplyLeading: false` di AppBar
- [ ] AppBar back button hanya muncul saat `width < 768`
- [ ] Tombol "Batal" di AppBar actions selalu ditampilkan
- [ ] `_handleSubmit()` menggunakan `context.go()` untuk navigasi setelah save
- [ ] Notifier menggunakan `autoDispose`

---

## Referensi

- Implementasi referensi: `lib/screens/teacher/exam_edit/exam_edit_screen.dart`
- Implementasi referensi: `lib/screens/teacher/exam_creation/exam_creation_screen.dart`
- State management referensi: `lib/screens/teacher/exam_edit/exam_edit_notifier.dart`
- GoRouter docs: https://pub.dev/packages/go_router
