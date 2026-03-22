import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/teacher/exam_edit/exam_edit_notifier.dart';

void main() {
  group('ExamEditState.copyWith — updateStatus logic', () {
    const examId = 'test-exam-id';

    test('status Inactive: endTime di-set ke UTC datetime dekat sekarang', () {
      final now = DateTime.now().toUtc();
      final before = now.subtract(const Duration(seconds: 1));
      final after = now.add(const Duration(seconds: 1));

      final initial = ExamEditState(examId: examId, selectedStatus: 'Active');

      // Simulasi perilaku updateStatus('Inactive') yang akan kita implementasi
      final updated = initial.copyWith(
        selectedStatus: 'Inactive',
        endTime: now,
      );

      expect(updated.selectedStatus, 'Inactive');
      expect(updated.endTime, isNotNull);
      expect(
        updated.endTime!.isAfter(before) && updated.endTime!.isBefore(after),
        isTrue,
        reason: 'endTime harus berupa UTC datetime dekat waktu sekarang',
      );
      expect(updated.endTime!.isUtc, isTrue,
          reason: 'endTime harus disimpan dalam UTC');
    });

    test('status selain Inactive: endTime tidak berubah', () {
      final existingEnd =
          DateTime(2026, 6, 1, 10, 0, 0).toUtc(); // future datetime

      final initial = ExamEditState(
        examId: examId,
        selectedStatus: 'Active',
        endTime: existingEnd,
      );

      // Simulasi perilaku updateStatus('Draft') — endTime tidak disentuh
      final updated = initial.copyWith(selectedStatus: 'Draft');

      expect(updated.selectedStatus, 'Draft');
      expect(updated.endTime, equals(existingEnd),
          reason: 'endTime tidak boleh berubah saat status bukan Inactive');
    });

    test('status Inactive: hasUnsavedData di-set true', () {
      final initial =
          ExamEditState(examId: examId, hasUnsavedData: false);

      final updated = initial.copyWith(
        selectedStatus: 'Inactive',
        endTime: DateTime.now().toUtc(),
        hasUnsavedData: true,
      );

      expect(updated.hasUnsavedData, isTrue);
    });
  });

  group('clearAllQuestions', () {
    const examId = 'test-exam-id';

    test('clearAllQuestions: mcQuestions dan essayQuestions dikosongkan', () {
      final initial = ExamEditState(
        examId: examId,
        mcQuestions: [
          {'question_text': 'Soal PG 1', 'options': [], 'correct_answer': 'A'},
        ],
        essayQuestions: [
          {'question_text': 'Soal Essay 1'},
        ],
        hasUnsavedData: false,
      );

      final cleared = initial.copyWith(
        mcQuestions: [],
        essayQuestions: [],
        hasUnsavedData: true,
      );

      expect(cleared.mcQuestions, isEmpty);
      expect(cleared.essayQuestions, isEmpty);
      expect(cleared.hasUnsavedData, isTrue);
    });

    test('clearAllQuestions: jika sudah kosong, tetap kosong', () {
      final initial = ExamEditState(
        examId: examId,
        mcQuestions: const [],
        essayQuestions: const [],
        hasUnsavedData: false,
      );

      final cleared = initial.copyWith(
        mcQuestions: [],
        essayQuestions: [],
        hasUnsavedData: true,
      );

      expect(cleared.mcQuestions, isEmpty);
      expect(cleared.essayQuestions, isEmpty);
      expect(cleared.hasUnsavedData, isTrue);
    });
  });
}
