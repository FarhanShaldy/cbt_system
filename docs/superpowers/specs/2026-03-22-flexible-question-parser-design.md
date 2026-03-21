# Flexible Question Parser — Design Spec

**Tanggal:** 2026-03-22
**Branch target:** refactor/exam-creation-screen
**File utama:** `lib/screens/teacher/exam_creation/exam_creation_notifier.dart`

---

## Latar Belakang

Parser soal saat ini hanya mengenali header `---MULTIPLE CHOICE---` dan `---ESSAY---`. Format ini tidak natural bagi guru yang terbiasa dengan template soal sekolah standar seperti `A. Pilihan Ganda` / `B. Uraian`. Akibatnya guru harus mengubah format dokumen mereka agar cocok dengan sistem.

---

## Tujuan

Membuat parser soal dan kunci jawaban lebih fleksibel sehingga guru dapat menggunakan format dokumen yang sudah biasa mereka pakai, tanpa mengubah cara kerja sistem yang ada.

---

## Cakupan

Perubahan hanya pada method `_parseQuestionsRaw` dan `_parseAnswersRaw` di `ExamCreationNotifier`, serta update teks template di `FileUploadSection`. Tidak ada perubahan pada state, UI, atau logika submit.

---

## Desain

### 1. Deteksi Header (Keyword-Based)

Header dideteksi berbasis keyword, **case-insensitive**. Deteksi hanya berlaku untuk baris yang **tidak diawali angka** (mencegah false positive dari teks soal).

| Keyword yang dikenali | Seksi |
|-----------------------|-------|
| `pilihan ganda`, `multiple choice`, `---mc---`, `---multiple choice---` | MC |
| `uraian`, `essay`, `---essay---` | Essay |
| `soal` (tanpa keyword MC/Essay) | Auto-detect |

Format lama `---MULTIPLE CHOICE---` dan `---ESSAY---` tetap didukung (backward compatible).

**Contoh header yang semuanya valid:**
```
A. Pilihan Ganda
SOAL PILIHAN GANDA
Pilihan Ganda:
I. Multiple Choice
---MULTIPLE CHOICE---

B. Uraian
Soal Uraian
---ESSAY---

SOAL:
SOAL
```

### 2. Auto-Detect Per Soal

Ketika header terdeteksi sebagai `soal` (tanpa tipe eksplisit), parser menentukan tipe per soal dalam satu pass:

1. Baca baris bernomor `^\d+[\.\)]\s*(.+)` → mulai soal baru
2. Kumpulkan baris berikutnya yang cocok pola pilihan `^[a-dA-D][\.\)]\s*(.+)`
3. Saat soal berikutnya atau EOF ditemukan, tutup soal sebelumnya:
   - Ada pilihan terkumpul → simpan sebagai MC
   - Tidak ada pilihan → simpan sebagai Essay

Contoh input:
```
SOAL

1. Hasil dari 15 + 27?
   a. 40
   b. 42
   c. 44
   d. 45

2. Jelaskan bilangan prima!

3. Luas persegi sisi 8 cm?
   a. 16 cm²
   b. 64 cm²
   c. 32 cm²
   d. 72 cm²
```

Hasil: soal 1 & 3 → MC, soal 2 → Essay.

### 3. File Kunci Jawaban

Header kunci jawaban menggunakan keyword-based detection yang sama. Struktur dan format isi tidak berubah.

Kalau file soal menggunakan seksi auto-detect (`SOAL`), file kunci jawaban **harus** menggunakan header eksplisit (`A. Pilihan Ganda` / `B. Uraian`) agar parser dapat membedakan tipe jawaban.

Contoh:
```
A. Pilihan Ganda
1. a
2. c
3. b

B. Uraian
4. pengurangan, 120-45-38, sisa 37
5. bilangan prima, hanya dibagi 1 dan dirinya sendiri
```

### 4. Update Template di Aplikasi

Template yang ditampilkan di dialog `_showTemplateContent` (`FileUploadSection`) diperbarui:

**Template Soal — dua seksi:**
```
A. Pilihan Ganda

1. Pertanyaan pertama?
   a. Opsi A
   b. Opsi B
   c. Opsi C
   d. Opsi D

B. Uraian

1. Pertanyaan essay pertama?
2. Pertanyaan essay kedua?
```

**Template Soal — satu seksi (auto-detect):**
```
SOAL

1. Pertanyaan pilihan ganda?
   a. Opsi A
   b. Opsi B
   c. Opsi C
   d. Opsi D

2. Pertanyaan essay tanpa pilihan?
```

**Template Kunci Jawaban:**
```
A. Pilihan Ganda
1. a
2. c

B. Uraian
1. keyword1, keyword2, keyword3
```

Catatan di template menyebutkan bahwa format lama `---MULTIPLE CHOICE---` / `---ESSAY---` masih didukung.

---

## Implementasi

### Method yang Diubah

**`_parseQuestionsRaw(String content)`**
- Ganti blok `if (line.contains('---MULTIPLE CHOICE---'))` dengan fungsi helper `_detectSectionHeader(String line)` yang mengembalikan `'mc'`, `'essay'`, `'auto'`, atau `null`
- Tambah penanganan `currentSection == 'auto'` dengan logika auto-detect per soal

**`_parseAnswersRaw(String content)`**
- Ganti deteksi header dengan `_detectSectionHeader()` yang sama

### Helper Baru

**`String? _detectSectionHeader(String line)`**
- Input: satu baris teks (sudah di-trim)
- Jika baris diawali angka → return `null` (bukan header)
- Cek keyword case-insensitive → return `'mc'`, `'essay'`, `'auto'`, atau `null`

### File yang Diubah

| File | Perubahan |
|------|-----------|
| `lib/screens/teacher/exam_creation/exam_creation_notifier.dart` | Refactor `_parseQuestionsRaw`, `_parseAnswersRaw`; tambah `_detectSectionHeader` |
| `lib/screens/teacher/exam_creation/sections/file_upload_section.dart` | Update teks template di `_showTemplateContent` |
| `docs/for TA/import_questions_feature.md` | Update dokumentasi format yang didukung |

---

## Backward Compatibility

Format lama tetap berfungsi tanpa perubahan:
- `---MULTIPLE CHOICE---` → MC
- `---MC---` → MC
- `---ESSAY---` → Essay

---

## Edge Cases

| Kasus | Penanganan |
|-------|-----------|
| Soal MC tanpa pilihan di seksi auto-detect | Disimpan sebagai Essay |
| Header di dalam numbered list Word (`1. SOAL`) | Baris diawali angka → diabaikan sebagai header |
| File hanya berisi soal tanpa header apapun | Semua soal masuk auto-detect dari awal |
| Kunci jawaban tanpa header saat soal auto-detect | Essay dan MC tidak bisa dibedakan → semua dianggap MC (perilaku fallback) |
