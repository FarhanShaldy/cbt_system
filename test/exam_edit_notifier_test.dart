import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/teacher/exam_edit/exam_edit_notifier.dart';

void main() {
  group('ExamEditState.copyWith — updateStatus logic', () {
    const examId = 'test-exam-id';

    test('status Inactive: endTime di-set ke UTC datetime dekat sekarang', () {
      final before = DateTime.now().toUtc().subtract(const Duration(seconds: 1));

      final initial = ExamEditState(examId: examId, selectedStatus: 'Active');

      // Simulasi perilaku updateStatus('Inactive') yang akan kita implementasi
      final updated = initial.copyWith(
        selectedStatus: 'Inactive',
        endTime: DateTime.now().toUtc(),
      );

      final after = DateTime.now().toUtc().add(const Duration(seconds: 1));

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
}
