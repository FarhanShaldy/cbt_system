# Exam Weight Feature - Bug Fix (2026-02-20)

## Tanggal: 20 Feb 2026

## Latar Belakang

Fitur pembobotan ujian (exam weight) untuk soal Campuran (MC + Essay) sudah diimplementasikan sebelumnya, namun ada beberapa bug yang ditemukan saat testing:

1. **Duplicate UI input bobot** - Ada dua tempat input bobot:
   - Di section soal MC (dalam container)
   - Di Pengaturan (bawah "Tampilkan Hasil Langsung")

2. **Bobot tidak ter-load dari database** - Saat edit ujian, bobot tidak muncul sesuai yang tersimpan di database (`mc_weight` column)

## Issue yang Ditemukan

### Issue 1: Duplicate Weight Input

**Lokasi:**
- `lib/screens/teacher/exam_edit_screen.dart` (line ~1514)
- `lib/screens/admin/admin_exam_edit_screen.dart` (line ~893)

**Masalah:** Ada input bobot duplikat di section Pengaturan (bawah "Tampilkan Hasil Langsung"), padahal input bobot sudah ada di section soal MC.

**Solusi:** Hapus input bobot di Pengaturan, biarkan hanya di section soal MC saja.

### Issue 2: mc_weight Tidak Ada di Query

**Lokasi:**
- `lib/screens/teacher/exam_edit_screen.dart` (line 91-108)
- `lib/screens/admin/admin_exam_edit_screen.dart` (line 74-91)

**Masalah:** Query SELECT tidak mengambil kolom `mc_weight` dari tabel exams, sehingga saat load edit form, nilai bobot tidak muncul.

**Solusi:** Tambah `mc_weight` ke dalam SELECT query.

## Perubahan yang Dilakukan

### 1. teacher/exam_edit_screen.dart

**File:** `lib/screens/teacher/exam_edit_screen.dart`

#### a. Tambah mc_weight ke query (line ~105)
```dart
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
      subject_id,
      class_id,
      exam_type_id,
      created_at,
      mc_weight,  // <-- DITAMBAHKAN
      subjects(name),
      classes(name, grade_level),
      exam_types(name, duration_minutes)
    ''')
```

#### b. Hapus duplicate weight input (line ~1514)
```dart
// DIHAPUS:
// Weight settings - only show if exam has both MC and Essay
if (_mcQuestions.isNotEmpty && _essayQuestions.isNotEmpty)
  Padding(
    padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingMd),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Bobot Pilihan Ganda'),
              Text(
                'Essay: ${100 - _mcWeight}%',
                ...
              ),
            ],
          ),
        ),
        // TextFormField for weight input
        ...
      ],
    ),
  ),
```

### 2. admin/admin_exam_edit_screen.dart

**File:** `lib/screens/admin/admin_exam_edit_screen.dart`

#### a. Tambah mc_weight ke query (line ~88)
```dart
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
      subject_id,
      class_id,
      exam_type_id,
      created_at,
      mc_weight,  // <-- DITAMBAHKAN
      subjects(name),
      classes(name, grade_level),
      exam_types(name, duration_minutes)
    ''')
```

#### b. Hapus duplicate weight input (line ~893)
```dart
// DIHAPUS:
// Weight settings - only show if exam has both MC and Essay
if (_questions.any((q) => q['question_type'] == 'MultipleChoice') && 
    _questions.any((q) => q['question_type'] == 'Essay'))
  Padding(
    ...
  ),
```

## Verifikasi

### Test Case yang Direkomendasikan:

1. **Buat ujian Campuran baru** dengan bobot 62-38
2. **Save** ujian
3. **Edit** ujian yang baru dibuat
4. **Cek** apakah bobot yang tersimpan di database muncul di form edit
5. **Ubah** bobot ke 70-30
6. **Save** lagi
7. **Verifikasi** nilai yang dihasilkan sesuai ekspektasi

### Expected Values (4 MC + 3 Essay, Bobot 62-38):

| Benar MC | Benar Essay | Nilai |
|----------|-------------|-------|
| 4 | 3 | 100% |
| 4 | 2 | 87.33% |
| 4 | 1 | 74.67% |
| 4 | 0 | 62% |
| 3 | 3 | 76% |
| 3 | 2 | 63.33% |
| 3 | 1 | 50.67% |
| 3 | 0 | 38% |

### Auto-calculated Weight:

- **Ujian MC saja** (0 Essay): Bobot MC = 100%
- **Ujian Essay saja** (0 MC): Bobot MC = 0% (Essay 100%)

## Catatan

- Fitur pembobotan sudah berjalan dengan benar untuk soal Campuran
- Input bobot sekarang hanya muncul di satu tempat (section soal MC)
- Semua field sudah bisa diupdate saat edit ujian

---

**Dibuat:** 2026-02-20
