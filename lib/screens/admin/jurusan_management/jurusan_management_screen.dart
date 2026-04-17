// ══════════════════════════════════════════════════════════════
// FILE   : jurusan_management_screen.dart
// Route  : /admin/jurusan
// Layout : ResponsiveLayoutWrapper — mobile card list, web 2-col grid
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import '../../../widgets/admin_bottom_navigation.dart';
import 'jurusan_management_notifier.dart';
import 'sections/jurusan_card.dart';
import 'sections/add_edit_jurusan_dialog.dart';

class JurusanManagementScreen extends ConsumerWidget {
  const JurusanManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(jurusanManagementProvider);

    final body = _JurusanBody(state: state);

    return ResponsiveLayoutWrapper(
      mobileChild: Scaffold(
        appBar: AppBar(title: const Text('Manajemen Jurusan')),
        body: body,
        floatingActionButton: FloatingActionButton(
          onPressed: () => showDialog(
            context: context,
            builder: (_) => const AddEditJurusanDialog(),
          ),
          child: const Icon(Icons.add),
        ),
        bottomNavigationBar: const AdminBottomNavigation(currentIndex: 2),
      ),
      webChild: Scaffold(
        appBar: AppBar(
          title: const Text('Manajemen Jurusan'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: ElevatedButton.icon(
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => const AddEditJurusanDialog(),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Jurusan'),
              ),
            ),
          ],
        ),
        body: body,
      ),
    );
  }
}

class _JurusanBody extends StatelessWidget {
  final JurusanManagementState state;

  const _JurusanBody({required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.jurusanList.isEmpty) {
      return const Center(
        child: Text('Belum ada jurusan. Tap + untuk menambahkan.'),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 768;
        final padding = const EdgeInsets.all(16);

        if (isDesktop) {
          // Grid 2 kolom di desktop
          return GridView.builder(
            padding: padding,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 0,
              childAspectRatio: 2.5,
            ),
            itemCount: state.jurusanList.length,
            itemBuilder: (_, i) => JurusanCard(jurusan: state.jurusanList[i]),
          );
        }

        // List vertikal di mobile
        return ListView.builder(
          padding: padding,
          itemCount: state.jurusanList.length,
          itemBuilder: (_, i) => JurusanCard(jurusan: state.jurusanList[i]),
        );
      },
    );
  }
}
