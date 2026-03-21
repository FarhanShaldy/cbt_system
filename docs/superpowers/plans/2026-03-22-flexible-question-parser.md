# Flexible Question Parser Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Membuat parser soal dan kunci jawaban mendukung berbagai format header (A. Pilihan Ganda, B. Uraian, SOAL, dll) via keyword-based detection, dengan auto-detect tipe soal per item ketika header tidak eksplisit.

**Architecture:** Tambah helper `_detectSectionHeader()` di `ExamCreationNotifier` untuk menggantikan hardcoded header check. Refactor `_parseQuestionsRaw` untuk mendukung mode `'auto'` (deteksi tipe per soal berdasarkan ada/tidaknya pilihan a–d). Refactor `_parseAnswersRaw` menggunakan helper yang sama.

**Tech Stack:** Flutter, Dart, Riverpod, `flutter test` untuk unit test parsing logic.

---

### Task 1: Unit test infrastructure + test `_detectSectionHeader`

**Files:**
- Create: `test/parser_test.dart`
- Modify: `lib/screens/teacher/exam_creation/exam_creation_notifier.dart` (tambah `_detectSectionHeader`)

> **Catatan:** `_detectSectionHeader` adalah private method di `ExamCreationNotifier`. Untuk keperluan test, ekstrak logikanya ke top-level function `detectSectionHeader` (tanpa underscore) yang di-export dari file notifier, kemudian panggil fungsi itu dari dalam method `_detectSectionHeader`. Ini memungkinkan unit test tanpa perlu meng-instantiate provider.

- [ ] **Step 1: Buat file test dengan failing tests untuk `detectSectionHeader`**

Buat `test/parser_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/teacher/exam_creation/exam_creation_notifier.dart';

void main() {
  group('detectSectionHeader', () {
    // MC keywords
    test('mengenali "A. Pilihan Ganda"', () {
      expect(detectSectionHeader('A. Pilihan Ganda'), 'mc');
    });
    test('mengenali "SOAL PILIHAN GANDA"', () {
      expect(detectSectionHeader('SOAL PILIHAN GANDA'), 'mc');
    });
    test('mengenali "---MULTIPLE CHOICE---"', () {
      expect(detectSectionHeader('---MULTIPLE CHOICE---'), 'mc');
    });
    test('mengenali "---MC---"', () {
      expect(detectSectionHeader('---MC---'), 'mc');
    });
    test('mengenali "I. Multiple Choice"', () {
      expect(detectSectionHeader('I. Multiple Choice'), 'mc');
    });

    // Essay keywords
    test('mengenali "B. Uraian"', () {
      expect(detectSectionHeader('B. Uraian'), 'essay');
    });
    test('mengenali "---ESSAY---"', () {
      expect(detectSectionHeader('---ESSAY---'), 'essay');
    });
    test('mengenali "Soal Uraian"', () {
      expect(detectSectionHeader('Soal Uraian'), 'essay');
    });

    // Auto-detect (SOAL tanpa tipe)
    test('mengenali "SOAL"', () {
      expect(detectSectionHeader('SOAL'), 'auto');
    });
    test('mengenali "SOAL:"', () {
      expect(detectSectionHeader('SOAL:'), 'auto');
    });
    test('mengenali "SOAL 1"', () {
      expect(detectSectionHeader('SOAL 1'), 'auto');
    });
    test('mengenali "SOAL BAGIAN 2"', () {
      expect(detectSectionHeader('SOAL BAGIAN 2'), 'auto');
    });

    // Bukan header
    test('baris dimulai angka → null', () {
      expect(detectSectionHeader('1. Soal ini tentang apa?'), null);
    });
    test('teks soal panjang mengandung "soal" → null', () {
      expect(detectSectionHeader('Tuliskan pengertian soal cerita dengan lengkap!'), null);
    });
    test('baris kosong → null', () {
      expect(detectSectionHeader(''), null);
    });
    test('teks biasa → null', () {
      expect(detectSectionHeader('Jawablah dengan benar!'), null);
    });

    // Prioritas MC > Essay
    test('baris mengandung MC dan Essay → mc menang', () {
      expect(detectSectionHeader('Soal Pilihan Ganda dan Uraian'), 'mc');
    });
  });
}
```

- [ ] **Step 2: Jalankan test — pastikan GAGAL karena `detectSectionHeader` belum ada**

```bash
cd E:/Kuliah/Repo/cbt_system
C:/dev/flutter/bin/flutter.bat test test/parser_test.dart
```

Expected: error compile "detectSectionHeader not defined".

- [ ] **Step 3: Tambah top-level function `detectSectionHeader` di notifier**

Di `lib/screens/teacher/exam_creation/exam_creation_notifier.dart`, tambah setelah semua import (sebelum class `ExamCreationState`):

```dart
/// Deteksi apakah [line] adalah header seksi soal.
/// Return: 'mc', 'essay', 'auto', atau null (bukan header).
/// Prioritas: MC > Essay > auto.
String? detectSectionHeader(String line) {
  final trimmed = line.trim();
  if (trimmed.isEmpty) return null;
  // Baris diawali angka → bukan header
  if (RegExp(r'^\d').hasMatch(trimmed)) return null;

  final lower = trimmed.toLowerCase();

  // MC (prioritas tertinggi)
  if (lower.contains('pilihan ganda') ||
      lower.contains('multiple choice') ||
      lower.contains('---mc---') ||
      lower.contains('---multiple choice---')) {
    return 'mc';
  }

  // Essay
  if (lower.contains('uraian') ||
      lower.contains('essay') ||
      lower.contains('---essay---')) {
    return 'essay';
  }

  // Auto-detect: baris pendek yang didominasi kata "soal"
  if (RegExp(r'^[a-z\d\s\.\:\-]{0,5}soal[a-z\d\s\.\:\-]{0,20}$')
      .hasMatch(lower)) {
    return 'auto';
  }

  return null;
}
```

Kemudian tambah private wrapper di dalam `ExamCreationNotifier` (setelah method `_formatListPrefix`):

```dart
String? _detectSectionHeader(String line) => detectSectionHeader(line);
```

- [ ] **Step 4: Jalankan test — pastikan LULUS**

```bash
C:/dev/flutter/bin/flutter.bat test test/parser_test.dart
```

Expected: semua test PASS.

- [ ] **Step 5: Commit**

```bash
git add test/parser_test.dart lib/screens/teacher/exam_creation/exam_creation_notifier.dart
git commit -m "feat: add detectSectionHeader with keyword-based detection and unit tests"
```

---

### Task 2: Refactor `_parseQuestionsRaw` — support flexible headers + auto-detect mode

**Files:**
- Modify: `lib/screens/teacher/exam_creation/exam_creation_notifier.dart:654-757`
- Modify: `test/parser_test.dart` (tambah test untuk `_parseQuestionsRaw` via integration test helper)

- [ ] **Step 1: Tambah test untuk parser dengan format baru**

Tambahkan ke `test/parser_test.dart` — group baru setelah group `detectSectionHeader`:

```dart
  group('parseQuestionsRaw (via helper)', () {
    // Test dengan format baru: A. Pilihan Ganda / B. Uraian
    test('format "A. Pilihan Ganda" + "B. Uraian" — parse benar', () {
      const input = '''
A. Pilihan Ganda

1. Soal MC pertama?
a. Opsi A
b. Opsi B
c. Opsi C
d. Opsi D

B. Uraian

1. Soal essay pertama?
''';
      final result = parseQuestionsRaw(input);
      expect(result['mc']!.length, 1);
      expect(result['essay']!.length, 1);
      expect(result['mc']![0]['question_text'], 'Soal MC pertama?');
      expect((result['mc']![0]['options'] as List).length, 4);
      expect(result['essay']![0]['question_text'], 'Soal essay pertama?');
    });

    // Test auto-detect mode (header SOAL)
    test('format "SOAL" auto-detect — MC dan Essay terdeteksi', () {
      const input = '''
SOAL

1. Soal dengan pilihan?
a. Opsi A
b. Opsi B
c. Opsi C
d. Opsi D

2. Soal tanpa pilihan?

3. Soal MC lagi?
a. Opsi A
b. Opsi B
c. Opsi C
d. Opsi D
''';
      final result = parseQuestionsRaw(input);
      expect(result['mc']!.length, 2);
      expect(result['essay']!.length, 1);
    });

    // Test tanpa header (default auto-detect)
    test('file tanpa header → semua soal diproses sebagai auto-detect', () {
      const input = '''
1. Soal MC?
a. Opsi A
b. Opsi B
c. Opsi C
d. Opsi D

2. Soal essay?
''';
      final result = parseQuestionsRaw(input);
      expect(result['mc']!.length, 1);
      expect(result['essay']!.length, 1);
    });

    // Test backward compat: format lama tetap bekerja
    test('format lama ---MULTIPLE CHOICE--- tetap bekerja', () {
      const input = '''
---MULTIPLE CHOICE---
1. Soal lama?
a. A
b. B
c. C
d. D

---ESSAY---
1. Essay lama?
''';
      final result = parseQuestionsRaw(input);
      expect(result['mc']!.length, 1);
      expect(result['essay']!.length, 1);
    });

    // Test MC tanpa pilihan di seksi 'mc' eksplisit → soal di-drop diam-diam
    test('MC tanpa pilihan di seksi mc → tidak tersimpan', () {
      const input = '''
---MULTIPLE CHOICE---
1. Soal MC tanpa pilihan?
''';
      final result = parseQuestionsRaw(input);
      expect(result['mc']!.length, 0); // dropped, bukan error
      expect(result['essay']!.length, 0);
    });

    // Test soal terakhir di auto-detect tidak hilang (EOF flush)
    test('soal terakhir di auto-detect tersimpan', () {
      const input = '''
SOAL
1. Soal essay terakhir tanpa trailing newline?''';
      final result = parseQuestionsRaw(input);
      expect(result['essay']!.length, 1);
      expect(result['essay']![0]['question_text'], 'Soal essay terakhir tanpa trailing newline?');
    });
  });
```

Tambah juga top-level function `parseQuestionsRaw` di notifier (untuk test):

```dart
/// Exposed for testing. Same logic as ExamCreationNotifier._parseQuestionsRaw.
Map<String, List<Map<String, dynamic>>> parseQuestionsRaw(String content) {
  // implementasi dipindah ke sini dari _parseQuestionsRaw
  // _parseQuestionsRaw tinggal memanggil fungsi ini
}
```

- [ ] **Step 2: Jalankan test — pastikan GAGAL**

```bash
C:/dev/flutter/bin/flutter.bat test test/parser_test.dart
```

Expected: error compile "parseQuestionsRaw not defined".

- [ ] **Step 3: Ekstrak `_parseQuestionsRaw` ke top-level `parseQuestionsRaw` dan refactor**

Ganti isi method `_parseQuestionsRaw` di notifier dengan:

```dart
Map<String, List<Map<String, dynamic>>> _parseQuestionsRaw(String content) =>
    parseQuestionsRaw(content);
```

Tambah top-level function setelah `detectSectionHeader`:

```dart
/// Exposed for testing. Parses questions content into mc/essay lists.
Map<String, List<Map<String, dynamic>>> parseQuestionsRaw(String content) {
  final result = <String, List<Map<String, dynamic>>>{
    'mc': [],
    'essay': [],
  };

  try {
    final lines = content.split('\n');
    // Default 'auto': file tanpa header langsung di-auto-detect
    String currentSection = 'auto';
    int currentQuestionNum = 0;
    Map<String, dynamic>? currentQuestion;
    List<String> currentOptions = [];

    void flushCurrentQuestion() {
      if (currentQuestion == null) return;
      if (currentSection == 'mc') {
        if (currentOptions.isNotEmpty) {
          currentQuestion!['options'] = currentOptions;
          result['mc']!.add(currentQuestion!);
        } else {
          debugPrint('[ExamCreation] Soal MC nomor '
              '${currentQuestion!['question_number']} tidak memiliki pilihan — dilewati.');
        }
      } else if (currentSection == 'essay') {
        result['essay']!.add(currentQuestion!);
      } else if (currentSection == 'auto') {
        if (currentOptions.isNotEmpty) {
          currentQuestion!['question_type'] = 'MultipleChoice';
          currentQuestion!['options'] = currentOptions;
          result['mc']!.add(currentQuestion!);
        } else {
          currentQuestion!['question_type'] = 'Essay';
          result['essay']!.add(currentQuestion!);
        }
      }
      currentQuestion = null;
      currentOptions = [];
    }

    for (var line in lines) {
      line = line.trim();

      final detectedSection = detectSectionHeader(line);
      if (detectedSection != null) {
        flushCurrentQuestion();
        currentSection = detectedSection;
        continue;
      }

      if (line.isEmpty) continue;

      if (currentSection == 'mc' || currentSection == 'auto') {
        final questionMatch =
            RegExp(r'^(\d+)[\.\)]\s*(.+)').firstMatch(line);
        if (questionMatch != null) {
          flushCurrentQuestion();
          currentQuestionNum = int.parse(questionMatch.group(1)!);
          currentQuestion = {
            'question_number': currentQuestionNum,
            'question_type': 'MultipleChoice',
            'question_text': questionMatch.group(2)!.trim(),
            'points': 1,
          };
        } else if (currentQuestion != null) {
          final optionMatch =
              RegExp(r'^([a-dA-D])[\.\)]\s*(.+)').firstMatch(line);
          if (optionMatch != null) {
            currentOptions.add(optionMatch.group(2)!.trim());
          }
        }
      } else if (currentSection == 'essay') {
        final questionMatch =
            RegExp(r'^(\d+)[\.\)]\s*(.+)').firstMatch(line);
        if (questionMatch != null) {
          flushCurrentQuestion();
          currentQuestionNum = int.parse(questionMatch.group(1)!);
          currentQuestion = {
            'question_number': currentQuestionNum,
            'question_type': 'Essay',
            'question_text': questionMatch.group(2)!.trim(),
            'points': 1,
          };
        }
      }
    }

    // EOF flush: simpan soal terakhir
    flushCurrentQuestion();
  } catch (e) {
    debugPrint('[ExamCreation] Error in _parseQuestionsRaw: $e');
  }

  return result;
}
```

- [ ] **Step 4: Jalankan test — pastikan LULUS**

```bash
C:/dev/flutter/bin/flutter.bat test test/parser_test.dart
```

Expected: semua test PASS.

- [ ] **Step 5: Jalankan `flutter analyze` — pastikan tidak ada error baru**

```bash
C:/dev/flutter/bin/flutter.bat analyze lib/screens/teacher/exam_creation/exam_creation_notifier.dart
```

Expected: 0 errors, 0 warnings (info boleh ada).

- [ ] **Step 6: Commit**

```bash
git add test/parser_test.dart lib/screens/teacher/exam_creation/exam_creation_notifier.dart
git commit -m "feat: refactor _parseQuestionsRaw — flexible headers + auto-detect mode"
```

---

### Task 3: Refactor `_parseAnswersRaw` — flexible headers

**Files:**
- Modify: `lib/screens/teacher/exam_creation/exam_creation_notifier.dart:759-801`
- Modify: `test/parser_test.dart` (tambah test answers parser)

- [ ] **Step 1: Tambah test untuk answers parser**

Tambahkan ke `test/parser_test.dart`:

```dart
  group('parseAnswersRaw (via helper)', () {
    test('format baru "A. Pilihan Ganda" + "B. Uraian"', () {
      const input = '''
A. Pilihan Ganda
1. a
2. c

B. Uraian
1. keyword1, keyword2
2. keyword3, keyword4
''';
      final result = parseAnswersRaw(input);
      expect(result['mc']![1], 'a');
      expect(result['mc']![2], 'c');
      expect(result['essay']![1], 'keyword1, keyword2');
    });

    test('format lama ---MULTIPLE CHOICE--- tetap bekerja', () {
      const input = '''
---MULTIPLE CHOICE---
1. b

---ESSAY---
1. keyword
''';
      final result = parseAnswersRaw(input);
      expect(result['mc']![1], 'b');
      expect(result['essay']![1], 'keyword');
    });

    test('tanpa header → semua jawaban masuk mc (fallback)', () {
      const input = '''
1. a
2. b
''';
      final result = parseAnswersRaw(input);
      expect(result['mc']![1], 'a');
      expect(result['mc']![2], 'b');
      expect(result['essay']!.isEmpty, true);
    });
  });
```

Tambah top-level function `parseAnswersRaw` di notifier (di bawah `parseQuestionsRaw`):

```dart
/// Exposed for testing. Parses answers content into mc/essay maps.
Map<String, Map<int, String>> parseAnswersRaw(String content) {
  // implementasi dipindah ke sini
}
```

- [ ] **Step 2: Jalankan test — pastikan GAGAL**

```bash
C:/dev/flutter/bin/flutter.bat test test/parser_test.dart
```

Expected: error compile "parseAnswersRaw not defined".

- [ ] **Step 3: Ekstrak `_parseAnswersRaw` ke top-level `parseAnswersRaw` dan refactor**

Ganti isi method `_parseAnswersRaw` di notifier dengan:

```dart
Map<String, Map<int, String>> _parseAnswersRaw(String content) =>
    parseAnswersRaw(content);
```

Tambah top-level function setelah `parseQuestionsRaw`:

```dart
/// Exposed for testing. Parses answers content into mc/essay maps.
Map<String, Map<int, String>> parseAnswersRaw(String content) {
  final result = <String, Map<int, String>>{
    'mc': {},
    'essay': {},
  };

  try {
    final lines = content.split('\n');
    // Default 'mc': jika tidak ada header, semua jawaban dianggap MC
    String currentSection = 'mc';
    bool hasSeenHeader = false;

    for (var line in lines) {
      line = line.trim();

      final detectedSection = detectSectionHeader(line);
      if (detectedSection != null && detectedSection != 'auto') {
        currentSection = detectedSection;
        hasSeenHeader = true;
        continue;
      }

      if (line.isEmpty) continue;

      final answerMatch = RegExp(r'^(\d+)[\.\)]\s*(.+)').firstMatch(line);
      if (answerMatch != null) {
        final questionNum = int.parse(answerMatch.group(1)!);
        final answer = answerMatch.group(2)!.trim();

        if (currentSection == 'mc') {
          result['mc']![questionNum] = answer.toLowerCase();
        } else if (currentSection == 'essay') {
          result['essay']![questionNum] = answer;
        }
      }
    }

    if (!hasSeenHeader && result['mc']!.isNotEmpty) {
      debugPrint('[ExamCreation] Kunci jawaban tanpa header — semua jawaban '
          'diperlakukan sebagai MC (fallback). Pastikan header seksi '
          'ditambahkan jika soal menggunakan format SOAL (auto-detect).');
    }
  } catch (e) {
    debugPrint('[ExamCreation] Error in _parseAnswersRaw: $e');
  }

  return result;
}
```

- [ ] **Step 4: Jalankan test — pastikan semua LULUS**

```bash
C:/dev/flutter/bin/flutter.bat test test/parser_test.dart
```

Expected: semua test PASS.

- [ ] **Step 5: Commit**

```bash
git add test/parser_test.dart lib/screens/teacher/exam_creation/exam_creation_notifier.dart
git commit -m "feat: refactor _parseAnswersRaw — flexible headers with fallback"
```

---

### Task 4: Update template di FileUploadSection + update dokumentasi

**Files:**
- Modify: `lib/screens/teacher/exam_creation/sections/file_upload_section.dart:134-151`
- Modify: `docs/for TA/import_questions_feature.md`

- [ ] **Step 1: Update `_showTemplateContent` di `file_upload_section.dart`**

Ganti method `_showTemplateContent` (baris 134–171):

```dart
void _showTemplateContent(BuildContext context, String type) {
  final content = type == 'questions'
      ? '''Format 1 — Dua seksi (disarankan):

A. Pilihan Ganda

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

B. Uraian

1. Pertanyaan essay pertama?
2. Pertanyaan essay kedua?

---
Format 2 — Satu seksi campuran (auto-detect):

SOAL

1. Pertanyaan pilihan ganda?
   a. Opsi A
   b. Opsi B
   c. Opsi C
   d. Opsi D

2. Pertanyaan essay? (tanpa pilihan = otomatis essay)

---
Catatan: Format lama ---MULTIPLE CHOICE--- dan ---ESSAY---
masih didukung.'''
      : '''Format 1 — Dua seksi:

A. Pilihan Ganda
1. a
2. c
3. b

B. Uraian
1. keyword1, keyword2, keyword3
2. keyword4, keyword5

---
Catatan: Penomoran per seksi dimulai dari 1.
Format lama ---MULTIPLE CHOICE--- dan ---ESSAY--- masih didukung.''';

  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Template ${type == 'questions' ? 'Soal' : 'Kunci Jawaban'}'),
      content: SingleChildScrollView(
        child: SelectableText(
          content,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}
```

- [ ] **Step 2: Update `docs/for TA/import_questions_feature.md`**

Ganti bagian `## Cara Menggunakan` dengan konten berikut (dari baris `## Cara Menggunakan` hingga sebelum `## Implementasi Teknis`):

```markdown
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

- [ ] **Step 3: Jalankan `flutter analyze` — pastikan bersih**

```bash
C:/dev/flutter/bin/flutter.bat analyze lib/screens/teacher/exam_creation/sections/file_upload_section.dart
```

Expected: 0 errors.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/teacher/exam_creation/sections/file_upload_section.dart "docs/for TA/import_questions_feature.md"
git commit -m "feat: update template dialog and docs for flexible parser format"
```

---

### Task 5: Verifikasi manual end-to-end

- [ ] **Step 1: Jalankan seluruh test suite**

```bash
C:/dev/flutter/bin/flutter.bat test
```

Expected: semua test PASS.

- [ ] **Step 2: Hot restart app dan test manual**

Test dengan file soal format baru:

1. Buat file `.txt` dengan header `A. Pilihan Ganda` dan `B. Uraian` → upload → verifikasi soal ter-preview benar
2. Buat file `.txt` dengan header `SOAL` (campuran MC + Essay) → upload → verifikasi auto-detect benar
3. Upload file dengan format lama `---MULTIPLE CHOICE---` → verifikasi backward compat
4. Buka dialog template → verifikasi template baru tampil dengan benar

- [ ] **Step 3: Commit final (jika ada perubahan kecil dari testing)**

```bash
git add -p
git commit -m "fix: minor adjustments from manual testing"
```
