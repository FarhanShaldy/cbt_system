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
