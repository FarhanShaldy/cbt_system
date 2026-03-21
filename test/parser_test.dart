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

  group('parseQuestionsRaw (via helper)', () {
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

    test('MC tanpa pilihan di seksi mc → tidak tersimpan', () {
      const input = '''
---MULTIPLE CHOICE---
1. Soal MC tanpa pilihan?
''';
      final result = parseQuestionsRaw(input);
      expect(result['mc']!.length, 0);
      expect(result['essay']!.length, 0);
    });

    test('soal terakhir di auto-detect tersimpan', () {
      const input = '''
SOAL
1. Soal essay terakhir tanpa trailing newline?''';
      final result = parseQuestionsRaw(input);
      expect(result['essay']!.length, 1);
      expect(result['essay']![0]['question_text'], 'Soal essay terakhir tanpa trailing newline?');
    });
  });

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
}
