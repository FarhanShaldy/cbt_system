// ══════════════════════════════════════════════════════════════
// FILE   : jurusan_management_screen.dart
// Route  : /admin/jurusan
// Layout : ResponsiveLayoutWrapper — mobile card list, web 2-col grid
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import '../../../widgets/admin_bottom_navigation.dart';
import 'jurusan_management_notifier.dart';
import 'sections/jurusan_card.dart';
import 'sections/add_edit_jurusan_dialog.dart';

class JurusanManagementScreen extends ConsumerStatefulWidget {
  const JurusanManagementScreen({super.key});

  @override
  ConsumerState<JurusanManagementScreen> createState() =>
      _JurusanManagementScreenState();
}

class _JurusanManagementScreenState
    extends ConsumerState<JurusanManagementScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      ref
          .read(jurusanManagementProvider.notifier)
          .updateSearch(_searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddDialog() {
    showDialog(
      context: context,
      builder: (_) => const AddEditJurusanDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(jurusanManagementProvider);
    final body = _JurusanBody(
      state: state,
      searchController: _searchController,
    );

    return ResponsiveLayoutWrapper(
      mobileChild: Scaffold(
        appBar: AppBar(
          title: const Text('Manajemen Jurusan'),
          backgroundColor: AppTheme.primaryBlue,
          foregroundColor: AppTheme.pureWhite,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
              onPressed: () =>
                  ref.read(jurusanManagementProvider.notifier).loadData(),
            ),
          ],
        ),
        body: body,
        floatingActionButton: FloatingActionButton(
          onPressed: _showAddDialog,
          backgroundColor: AppTheme.materialGreen,
          child: const Icon(Icons.add, color: AppTheme.pureWhite),
        ),
        bottomNavigationBar: const AdminBottomNavigation(currentIndex: 2),
      ),
      webChild: Scaffold(
        appBar: AppBar(
          title: const Text('Manajemen Jurusan'),
          backgroundColor: AppTheme.primaryBlue,
          foregroundColor: AppTheme.pureWhite,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
              onPressed: () =>
                  ref.read(jurusanManagementProvider.notifier).loadData(),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16, left: 8),
              child: ElevatedButton.icon(
                onPressed: _showAddDialog,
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
  final TextEditingController searchController;

  const _JurusanBody({
    required this.state,
    required this.searchController,
  });

  @override
  Widget build(BuildContext context) {
    final filtered = state.filteredJurusanList;

    return Column(
      children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Cari jurusan...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => searchController.clear(),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ),

        // List / grid
        Expanded(
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : filtered.isEmpty
                  ? Center(
                      child: Text(
                        state.searchQuery.isNotEmpty
                            ? 'Jurusan tidak ditemukan.'
                            : 'Belum ada jurusan. Tap + untuk menambahkan.',
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final isDesktop = constraints.maxWidth >= 768;
                        const padding = EdgeInsets.all(16);

                        if (isDesktop) {
                          return GridView.builder(
                            padding: padding,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 8,
                              childAspectRatio: 1.8,
                            ),
                            itemCount: filtered.length,
                            itemBuilder: (_, i) =>
                                JurusanCard(jurusan: filtered[i]),
                          );
                        }

                        return ListView.builder(
                          padding: padding,
                          itemCount: filtered.length,
                          itemBuilder: (_, i) =>
                              JurusanCard(jurusan: filtered[i]),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
