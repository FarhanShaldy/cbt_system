# Fitur Import soal dari File (CBT System)

## Ringkasan

Fitur ini memungkinkan guru untuk mengimport soal ujian dari file eksternal (.txt atau .docx) ke dalam sistem CBT.

## Status Saat Ini

| Fitur | Status | Keterangan |
|-------|--------|------------|
| Import .txt | ✅ Berfungsi | Format teks biasa |
| Import .docx | ✅ Berfungsi | Dokumen Word |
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
   - Hasil ekstraksi bisa mencapai 90-95%

## Cara Menggunakan

### Format File .txt

```
---MULTIPLE CHOICE---
1. Pertanyaan pertama?
a. Opsi A
b. Opsi B
c. Opsi C
d. Opsi D

2. Pertanyaan kedua?
a. Opsi A
b. Opsi B
c. Opsi C
d. Opsi D

---ESSAY---
1. Pertanyaan essay pertama?
2. Pertanyaan essay kedua?
```

### Format File .docx

Sama dengan .txt, tapi disimpan dalam format Microsoft Word (.docx).

**Catatan Penting untuk .docx:**
- Jangan gunakan penomoran otomatis (numbered list) di Word
- Ketik nomor soal secara manual (1., 2., 3., dll)
- Jangan ada baris kosong berlebihan antar baris

### Format Kunci Jawaban

**Untuk Multiple Choice:**
```
---MULTIPLE CHOICE---
1. a
2. c
3. b
4. d
5. a

---ESSAY---
1. keyword1, keyword2, keyword3
2. keyword4, keyword5
```

## Implementasi Teknis

### Package yang Digunakan

```yaml
dependencies:
  archive: ^3.4.10  # Untuk membaca format ZIP (DOCX)
```

### File yang Dimodifikasi

1. `pubspec.yaml` - Menambahkan package `archive`
2. `lib/screens/teacher/exam_creation_screen.dart` - Logic import dan parsing
3. `lib/screens/teacher/exam_import_screen.dart` - Logic import dan parsing

### Method Utama

1. `_parseDocxToText(Uint8List bytes)` - Mengekstrak teks dari file .docx
2. `_extractTextFromDocxXml(String xmlContent)` - Parse XML dan tambahkan line breaks
3. `_parseFiles()` - Mendeteksi ekstensi dan memilih metode parsing
4. `_parseQuestions(String content)` - Parse konten soal menjadi struktur data

## Error Handling

### Pesan Error yang Mungkin Muncul

| | Solusi |
|---- Error | Penyebab---|----------|--------|
| "Ekstensi tidak didukung" | File bukan .txt atau .docx | Gunakan format yang didukung |
| "Parsed 0 MC questions" | Format tidak sesuai template | Periksa format file |
| "Gagal memilih file" | File corrupted atau permission | Coba file lain |

## Rencana Pengembangan

### Masa Depan (Jika Diperlukan)

1. **Import PDF** - Memerlukan:
   - Riset package PDF yang tepat
   - Implementasi OCR fallback jika teks tidak bisa diekstrak
   - Testing ekstensif untuk akurasi

2. **Export soal** - Export soal ke .docx atau .pdf

3. **Template Builder** - UI untuk membuat soal tanpa perlu file eksternal

---

*Terakhir diupdate: 21 Februari 2026*
