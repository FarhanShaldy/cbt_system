import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exams_notifier.dart';

class SubjectFilterDialog extends ConsumerWidget {
  const SubjectFilterDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminExamsProvider);
    final notifier = ref.read(adminExamsProvider.notifier);

    return AlertDialog(
      title: const Text('Pilih Mata Pelajaran'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: const Text('Semua'),
              trailing: state.selectedSubject == 'Semua'
                  ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                  : null,
              onTap: () {
                notifier.updateSubjectFilter('Semua');
                Navigator.pop(context);
              },
            ),
            ...state.subjects.map((subject) => ListTile(
                  title: Text(subject['name'] ?? 'No Name'),
                  trailing: state.selectedSubject == subject['name']
                      ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                      : null,
                  onTap: () {
                    notifier.updateSubjectFilter(subject['name'] ?? 'Semua');
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
    );
  }
}
