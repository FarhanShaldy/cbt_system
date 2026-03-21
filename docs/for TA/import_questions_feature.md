# Fitur Import Soal dari File (CBT System)

## Ringkasan

Fitur ini memungkinkan guru untuk mengimport soal ujian dari file eksternal (.txt atau .docx) ke dalam sistem CBT.

## Status Saat Ini

| Fitur | Status | Keterangan |
|-------|--------|------------|
| Import .txt | ✅ Berfungsi | Format teks biasa |
| Import .docx (penomoran manual) | ✅ Berfungsi | Ketik nomor sendiri: `1.`, `2.` |
| Import .docx (penomoran otomatis) | ✅ Berfungsi | Numbered List Word didukung |
| Import .pdf | ❌ Tidak tersedia | Perlu pengembangan tambahan |

## Mengapa Hanya .txt dan .docx?

### Perbandingan Format File

| Aspek | .txt | .docx | .pdf |
|-------|------|-------|------|
| **Struktur** | Teks polos | XML terstruktur dalam ZIP | Binary + font embedding |
| **Kemudahan Parsing** | Sangat mudah | Mudah | Sulit |
| **Package yang Dibutuhkan** | Tidak perlu | `archive` | Paket khusus PDF |
| **Akurasi Ekstraksi** | 100% | ~90-95% | ~50-70% |

### Mengapa PDF Tidak Didukung?

1. **Format Binary dengan Fixed-Layout**
   - PDF menyimpan posisi X,Y setiap karakter
   - Tidak ada struktur logis (paragraf, tabel, dll)
   - Semua menjadi "gambar/posisi" bukan teks terstruktur

2. **Font Embedding**
   - Teks mungkin tersimpan sebagai glyph (simbol), bukan karakter ASCII
   - Bisa berupa kurva Bezier atau outline font
   - Tidak ada guarantee teks bisa diekstrak dengan akurat

3. **Kompleksitas Tinggi**
   - Butuh package khusus (pdfrx, pdf_text, dll)
   - Hasil ekstraksi sering tidak akurat
   - Maintainability lebih sulit

### Mengapa .docx Bekerja?

1. **Struktur XML Terstruktur**
   - DOCX adalah file ZIP berisi XML
   - Setiap elemen punya tag yang jelas: `<w:p>` (paragraph), `<w:t>` (text)
   - Package `archive` sudah cukup untuk mengekstrak

2. **Teks yang Bisa Diekstrak**
   - Teks tersimpan sebagai karakter biasa
   - Struktur paragraf bisa diketahui dari XML
   - Penomoran otomatis (Numbered List) didukung melalui `word/numbering.xml`

## Cara Menggunakan

### Header Seksi yang Didukung

Parser mengenali berbagai format header secara otomatis (case-insensitive):

| Header | Tipe Seksi |
|--------|-----------|
| `A. Pilihan Ganda`, `Pilihan Ganda`, `SOAL PILIHAN GANDA`, `Multiple Choice`, `---MULTIPLE CHOICE---`, `---MC---` | Pilihan Ganda |
| `B. Uraian`, `Soal Uraian`, `Uraian`, `Essay`, `---ESSAY---` | Essay |
| `SOAL`, `SOAL:`, `SOAL 1`, `SOAL BAGIAN 2` | Auto-detect per soal |

Ketika header adalah `SOAL` (tanpa tipe eksplisit) atau tidak ada header sama sekali, parser mendeteksi tipe soal otomatis:
- Soal yang diikuti pilihan `a.` `b.` `c.` `d.` → Pilihan Ganda
- Soal tanpa pilihan → Essay

### Format File Soal (.txt atau .docx)

**Format 1 — Dua seksi (disarankan):**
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

**Format 2 — Satu seksi campuran (auto-detect):**
```
SOAL

1. Pertanyaan pilihan ganda?
   a. Opsi A
   b. Opsi B
   c. Opsi C
   d. Opsi D

2. Pertanyaan essay? (tanpa pilihan = otomatis essay)
```

Format lama `---MULTIPLE CHOICE---` dan `---ESSAY---` masih didukung.

### Penomoran di File .docx

Ada dua cara penomoran yang didukung:

| Cara | Contoh | Keterangan |
|------|--------|------------|
| **Manual** | Ketik `1.`, `2.`, `a.`, `b.` langsung | Selalu didukung |
| **Otomatis** | Gunakan Numbered List Word | Didukung sejak v1.1 |

Untuk penomoran otomatis, sistem membaca `word/numbering.xml` untuk menentukan format yang benar:
- Soal: format `decimal` → `1.`, `2.`, `3.`
- Pilihan: format `lowerLetter`/`upperLetter` → `a.`, `b.` atau `A.`, `B.`

### Format Kunci Jawaban

Penomoran di kunci jawaban bersifat **lokal per seksi** (dimulai dari 1 di tiap seksi).

```
A. Pilihan Ganda
1. a
2. c
3. b

B. Uraian
1. keyword1, keyword2, keyword3
2. keyword4, keyword5
```

Format lama `---MULTIPLE CHOICE---` dan `---ESSAY---` masih didukung.

```

## Implementasi Teknis

### Package yang Digunakan

```yaml
dependencies:
  archive: ^3.4.10  # Untuk membaca format ZIP (DOCX)
```

### File Utama

| File | Fungsi |
|------|--------|
| `lib/screens/teacher/exam_creation/exam_creation_notifier.dart` | Logic parsing dan state management |
| `lib/screens/teacher/exam_creation/sections/file_upload_section.dart` | UI upload file |

### Method di `ExamCreationNotifier`

| Method | Deskripsi |
|--------|-----------|
| `parseFiles()` | Entry point — baca file, parse, simpan ke state |
| `_readFileContent()` | Deteksi ekstensi, pilih metode baca |
| `_extractTextFromDocx()` | Ekstrak teks dari DOCX, tangani auto-numbering |
| `_parseNumberingFormats()` | Baca `word/numbering.xml` → map format per level |
| `_formatListPrefix()` | Konversi angka ke prefix sesuai format (angka/huruf) |
| `_parseQuestionsContent()` | Merge soal + kunci jawaban |
| `_parseQuestionsRaw()` | Parse soal per seksi (MC/Essay) |
| `_parseAnswersRaw()` | Parse kunci jawaban per seksi |

### Alur Parsing DOCX dengan Penomoran Otomatis

```
word/document.xml          word/numbering.xml
       │                          │
       ▼                          ▼
Iterasi per <w:p>     _parseNumberingFormats()
       │                  map: "numId:ilvl" → format
       │                          │
       ▼                          ▼
Deteksi <w:numPr>  ──→  Lookup format (decimal/lowerLetter/...)
       │
       ▼
Reset counter sub-level saat level induk naik
       │
       ▼
Prepend "1." / "a." / "A." sesuai format
       │
       ▼
_parseQuestionsRaw() → deteksi soal & pilihan dengan regex
```

## Error Handling

| Error | Penyebab | Solusi |
|-------|----------|--------|
| "Ekstensi tidak didukung" | File bukan .txt atau .docx | Gunakan format yang didukung |
| Parsed 0 soal MC | Format tidak sesuai template atau pilihan A-D tidak ditemukan | Periksa format file |
| "Gagal memproses file" | File corrupted atau permission | Coba file lain |

## Rencana Pengembangan

1. **Import PDF** — Memerlukan riset package PDF yang tepat dan testing ekstensif
2. **Export soal** — Export soal ke .docx atau .pdf
3. **Template Builder** — UI untuk membuat soal tanpa perlu file eksternal

---

*Terakhir diupdate: 22 Maret 2026*
