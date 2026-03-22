# Back Navigation Fix Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix `GoError: There is nothing to pop` on web/Chrome dan sembunyikan back button di desktop mode untuk exam_edit dan exam_creation screen.

**Architecture:** Kombinasi dua perubahan: (1) parent screens ganti `context.go()` → `context.push()` agar GoRouter stack terisi, (2) child screens tambah `_goBack()` helper dengan defensive pop (`context.canPop() ? pop : go(fallback)`) sebagai safety net untuk akses langsung via URL. Exam_edit_screen juga mendapat fix responsive back button (hanya tampil di mobile, width < 768).

**Tech Stack:** Flutter 3.x, GoRouter 12.1.3, Riverpod 2.4.9

**Spec:** `docs/superpowers/specs/2026-03-22-back-navigation-fix-design.md`
**Blueprint:** `docs/superpowers/Blueprints/teacher-form-screen-pattern.md`

---

## File yang Diubah

| File | Perubahan |
|---|---|
| `lib/screens/teacher/exam_edit/exam_edit_screen.dart` | Tambah `_goBack()`, defensive pop di `_handleBack()`, responsive back button di AppBar |
| `lib/screens/teacher/exam_creation/exam_creation_screen.dart` | Tambah `_goBack()`, defensive pop di `_handleBack()` |
| `lib/screens/teacher/exams_screen.dart` | Baris 503, 519, 610: `go` → `push`; Baris 940: `go` → `push` di `_navigateToEdit()` |
| `lib/screens/teacher/dashboard_screen.dart` | Baris 306, 472: `go` → `push` |
| `lib/screens/teacher/exam_detail_screen.dart` | Baris 270: `go` → `push` |

---

## Task 1: Fix `exam_edit_screen.dart` — `_goBack()` helper + responsive AppBar

**Files:**
- Modify: `lib/screens/teacher/exam_edit/exam_edit_screen.dart:37-93`

### Konteks

Halaman ini menggunakan `context.pop()` langsung di `_handleBack()` (baris 41 dan 59) tanpa cek stack. Di web, jika halaman dibuka via URL langsung, stack kosong → `GoError`. AppBar juga selalu menampilkan back button (baris 89-93) tanpa cek lebar layar.

---

- [ ] **Step 1: Tambah `_goBack()` helper**

Tambahkan method berikut setelah closing brace `_handleBack()` (setelah baris 66):

```dart
void _goBack() {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/teacher/exams/${widget.examId}');
  }
}
```

Posisi tepat: antara `_handleBack()` (baris 37-66) dan `_handleSubmit()` (baris 68).

---

- [ ] **Step 2: Ganti `context.pop()` di `_handleBack()` dengan `_goBack()`**

Di dalam `_handleBack()` (baris 37-66), ganti **dua** panggilan `context.pop()`:

```dart
// SEBELUM (baris 41)
if (!hasUnsaved) {
  context.pop();
  return;
}

// SESUDAH
if (!hasUnsaved) {
  _goBack();
  return;
}
```

```dart
// SEBELUM (baris 58-59)
onPressed: () {
  Navigator.pop(ctx); // tutup dialog
  context.pop();      // pop screen
},

// SESUDAH
onPressed: () {
  Navigator.pop(ctx);
  _goBack();
},
```

---

- [ ] **Step 3: Buat AppBar leading responsive (width < 768) + nonaktifkan automaticallyImplyLeading**

Ganti blok AppBar (area `leading:`) — tambahkan `automaticallyImplyLeading: false` DAN ganti `leading:`:

```dart
// SEBELUM
AppBar(
  title: const Text('Edit Ujian'),
  leading: IconButton(
    onPressed: _handleBack,
    icon: const Icon(Icons.arrow_back),
    tooltip: 'Kembali',
  ),
  ...
)

// SESUDAH
AppBar(
  title: const Text('Edit Ujian'),
  automaticallyImplyLeading: false,
  leading: MediaQuery.of(context).size.width < 768
      ? IconButton(
          onPressed: _handleBack,
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
        )
      : null,
  ...
)
```

**Mengapa `automaticallyImplyLeading: false` diperlukan:** Setelah parent screen menggunakan `context.push()`, GoRouter stack terisi dan Flutter otomatis menampilkan back button via `automaticallyImplyLeading: true` (default AppBar) meski `leading: null`. Tanpa flag ini, tombol back tetap muncul di desktop.

---

- [ ] **Step 4: Verifikasi tidak ada `context.pop()` sisa di file ini**

Jalankan:
```bash
grep -n "context\.pop()" lib/screens/teacher/exam_edit/exam_edit_screen.dart
```
Expected: tidak ada output (semua sudah diganti dengan `_goBack()`).

---

- [ ] **Step 5: Commit**

```bash
git add lib/screens/teacher/exam_edit/exam_edit_screen.dart
git commit -m "fix: defensive pop dan responsive back button di exam_edit_screen"
```

---

## Task 2: Fix `exam_creation_screen.dart` — `_goBack()` helper

**Files:**
- Modify: `lib/screens/teacher/exam_creation/exam_creation_screen.dart:108-134`

### Konteks

`_handleBack()` di baris 108-134 menggunakan `context.pop()` langsung di dua tempat (baris 111 dan 127). Tidak ada cek `canPop()`. `exam_creation_screen` sudah memiliki responsive back button yang benar (baris 46-51), jadi hanya perlu fix defensive pop.

---

- [ ] **Step 1: Tambah `_goBack()` helper setelah `_handleBack()`**

Tambahkan method berikut setelah closing brace `_handleBack()` (setelah baris 134, sebelum `_handleSubmit()`):

```dart
void _goBack() {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/teacher/exams');
  }
}
```

Fallback ke `/teacher/exams` karena exam_creation bisa dibuka dari exams_screen maupun dashboard_screen — exams list adalah halaman yang paling relevan.

---

- [ ] **Step 2: Ganti `context.pop()` di `_handleBack()` dengan `_goBack()`**

Di dalam `_handleBack()` (baris 108-134), ganti **dua** panggilan `context.pop()`:

```dart
// SEBELUM (baris 111)
if (!hasData) {
  context.pop();
  return;
}

// SESUDAH
if (!hasData) {
  _goBack();
  return;
}
```

```dart
// SEBELUM (baris 126-127)
onPressed: () {
  Navigator.pop(context);
  context.pop();
},

// SESUDAH
onPressed: () {
  Navigator.pop(context);
  _goBack();
},
```

---

- [ ] **Step 3: Tambahkan `automaticallyImplyLeading: false` di AppBar**

`exam_creation_screen.dart` sudah memiliki responsive leading yang benar, tapi perlu `automaticallyImplyLeading: false` agar Flutter tidak auto-inject back button saat stack terisi:

```dart
// Tambahkan di AppBar (setelah title:)
automaticallyImplyLeading: false,
```

---

- [ ] **Step 5: Verifikasi tidak ada `context.pop()` sisa di file ini**

```bash
grep -n "context\.pop()" lib/screens/teacher/exam_creation/exam_creation_screen.dart
```
Expected: tidak ada output.

---

- [ ] **Step 6: Commit**

```bash
git add lib/screens/teacher/exam_creation/exam_creation_screen.dart
git commit -m "fix: defensive pop di exam_creation_screen"
```

---

## Task 3: Fix parent screens — `context.go` → `context.push`

**Files:**
- Modify: `lib/screens/teacher/exams_screen.dart:503,519,610,940`
- Modify: `lib/screens/teacher/dashboard_screen.dart:306,472`
- Modify: `lib/screens/teacher/exam_detail_screen.dart:270`

### Konteks

Parent screens harus menggunakan `context.push()` agar GoRouter memiliki history stack saat membuka exam_edit atau exam_creation. Ini memungkinkan `context.canPop()` mengembalikan `true` untuk flow normal (Android + web), sehingga `_goBack()` menggunakan `context.pop()` bukan fallback.

Perubahan bersifat surgical: hanya ganti kata `go` → `push` pada baris-baris spesifik.

**Penting — Baris yang TIDAK boleh diubah:**
- `exams_screen.dart` baris 930: `context.go('/teacher/exams/$examId')` — navigasi ke detail, bukan form
- `exam_detail_screen.dart` baris 263: `context.go('/teacher/exams')` — back button detail screen, intentional
- `exam_detail_screen.dart` baris 275: `context.go('/teacher/exams/${widget.examId}/monitor')` — bukan form

---

- [ ] **Step 1: Fix `exams_screen.dart` — 3x create + 1x edit**

**Baris 503** (FAB mobile):
```dart
// SEBELUM
onPressed: () => context.go('/teacher/exams/create'),

// SESUDAH
onPressed: () => context.push('/teacher/exams/create'),
```

**Baris 519** (FAB web):
```dart
// SEBELUM
onPressed: () => context.go('/teacher/exams/create'),

// SESUDAH
onPressed: () => context.push('/teacher/exams/create'),
```

**Baris 610** (empty state button):
```dart
// SEBELUM
onPressed: () => context.go('/teacher/exams/create'),

// SESUDAH
onPressed: () => context.push('/teacher/exams/create'),
```

**Baris 940** (dalam `_navigateToEdit()`):
```dart
// SEBELUM
void _navigateToEdit(Map<String, dynamic> exam) {
  final examId = exam['id'];
  context.go('/teacher/exams/$examId/edit');
}

// SESUDAH
void _navigateToEdit(Map<String, dynamic> exam) {
  final examId = exam['id'];
  context.push('/teacher/exams/$examId/edit');
}
```

---

- [ ] **Step 2: Fix `dashboard_screen.dart` — 2x create**

**Baris 306** (quick action card):
```dart
// SEBELUM
() => context.go('/teacher/exams/create'),

// SESUDAH
() => context.push('/teacher/exams/create'),
```

**Baris 472** (empty state button):
```dart
// SEBELUM
onPressed: () => context.go('/teacher/exams/create'),

// SESUDAH
onPressed: () => context.push('/teacher/exams/create'),
```

---

- [ ] **Step 3: Fix `exam_detail_screen.dart` — 1x edit**

**Baris 270**:
```dart
// SEBELUM
onPressed: () => context.go('/teacher/exams/${widget.examId}/edit'),

// SESUDAH
onPressed: () => context.push('/teacher/exams/${widget.examId}/edit'),
```

---

- [ ] **Step 4: Verifikasi hanya baris yang tepat yang berubah**

Jalankan untuk memastikan tidak ada `context.go` yang tersisa untuk route `/create` atau `/edit`:

```bash
grep -n "context\.go.*exams/create\|context\.go.*exams/.*edit" \
  lib/screens/teacher/exams_screen.dart \
  lib/screens/teacher/dashboard_screen.dart \
  lib/screens/teacher/exam_detail_screen.dart
```

Expected: tidak ada output (semua route ke `create` dan `edit` sudah menggunakan `push`).

Verifikasi baris yang TIDAK boleh berubah masih menggunakan `go`:
```bash
grep -n "context\.go.*teacher/exams" lib/screens/teacher/exam_detail_screen.dart
```
Expected: baris 263 (`context.go('/teacher/exams')`) masih ada, baris 275 (`context.go('.../monitor')`) masih ada.

Verifikasi `_navigateToDetail()` di exams_screen (baris ~930) tidak ikut berubah:
```bash
grep -n "context\.go.*teacher/exams/\$examId'" lib/screens/teacher/exams_screen.dart
```
Expected: baris 930 (`context.go('/teacher/exams/$examId')` — navigasi ke detail) masih menggunakan `go`, bukan `push`.

---

- [ ] **Step 5: Commit**

```bash
git add lib/screens/teacher/exams_screen.dart \
        lib/screens/teacher/dashboard_screen.dart \
        lib/screens/teacher/exam_detail_screen.dart
git commit -m "fix: ganti context.go ke context.push untuk navigasi ke exam form screens"
```

---

## Verifikasi Manual (Setelah Semua Task Selesai)

Setelah tiga task di atas selesai, lakukan verifikasi manual untuk memastikan semua skenario bekerja:

**Setup**: Jalankan app di Chrome dengan DevTools → toggle device toolbar → pilih viewport mobile (misal iPhone SE, 375px lebar).

### Skenario 1 — Flow normal dari exams_screen
- [ ] Buka exams_screen (`/teacher/exams`)
- [ ] Klik FAB "Buat Ujian" → navigasi ke `/teacher/exams/create`
- [ ] Klik tombol back (arrow_back di AppBar, hanya muncul di mobile viewport) → kembali ke `/teacher/exams` tanpa error

### Skenario 2 — Akses langsung via URL (deep link simulation)
- [ ] Ketik URL `/teacher/exams/create` langsung di address bar browser
- [ ] Klik tombol back di AppBar → tidak ada `GoError`, jatuh ke fallback `/teacher/exams`

### Skenario 3 — exam_edit responsive back button
- [ ] Buka exam_edit screen di viewport mobile (< 768px) → back button muncul di AppBar
- [ ] Buka exam_edit screen di viewport desktop (≥ 768px) → back button **tidak** muncul di AppBar (hanya tombol "Simpan" di actions)

### Skenario 4 — Unsaved data warning masih berfungsi
- [ ] Buka exam_creation, isi beberapa field → klik back → dialog "Keluar halaman?" muncul
- [ ] Klik "Keluar" di dialog → kembali ke halaman sebelumnya tanpa error

### Skenario 5 — exam_detail ke exam_edit
- [ ] Dari exam_detail, klik tombol edit (ikon pensil) → navigasi ke exam_edit
- [ ] Di exam_edit, klik back → kembali ke exam_detail (bukan ke exams_list)
