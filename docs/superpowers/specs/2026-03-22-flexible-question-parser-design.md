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

Header dideteksi oleh helper `_detectSectionHeader(String line)`. Aturan deteksi:

1. Baris yang **diawali angka** (`^\d`) → selalu `null` (bukan header)
2. Baris yang mengandung keyword MC (case-insensitive) → `'mc'`
3. Baris yang mengandung keyword Essay (case-insensitive) → `'essay'`
4. Baris yang cocok pola header `SOAL` **tanpa** keyword MC/Essay → `'auto'`
5. Semua lainnya → `null`

**Urutan prioritas:** MC > Essay > auto. Jika satu baris mengandung keyword dari beberapa kategori (contoh: `Soal Pilihan Ganda dan Uraian`), kategori yang lebih spesifik menang (MC diprioritaskan atas Essay, Essay atas auto).

**Keyword MC:** `pilihan ganda`, `multiple choice`, `---mc---`, `---multiple choice---`

**Keyword Essay:** `uraian`, `essay`, `---essay---`

**Pola header SOAL:** baris yang (setelah di-trim dan di-lowercase) cocok regex `^[a-z\d\s\.\:\-]{0,5}soal[a-z\d\s\.\:\-]{0,20}$` — yaitu baris pendek yang didominasi kata "soal" tanpa kalimat panjang. Ini mencegah false positive dari teks soal yang kebetulan mengandung kata "soal" (contoh: `Tuliskan pengertian soal cerita!` terlalu panjang untuk cocok pola ini). Header yang mengandung angka seperti `SOAL 1` atau `SOAL BAGIAN 2` juga didukung karena digit termasuk dalam character class.

**Penanganan line endings:** parser menggunakan `split('\n')` diikuti `.trim()` per baris, sehingga file Windows dengan `\r\n` ditangani secara otomatis.

**Contoh header yang semuanya valid:**
```
A. Pilihan Ganda       → mc
SOAL PILIHAN GANDA     → mc
Pilihan Ganda:         → mc
I. Multiple Choice     → mc
---MULTIPLE CHOICE---  → mc

B. Uraian              → essay
Soal Uraian            → essay
---ESSAY---            → essay

SOAL:                  → auto
SOAL                   → auto
```

### 2. Auto-Detect Per Soal

`currentSection` diinisialisasi ke `'auto'` sebagai default sebelum baris pertama dibaca. Ini memastikan file yang tidak memiliki header apapun langsung diproses sebagai auto-detect tanpa ada soal yang hilang.

Ketika header terdeteksi sebagai `'auto'` (atau tidak ada header sama sekali di awal file), parser menentukan tipe per soal dalam satu pass:

1. Baca baris bernomor `^\d+[\.\)]\s*(.+)` → flush soal sebelumnya (lihat aturan flush di bawah), mulai soal baru
2. Kumpulkan baris berikutnya yang cocok pola pilihan `^[a-dA-D][\.\)]\s*(.+)` (pilihan a–d; option e tidak didukung secara intentional)
3. **Flush soal** terjadi saat: soal baru ditemukan, ganti seksi, atau EOF

**Aturan flush di mode auto-detect:**
- Ada pilihan terkumpul (`currentOptions.isNotEmpty`) → simpan sebagai MC
- Tidak ada pilihan → simpan sebagai Essay

**Flush di EOF** (soal terakhir dalam file): logika flush dipanggil eksplisit setelah loop selesai, sama seperti mode MC/Essay. Soal terakhir di seksi auto-detect tidak boleh hilang.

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

Header kunci jawaban menggunakan `_detectSectionHeader()` yang sama. Format isi per baris tidak berubah: `N. jawaban`.

**Penomoran jawaban bersifat lokal per seksi** (bukan global). Contoh: soal MC 1–3 di seksi `A. Pilihan Ganda`, jawaban ditulis `1.`, `2.`, `3.`. Soal Essay 1–2 di seksi `B. Uraian`, jawaban ditulis `1.`, `2.`. Parser menyimpan jawaban dalam map terpisah per tipe dan mencocokkan berdasarkan `question_number` dari masing-masing seksi.

**Ketika file soal menggunakan auto-detect (`SOAL`):** file kunci jawaban sebaiknya menggunakan header eksplisit (`A. Pilihan Ganda` / `B. Uraian`) agar parser dapat membedakan tipe jawaban. Jika kunci jawaban tidak memiliki header, semua jawaban diperlakukan sebagai MC (fallback). Ketika fallback ini terjadi, sebuah pesan `debugPrint` ditulis ke konsol untuk observabilitas selama pengembangan. Tidak ada error atau dialog yang ditampilkan ke pengguna — guru yang menggunakan format auto-detect bertanggung jawab atas konsistensi format kunci jawaban mereka.

Contoh:
```
A. Pilihan Ganda
1. a
2. c
3. b

B. Uraian
1. pengurangan, 120-45-38, sisa 37
2. bilangan prima, hanya dibagi 1 dan dirinya sendiri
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

Catatan di template menyebutkan bahwa format lama `---MULTIPLE CHOICE---` / `---ESSAY---` masih didukung. Catatan juga menyebutkan bahwa penomoran di kunci jawaban bersifat lokal per seksi.

---

## Implementasi

### Method yang Diubah

**`_parseQuestionsRaw(String content)`**
- Ganti blok `if (line.contains('---MULTIPLE CHOICE---'))` dengan `_detectSectionHeader(line)`
- Tambah penanganan `currentSection == 'auto'` dengan logika auto-detect per soal
- Pastikan flush di EOF mencakup mode `'auto'`

**`_parseAnswersRaw(String content)`**
- Ganti deteksi header dengan `_detectSectionHeader()` yang sama

### Helper Baru

**`String? _detectSectionHeader(String line)`**
- Input: satu baris teks (sudah di-trim)
- Operasi pertama: lowercase baris sebelum semua pengecekan keyword dan regex
- Return: `'mc'`, `'essay'`, `'auto'`, atau `null`
- Prioritas: baris diawali angka → `null`; keyword MC → `'mc'`; keyword Essay → `'essay'`; pola SOAL → `'auto'`; lainnya → `null`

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
| File hanya berisi soal tanpa header apapun | Semua soal masuk auto-detect dari awal file |
| Teks soal mengandung kata "soal" (`Tuliskan pengertian soal cerita!`) | Baris terlalu panjang → tidak cocok pola SOAL header → tidak memicu ganti seksi |
| Soal terakhir di seksi auto-detect | Flush dipanggil eksplisit setelah loop (EOF flush) — soal tidak hilang |
| Kunci jawaban tanpa header saat soal auto-detect | Semua jawaban dianggap MC (fallback diam-diam, tidak ada error) |
| Pilihan e pada soal MC | Tidak didukung secara intentional — parser hanya mengenali a–d |
