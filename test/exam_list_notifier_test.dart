import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/student/exam_list/exam_list_notifier.dart';

void main() {
  group('ExamListState.copyWith', () {
    test('isLoading diupdate, field lain dipertahankan', () {
      const initial = ExamListState(
        allExams: [{'id': '1', 'title': 'Ujian A'}],
        isLoading: false,
      );
      final result = initial.copyWith(isLoading: true);
      expect(result.isLoading, isTrue);
      expect(result.allExams, equals(initial.allExams));
    });

    test('errorMessage: null → dihapus (null-passthrough intentional)', () {
      const initial = ExamListState(errorMessage: 'Ada error');
      final result = initial.copyWith(errorMessage: null);
      expect(result.errorMessage, isNull);
    });

    test('studentClass: null → di-reset (null-passthrough intentional)', () {
      final initial = ExamListState(studentClass: {'name': 'X IPA 1'});
      final result = initial.copyWith(studentClass: null);
      expect(result.studentClass, isNull);
    });

    test('completedExamResultIds diupdate dengan map baru', () {
      const initial = ExamListState();
      final newMap = {'exam-1': 'result-1', 'exam-2': 'result-2'};
      final result = initial.copyWith(completedExamResultIds: newMap);
      expect(result.completedExamResultIds, equals(newMap));
    });

    test('selectedSubject dan selectedExamType diupdate', () {
      const initial = ExamListState();
      final result = initial.copyWith(
        selectedSubject: 'Matematika',
        selectedExamType: 'UTS',
      );
      expect(result.selectedSubject, 'Matematika');
      expect(result.selectedExamType, 'UTS');
    });

    test('tanpa parameter → non-nullable dipertahankan, nullable di-reset ke null', () {
      final initial = ExamListState(
        allExams: [{'id': '1'}],
        completedExamResultIds: {'e1': 'r1'},
        isLoading: false,
        errorMessage: 'err',
        studentClass: {'name': 'X IPA 1'},
        selectedSubject: 'Matematika',
        selectedExamType: 'UTS',
        searchQuery: 'test',
      );
      final result = initial.copyWith();
      expect(result.allExams, equals(initial.allExams));
      expect(result.completedExamResultIds, equals(initial.completedExamResultIds));
      expect(result.isLoading, isFalse);
      expect(result.errorMessage, isNull);    // null-passthrough
      expect(result.studentClass, isNull);    // null-passthrough
      expect(result.selectedSubject, 'Matematika');
      expect(result.selectedExamType, 'UTS');
      expect(result.searchQuery, 'test');
    });
  });

  group('ExamListNotifier.formatDateTime', () {
    test('UTC 17:00 dikonversi ke WIB 00:00 hari berikutnya', () {
      final utc = DateTime.utc(2026, 3, 29, 17, 0, 0);
      expect(ExamListNotifier.formatDateTime(utc), '30/03/2026 00:00 WIB');
    });

    test('UTC 00:00 dikonversi ke WIB 07:00', () {
      final utc = DateTime.utc(2026, 3, 29, 0, 0, 0);
      expect(ExamListNotifier.formatDateTime(utc), '29/03/2026 07:00 WIB');
    });

    test('padding dua digit pada hari/bulan/jam/menit', () {
      // WIB: 05/01/2026 09:05
      final utc = DateTime.utc(2026, 1, 5, 2, 5, 0);
      expect(ExamListNotifier.formatDateTime(utc), '05/01/2026 09:05 WIB');
    });
  });

  group('ExamListNotifier filter (via update methods)', () {
    late ExamListNotifier notifier;

    final exams = [
      {
        'id': '1',
        'title': 'Ujian Matematika UTS',
        'status': 'Active',
        'subjects': {'name': 'Matematika'},
        'exam_types': {'name': 'UTS', 'duration_minutes': 90},
        'start_time': '2026-03-29T00:00:00Z',
        'end_time': '2026-03-29T02:00:00Z',
      },
      {
        'id': '2',
        'title': 'Ujian Fisika UAS',
        'status': 'Active',
        'subjects': {'name': 'Fisika'},
        'exam_types': {'name': 'UAS', 'duration_minutes': 120},
        'start_time': '2026-03-29T00:00:00Z',
        'end_time': '2026-03-29T02:00:00Z',
      },
      {
        'id': '3',
        'title': 'Ujian Matematika UAS',
        'status': 'Scheduled',
        'subjects': {'name': 'Matematika'},
        'exam_types': {'name': 'UAS', 'duration_minutes': 120},
        'start_time': '2026-04-01T00:00:00Z',
        'end_time': '2026-04-01T02:00:00Z',
      },
    ];

    setUp(() {
      notifier = ExamListNotifier.forTest();
      // Seed allExams; filteredExams mulai kosong
      notifier.state = notifier.state.copyWith(
        allExams: exams,
        filteredExams: exams,
      );
    });

    tearDown(() => notifier.dispose());

    test('updateSearchQuery "matematika" → hanya exam dengan title/subject mengandung "matematika"', () {
      notifier.updateSearchQuery('matematika');
      expect(notifier.state.filteredExams.length, 2);
      expect(
        notifier.state.filteredExams.map((e) => e['id']),
        containsAll(['1', '3']),
      );
    });

    test('updateSearchQuery kosong → semua exam', () {
      notifier.state = notifier.state.copyWith(
        searchQuery: 'fisika',
        studentClass: null,
      );
      notifier.updateSearchQuery('');
      expect(notifier.state.filteredExams.length, 3);
    });

    test('updateSelectedSubject "Fisika" → hanya exam Fisika', () {
      notifier.updateSelectedSubject('Fisika');
      expect(notifier.state.filteredExams.length, 1);
      expect(notifier.state.filteredExams.first['id'], '2');
    });

    test('updateSelectedExamType "UTS" → hanya exam UTS', () {
      notifier.updateSelectedExamType('UTS');
      expect(notifier.state.filteredExams.length, 1);
      expect(notifier.state.filteredExams.first['id'], '1');
    });

    test('kombinasi subject + examType → filter bertumpuk', () {
      notifier.updateSelectedSubject('Matematika');
      notifier.updateSelectedExamType('UAS');
      expect(notifier.state.filteredExams.length, 1);
      expect(notifier.state.filteredExams.first['id'], '3');
    });

    test('filter tidak match → filteredExams kosong', () {
      notifier.updateSelectedSubject('Kimia');
      expect(notifier.state.filteredExams, isEmpty);
    });

    test('selectedSubject dipertahankan setelah updateSearchQuery', () {
      notifier.updateSelectedSubject('Matematika');
      notifier.updateSearchQuery('UAS');
      expect(notifier.state.selectedSubject, 'Matematika');
      expect(notifier.state.filteredExams.length, 1);
      expect(notifier.state.filteredExams.first['id'], '3');
    });

    test('searchQuery dipertahankan di state setelah updateSearchQuery', () {
      notifier.updateSearchQuery('fisika');
      expect(notifier.state.searchQuery, 'fisika');
    });

    test('selectedSubject dipertahankan di state setelah update', () {
      notifier.updateSelectedSubject('Matematika');
      expect(notifier.state.selectedSubject, 'Matematika');
    });
  });
}
