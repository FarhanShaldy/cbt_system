// ══════════════════════════════════════════════════════════════
// FILE   : subjects_screen.dart
// Route  : /teacher/subjects
// Fungsi : Daftar mata pelajaran yang ditugaskan ke guru ini
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'subjects_notifier.dart';
import 'sections/subject_card.dart';
import 'sections/bottom_nav_section.dart';

class SubjectsScreen extends ConsumerStatefulWidget {
  const SubjectsScreen({super.key});

  @override
  ConsumerState<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends ConsumerState<SubjectsScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      ref
          .read(subjectsProvider.notifier)
          .updateSearch(_searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  AppBar _buildAppBar() {
    return AppBar(
      title: const Text('Mata Pelajaran'),
      backgroundColor: AppTheme.primaryBlue,
      foregroundColor: AppTheme.pureWhite,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh',
          onPressed: () =>
              ref.read(subjectsProvider.notifier).refresh(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = _SubjectsBody(searchController: _searchController);

    return ResponsiveLayoutWrapper(
      mobileChild: Scaffold(
        appBar: _buildAppBar(),
        body: body,
        bottomNavigationBar: const BottomNavSection(),
      ),
      webChild: Scaffold(
        appBar: _buildAppBar(),
        body: body,
      ),
    );
  }
}

class _SubjectsBody extends ConsumerWidget {
  final TextEditingController searchController;

  const _SubjectsBody({required this.searchController});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(subjectsProvider);
    final notifier = ref.read(subjectsProvider.notifier);
    final filtered = state.filteredSubjects;

    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return _buildErrorState(context, state.errorMessage!, notifier);
    }

    return Column(
      children: [
        // Search bar
        Container(
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            boxShadow: [
              BoxShadow(
                color: AppTheme.grey500.withValues(alpha: 0.1),
                spreadRadius: 1,
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: searchController,
            decoration: InputDecoration(
              hintText: 'Cari mata pelajaran atau kelas...',
              hintStyle: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
              prefixIcon: Icon(Icons.search,
                  color: Theme.of(context).colorScheme.primary),
              suffixIcon: state.searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        searchController.clear();
                        notifier.updateSearch('');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                borderSide: BorderSide(color: AppTheme.grey300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                borderSide: const BorderSide(color: AppTheme.primaryBlue),
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainer,
            ),
            onChanged: notifier.updateSearch,
          ),
        ),

        // List
        Expanded(
          child: filtered.isEmpty
              ? _buildEmptyState(context, state)
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final isDesktop = constraints.maxWidth >= 768;

                    if (isDesktop) {
                      return GridView.builder(
                        padding: const EdgeInsets.all(AppTheme.spacingMd),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 12,
                          childAspectRatio: 2.2,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (_, i) =>
                            SubjectCard(subject: filtered[i]),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(AppTheme.spacingMd),
                      itemCount: filtered.length,
                      itemBuilder: (_, i) => Padding(
                        padding: const EdgeInsets.only(
                            bottom: AppTheme.spacingMd),
                        child: SubjectCard(subject: filtered[i]),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, SubjectsState state) {
    final isSearch = state.searchQuery.isNotEmpty;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isSearch ? Icons.search_off : Icons.menu_book_outlined,
            size: 64,
            color: Theme.of(context)
                .colorScheme
                .onSurface
                .withValues(alpha: 0.4),
          ),
          const SizedBox(height: 16),
          Text(
            isSearch
                ? 'Mata pelajaran tidak ditemukan.'
                : 'Belum ada mata pelajaran yang ditugaskan.',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
            textAlign: TextAlign.center,
          ),
          if (!isSearch) ...[
            const SizedBox(height: 8),
            Text(
              'Hubungi admin untuk penugasan mata pelajaran.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorState(
      BuildContext context, String message, SubjectsNotifier notifier) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline,
              size: 64, color: Theme.of(context).colorScheme.error),
          const SizedBox(height: 16),
          Text(
            'Terjadi Kesalahan',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: notifier.refresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}
