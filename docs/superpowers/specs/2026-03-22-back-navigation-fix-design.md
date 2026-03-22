# Design Spec: Back Navigation Fix — Defensive Pop + Desktop Back Button

**Tanggal**: 2026-03-22
**Status**: Approved
**Scope**: exam_edit_screen, exam_creation_screen, exams_screen, dashboard_screen, exam_detail_screen

---

## Latar Belakang

Dua masalah ditemukan pada halaman edit dan creation ujian guru:

1. **"Nothing to pop" error** — `context.pop()` melempar `GoError` di web (Chrome) karena GoRouter tidak punya history stack saat halaman diakses langsung via URL atau via `context.go()`. Error ini juga berpotensi terjadi di Android jika navigasi awal menggunakan `context.go()`.

2. **Tombol kembali selalu muncul di desktop** — `exam_edit_screen.dart` selalu menampilkan tombol back di AppBar tanpa memperhatikan ukuran layar. Di web/desktop, tombol ini tidak diperlukan karena guru menggunakan tombol "Batal" atau browser navigation. `exam_creation_screen.dart` sudah menangani ini dengan benar (`width < 768`).

---

## Solusi

### Strategi: Defensive Pop + `context.push()`

Kombinasi dua pendekatan:

1. **Parent screens menggunakan `context.push()`** — saat membuka edit/creation screen, parent screen menggunakan `context.push()` agar GoRouter memiliki history stack. Ini memungkinkan `context.pop()` bekerja dengan benar di Android maupun web (untuk flow normal).

2. **Child screens menggunakan defensive pop** — `_handleBack()` memeriksa `context.canPop()` sebelum memanggil `context.pop()`. Jika tidak ada yang bisa di-pop (direct URL access, deep link), fallback ke `context.go(parentRoute)`. Ini memastikan tidak ada error di kondisi apapun.

### Mengapa kombinasi keduanya?

- `context.push()` saja: tidak cukup untuk kasus akses langsung via URL (tidak ada stack)
- Defensive pop saja: bekerja, tapi back animation kurang natural di Android
- Kombinasi: bekerja optimal di semua kondisi

### Tidak ada stale data concern

- Jika user **save** → `_handleSubmit()` menggunakan `context.go()` ke exam_detail (fresh rebuild) ✅
- Jika user **cancel** → pop kembali ke parent, tapi data tidak berubah karena tidak ada yang disimpan ✅

---

## File yang Diubah

| File | Perubahan |
|---|---|
| `lib/screens/teacher/exam_edit/exam_edit_screen.dart` | Defensive pop di `_handleBack()` + hide back button di desktop |
| `lib/screens/teacher/exam_creation/exam_creation_screen.dart` | Defensive pop di `_handleBack()` |
| `lib/screens/teacher/exams_screen.dart` | 4 panggilan `go` → `push` (3x create, 1x edit) |
| `lib/screens/teacher/dashboard_screen.dart` | 2 panggilan `go` → `push` (2x create) |
| `lib/screens/teacher/exam_detail_screen.dart` | 1 panggilan `go` → `push` (1x edit) |

---

## Perubahan Detail

### 1. `exam_edit_screen.dart`

**A. `_handleBack()` — defensive pop:**

```dart
// SEBELUM
Future<void> _handleBack() async {
  final hasUnsaved = ref.read(examEditProvider(widget.examId)).hasUnsavedData;
  if (!hasUnsaved) {
    context.pop();
    return;
  }
  await showDialog<void>(
    ...
    actions: [
      TextButton(onPressed: () => Navigator.pop(ctx), ...),
      ElevatedButton(
        onPressed: () {
          Navigator.pop(ctx);
          context.pop();  // ← perlu defensive
        },
        ...
      ),
    ],
  );
}

// SESUDAH
Future<void> _handleBack() async {
  final hasUnsaved = ref.read(examEditProvider(widget.examId)).hasUnsavedData;
  if (!hasUnsaved) {
    _goBack();
    return;
  }
  await showDialog<void>(
    ...
    actions: [
      TextButton(onPressed: () => Navigator.pop(ctx), ...),
      ElevatedButton(
        onPressed: () {
          Navigator.pop(ctx);
          _goBack();  // ← gunakan helper
        },
        ...
      ),
    ],
  );
}

// Helper baru — extracted untuk menghindari duplikasi
void _goBack() {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/teacher/exams/${widget.examId}');
  }
}
```

**B. AppBar leading — hide back button di desktop:**

```dart
// SEBELUM
leading: IconButton(
  onPressed: _handleBack,
  icon: const Icon(Icons.arrow_back),
  tooltip: 'Kembali',
),

// SESUDAH
automaticallyImplyLeading: false,
leading: MediaQuery.of(context).size.width < 768
    ? IconButton(
        onPressed: _handleBack,
        icon: const Icon(Icons.arrow_back),
        tooltip: 'Kembali',
      )
    : null,
```

`automaticallyImplyLeading: false` wajib ditambahkan karena setelah parent screen menggunakan `context.push()`, GoRouter stack terisi dan Flutter akan otomatis menampilkan back button via `automaticallyImplyLeading: true` (default) meski `leading: null`. Tanpa flag ini, tombol back tetap muncul di desktop.

Breakpoint `768` konsisten dengan `exam_creation_screen.dart`.

---

### 2. `exam_creation_screen.dart`

**`_handleBack()` — defensive pop:**

```dart
// SEBELUM
void _handleBack() {
  final hasData = ref.read(examCreationProvider).hasUnsavedData;
  if (!hasData) {
    context.pop();
    return;
  }
  showDialog(
    ...
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), ...),
      FilledButton(
        onPressed: () {
          Navigator.pop(context);
          context.pop();  // ← perlu defensive
        },
        ...
      ),
    ],
  );
}

// SESUDAH
void _handleBack() {
  final hasData = ref.read(examCreationProvider).hasUnsavedData;
  if (!hasData) {
    _goBack();
    return;
  }
  showDialog(
    ...
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), ...),
      FilledButton(
        onPressed: () {
          Navigator.pop(context);
          _goBack();
        },
        ...
      ),
    ],
  );
}

void _goBack() {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/teacher/exams');
  }
}
```

**AppBar — `automaticallyImplyLeading: false`:**

Tambahkan pada AppBar di `exam_creation_screen.dart` (AppBar leading sudah responsive sejak sebelumnya):

```dart
AppBar(
  title: const Text('Buat Ujian Baru'),
  automaticallyImplyLeading: false,  // ← tambahkan ini
  leading: MediaQuery.of(context).size.width < 768 ? IconButton(...) : null,
  ...
)
```

Alasan sama dengan `exam_edit_screen.dart`: setelah parent pakai `context.push()`, stack terisi dan Flutter auto-inject back button jika `automaticallyImplyLeading` tidak di-set `false`.

---

### 3. `exams_screen.dart`

Tiga lokasi navigasi ke create screen dan satu ke edit screen:

```dart
// Baris 503 — SEBELUM
onPressed: () => context.go('/teacher/exams/create'),
// SESUDAH
onPressed: () => context.push('/teacher/exams/create'),

// Baris 519 — SEBELUM
onPressed: () => context.go('/teacher/exams/create'),
// SESUDAH
onPressed: () => context.push('/teacher/exams/create'),

// Baris 610 — SEBELUM
onPressed: () => context.go('/teacher/exams/create'),
// SESUDAH
onPressed: () => context.push('/teacher/exams/create'),

// Baris 940 — SEBELUM
context.go('/teacher/exams/$examId/edit');
// SESUDAH
context.push('/teacher/exams/$examId/edit');
```

---

### 4. `dashboard_screen.dart`

```dart
// Baris 306 — SEBELUM
() => context.go('/teacher/exams/create'),
// SESUDAH
() => context.push('/teacher/exams/create'),

// Baris 472 — SEBELUM
onPressed: () => context.go('/teacher/exams/create'),
// SESUDAH
onPressed: () => context.push('/teacher/exams/create'),
```

---

### 5. `exam_detail_screen.dart`

```dart
// Baris 270 — SEBELUM
onPressed: () => context.go('/teacher/exams/${widget.examId}/edit'),
// SESUDAH
onPressed: () => context.push('/teacher/exams/${widget.examId}/edit'),
```

---

## Yang Tidak Berubah

- `_handleSubmit()` di `exam_edit_screen.dart` tetap menggunakan `context.go('/teacher/exams/${widget.examId}')` — setelah save, navigasi ke exam_detail adalah clean navigation. Entry exam_detail yang ada di push stack dibuang secara otomatis karena `go()` menggantikan seluruh stack — tidak ada stack accumulation.
- `_handleSubmit()` di `exam_creation_screen.dart` tetap menggunakan `context.go('/teacher/dashboard')` — setelah ujian dibuat, guru diarahkan ke dashboard (bukan ke exam_detail).
- `PopScope` di kedua screen tetap menggunakan `canPop: false` — tetap mencegah pop default dan meneruskan ke `_handleBack()`
- Admin exam edit screen (`admin_exam_edit_screen.dart`) — tidak diubah, bukan bagian dari scope ini
- Breakpoint desktop/mobile: `768px` — konsisten dengan `exam_creation_screen.dart` yang sudah ada

---

## Out of Scope

- Admin screens — tidak diubah
- Student screens — tidak diubah
- Stale data refresh saat kembali ke parent — tidak diperlukan (cancel tidak mengubah data)
- Browser back button behavior — tidak dikontrol (native browser, di luar scope GoRouter)
- `exam_detail_screen.dart` baris 263 (back button di AppBar detail screen) — tombol ini menggunakan `context.go('/teacher/exams')` secara **sengaja**: exam_detail selalu diakses via `context.go()` dari exams list, bukan via `push`, sehingga tidak punya entry di GoRouter stack. Menggunakan `context.go('/teacher/exams')` adalah correct behavior dan tidak perlu defensive treatment.
- Fallback route `_goBack()` di `exam_creation_screen.dart` di-hardcode ke `/teacher/exams` — ini tepat karena direct URL access tidak memiliki origin semantik yang dapat dilacak. Baik dari dashboard maupun exams list, fallback ke exams list adalah halaman yang relevan.
- `PopScope(canPop: false)` tidak perlu diubah — dengan `context.push()` yang kini mengisi GoRouter stack, `context.canPop()` akan mengembalikan `true` pada Android. `PopScope` tetap mengintersep hardware back button dan meneruskannya ke `_handleBack()`, yang sekarang akan memanggil `context.pop()` dengan benar.
