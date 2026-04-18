# Jurusan & Teacher Assignment Design

## Overview

Dua sub-sistem yang saling bergantung untuk melengkapi struktur akademik CBT System:

1. **Jurusan + Paket Mata Pelajaran** — tabel `jurusan` sebagai jembatan antara kelas dan mata pelajaran. Setiap jurusan memiliki paket mapel. Kelas mendapat FK nullable ke jurusan. Admin mengelola jurusan dan paketnya via layar baru.
2. **Teacher Assignment + Exam Filtering** — layar admin baru untuk assign guru ke kombinasi kelas+mapel. Exam creation dan exam edit hanya menampilkan mapel dan kelas sesuai penugasan guru.

Sub-sistem A harus diimplementasikan lebih dulu karena sub-sistem B bergantung pada struktur kelas yang sudah punya jurusan.

**Constraint:** Semua layar baru harus responsif dan dapat diakses nyaman dari perangkat mobile.

---

## Sub-sistem A: Jurusan + Paket Mata Pelajaran

### Database Schema

#### Tabel baru: `jurusan`

```sql
CREATE TABLE jurusan (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name        TEXT UNIQUE NOT NULL,
  description TEXT,
  created_at  TIMESTAMPTZ DEFAULT NOW(),
  updated_at  TIMESTAMPTZ DEFAULT NOW()
);
```

#### Tabel baru: `jurusan_subjects` (junction many-to-many)

```sql
CREATE TABLE jurusan_subjects (
  jurusan_id UUID REFERENCES jurusan(id) ON DELETE CASCADE,
  subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
  PRIMARY KEY (jurusan_id, subject_id)
);
```

#### Modifikasi tabel `classes`

```sql
ALTER TABLE classes
  ADD COLUMN jurusan_id UUID REFERENCES jurusan(id) ON DELETE SET NULL;
```

`jurusan_id` nullable — kelas yang sudah ada tetap berjalan tanpa jurusan sampai admin assign secara manual.

#### Relasi

```
jurusan ──< jurusan_subjects >── subjects
   │
classes (jurusan_id nullable)
   │
teacher_courses (teacher_id + class_id + subject_id)  ← sudah ada
```

#### RLS (Row Level Security)

- `jurusan`: read untuk semua authenticated users, write hanya Admin
- `jurusan_subjects`: sama dengan `jurusan`

---

### Admin: Jurusan Management Screen

**Route:** `/admin/jurusan`
**File:** `lib/screens/admin/jurusan_management/`

#### Layout

- **Mobile:** List Card vertikal, satu jurusan per card
- **Tablet/Desktop:** Grid 2 kolom

#### Setiap Card menampilkan

- Nama jurusan
- Deskripsi (jika ada)
- Row chips mata pelajaran dalam paket
- Tombol Edit dan Hapus

#### Dialog/BottomSheet Tambah & Edit Jurusan

Fields:
- **Nama** (required, unique) — TextField
- **Deskripsi** (optional) — TextField
- **Mata Pelajaran** — multi-select dengan search, semua `subjects` ditampilkan sebagai checkbox list

Validasi:
- Nama tidak boleh kosong atau duplikat
- Minimal 1 mata pelajaran harus dipilih

#### Hapus Jurusan

Warning dialog: *"Kelas yang menggunakan jurusan ini akan kehilangan penjurusannya. Penugasan guru yang terkait tidak ikut terhapus."*
ON DELETE SET NULL sudah menghandle cascade di DB.

---

### Admin: Class Management Update

**File yang diubah:** layar class management yang sudah ada

#### Perubahan pada list kelas

- Tambah chip jurusan di bawah nama kelas (e.g., `IPA`) atau teks `—` jika belum di-assign

#### Perubahan pada dialog Edit Kelas & Buat Kelas Baru

- Tambah dropdown **Jurusan** dengan opsi `-- Tanpa Jurusan --` sebagai default
- Saat jurusan dipilih, tampilkan preview daftar mapel paketnya di bawah dropdown (read-only chips)
- Jurusan bersifat opsional — kelas boleh dibuat tanpa jurusan

Field yang tidak berubah: `name`, `grade_level`, `description`.

---

## Sub-sistem B: Teacher Assignment + Exam Filtering

### Admin: Teacher Assignment Screen

**Route:** `/admin/teacher-assignment`
**File:** `lib/screens/admin/teacher_assignment/`

#### Layout Utama

Assignment ditampilkan **dikelompokkan per guru** — satu guru = satu Card.

**Mobile Card layout:**
```
┌─────────────────────────────────────┐
│ 👤 Budi Santoso                     │
│                                     │
│  Matematika                         │
│  [10 IPA-1] [10 IPS-1]             │
│                                     │
│  Fisika                             │
│  [10 IPA-1]                         │
│                              [Edit] │
└─────────────────────────────────────┘
```

Setiap card menampilkan:
- Nama guru
- Per mapel yang diajar → chips kelas-kelasnya
- Tombol **Edit** — membuka bottom sheet untuk guru tersebut

#### Filter Bar

Collapsible di mobile, selalu tampil di desktop. Filter independen (bisa dikombinasi):
- Filter by guru
- Filter by kelas
- Filter by mata pelajaran

#### FAB / Tombol Tambah

`+ Tambah Penugasan` — FAB di mobile, tombol di kanan atas di desktop.

#### Bottom Sheet: Tambah Penugasan Baru

Step-by-step dalam satu bottom sheet:

1. **Pilih Guru** — dropdown semua user dengan role Teacher
2. **Pilih Kelas** — dropdown semua kelas (tampilkan nama + chip jurusan jika ada)
3. **Pilih Mata Pelajaran** — multi-select, **difilter berdasarkan jurusan kelas** yang dipilih di step 2. Jika kelas tidak punya jurusan → tampilkan semua subjects.
4. Submit → insert semua kombinasi `(teacher_id, class_id, subject_id)` sekaligus, skip duplikat dengan ON CONFLICT DO NOTHING.

#### Bottom Sheet: Edit Assignment Per Guru

Dibuka dari tombol Edit di card guru.

Konten:
- List semua assignment guru tersebut sebagai chips yang bisa dihapus satu per satu: `[Matematika — 10 IPA-1 ✕]`
- Tombol `+ Tambah` di bawah list → buka sub-form tambah assignment baru untuk guru yang sama (pre-fill guru)

Hapus assignment: konfirmasi singkat sebelum delete.

#### Validasi

- Kombinasi `(teacher, class, subject)` tidak boleh duplikat — ditangani ON CONFLICT di DB, UI menampilkan pesan "Penugasan ini sudah ada"
- Minimal 1 mapel dipilih sebelum submit

---

### Admin: Service Layer

**File baru:** `lib/services/admin/admin_teacher_assignment_service.dart`

Methods:
- `getTeacherAssignments()` — fetch semua `teacher_courses` JOIN users, classes, subjects; return grouped by teacher
- `getTeachersForDropdown()` — fetch users WHERE role = 'Teacher'
- `getClassesForDropdown()` — fetch classes dengan jurusan_id dan jurusan name
- `getSubjectsForClass(classId)` — fetch subjects filtered by class's jurusan; if jurusan_id IS NULL fetch all subjects
- `addAssignments({teacherId, classId, subjectIds})` — batch insert dengan ON CONFLICT DO NOTHING
- `removeAssignment({teacherId, classId, subjectId})` — delete satu baris

---

### Teacher: Exam Creation & Edit — Filtered Dropdowns

**File yang diubah:** `lib/services/teacher/teacher_exam_service.dart`

#### Perubahan `getFilterOptions()`

Query berubah dari "semua subjects + semua classes" menjadi:

```
SELECT DISTINCT subject_id, class_id
FROM teacher_courses
WHERE teacher_id = current_user_id
```

Return value ditambah `classes_by_subject`:
```dart
{
  'subjects':           [...],  // hanya mapel yang diajar guru ini
  'classes':            [...],  // hanya kelas yang diajar guru ini
  'classes_by_subject': {       // map untuk cascading dropdown
    'uuid-math':    ['uuid-10ipa1', 'uuid-10ips1'],
    'uuid-physics': ['uuid-10ipa1'],
  },
  'exam_types': [...],          // tidak berubah
}
```

Jika guru tidak punya assignment sama sekali → return kosong untuk subjects dan classes.

#### Perubahan UI Exam Creation (`config_section.dart`)

- Dropdown **Mata Pelajaran**: hanya tampilkan dari `subjects` hasil `getFilterOptions()`
- Dropdown **Kelas**: saat mapel dipilih → filter menggunakan `classes_by_subject[selectedSubjectId]`; saat mapel di-reset → dropdown kelas di-reset dan tampilkan semua kelas milik guru
- Jika `subjects` kosong → tampilkan pesan info: *"Anda belum ditugaskan ke mata pelajaran apapun. Hubungi admin."*

#### Perubahan UI Exam Edit

Filter yang sama berlaku di layar edit ujian. Kasus tepi:
- Subject atau class pada ujian yang sudah ada tidak ada di assignment terbaru guru → tetap ditampilkan, tapi diberi label `⚠ Di luar penugasan` (tidak diblokir, hanya informasi)

---

## Sidebar Navigation Update

Tambah dua item baru di sidebar admin:
- **Jurusan** (ikon: `school` atau `category`) → `/admin/jurusan`
- **Penugasan Guru** (ikon: `assignment_ind`) → `/admin/teacher-assignment`

---

## Responsiveness Contract

Semua layar baru mengikuti pola berikut:
- Layout: `LayoutBuilder` atau `MediaQuery` untuk breakpoint mobile (<600px) vs desktop
- List items: Card-based di mobile, bisa Table/DataTable di desktop
- Dialog: `showModalBottomSheet` di mobile, `showDialog` di desktop
- Filter: collapsible `ExpansionTile` di mobile, row tetap di desktop
- FAB di mobile untuk action utama, tombol di AppBar di desktop

---

## File Map

**Create:**
- `lib/screens/admin/jurusan_management/jurusan_management_screen.dart`
- `lib/screens/admin/jurusan_management/jurusan_management_notifier.dart`
- `lib/screens/admin/teacher_assignment/teacher_assignment_screen.dart`
- `lib/screens/admin/teacher_assignment/teacher_assignment_notifier.dart`
- `lib/services/admin/admin_jurusan_service.dart`
- `lib/services/admin/admin_teacher_assignment_service.dart`

**Modify:**
- `supabase/migrations/` — migration file baru untuk jurusan + jurusan_subjects + alter classes
- `lib/screens/admin/class_management/` — tambah jurusan dropdown di dialog
- `lib/services/admin/admin_class_service.dart` — update createClass/updateClass dengan jurusan_id
- `lib/services/teacher/teacher_exam_service.dart` — filter getFilterOptions() + classes_by_subject
- `lib/screens/teacher/exam_creation/sections/config_section.dart` — cascading dropdown
- `lib/screens/teacher/exam_edit/` — cascading dropdown + warning label
- `lib/router/` atau navigation file — tambah routes baru
- Sidebar/navigation admin — tambah dua item baru
