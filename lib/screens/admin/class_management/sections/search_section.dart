// ══════════════════════════════════════════════════════════════
// FILE   : search_section.dart
// SECTION: Search
// Fungsi : Menampilkan search bar untuk mencari kelas
// State  : ClassManagementState via classManagementProvider
// Methods: updateSearch()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../class_management_notifier.dart';

class SearchSection extends ConsumerWidget {
  final TextEditingController searchController;

  const SearchSection({super.key, required this.searchController});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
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
          hintText: 'Cari kelas berdasarkan nama, deskripsi, atau tingkat...',
          hintStyle: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant),
          prefixIcon: Icon(Icons.search,
              color: Theme.of(context).colorScheme.primary),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            borderSide:
                BorderSide(color: Theme.of(context).colorScheme.outline),
          ),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surface,
        ),
        onChanged: ref.read(classManagementProvider.notifier).updateSearch,
      ),
    );
  }
}
