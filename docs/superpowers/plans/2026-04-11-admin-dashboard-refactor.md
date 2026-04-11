# Admin Dashboard Refactor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor `admin_dashboard_screen.dart` menjadi folder `screens/admin/dashboard/` dengan notifier, 5 section widgets, dan hapus `admin_provider.dart`.

**Architecture:** Satu `AdminDashboardNotifier` (autoDispose) mengelola stats + activities dalam satu state. Screen hanya berisi Scaffold + guard body. Sections membaca state langsung via `ref.watch(adminDashboardProvider)` tanpa prop drilling.

**Tech Stack:** Flutter, Riverpod (StateNotifier), GoRouter, Supabase (via AdminService)

**Branch:** `refactor/admin-dashboard-screen`

---

## File Map

| Aksi | Path |
|------|------|
| CREATE | `lib/screens/admin/dashboard/dashboard_notifier.dart` |
| CREATE | `lib/screens/admin/dashboard/sections/welcome_section.dart` |
| CREATE | `lib/screens/admin/dashboard/sections/statistics_section.dart` |
| CREATE | `lib/screens/admin/dashboard/sections/management_section.dart` |
| CREATE | `lib/screens/admin/dashboard/sections/recent_activities_section.dart` |
| CREATE | `lib/screens/admin/dashboard/sections/bottom_nav_section.dart` |
| CREATE | `lib/screens/admin/dashboard/dashboard_screen.dart` |
| CREATE | `test/admin_dashboard_notifier_test.dart` |
| MODIFY | `lib/app_router.dart` |
| DELETE | `lib/screens/admin/admin_dashboard_screen.dart` |
| DELETE | `lib/providers/admin_provider.dart` |
| MODIFY | `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` |

---

## Task 1: Buat `dashboard_notifier.dart` + test

**Files:**
- Create: `lib/screens/admin/dashboard/dashboard_notifier.dart`
- Create: `test/admin_dashboard_notifier_test.dart`

- [ ] **Step 1: Buat folder struktur**

```bash
mkdir -p lib/screens/admin/dashboard/sections
```

- [ ] **Step 2: Tulis test terlebih dahulu**

Buat `test/admin_dashboard_notifier_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/admin/dashboard/dashboard_notifier.dart';

void main() {
  group('AdminDashboardState.copyWith', () {
    test('isLoading diupdate, field lain dipertahankan', () {
      final initial = AdminDashboardState(
        statistics: {'totalStudents': 10, 'totalTeachers': 5, 'totalClasses': 3, 'totalExams': 8},
        isLoading: false,
      );
      final result = initial.copyWith(isLoading: true);
      expect(result.isLoading, isTrue);
      expect(result.statistics, equals(initial.statistics));
      expect(result.recentActivities, equals(initial.recentActivities));
    });

    test('errorMessage: null → dihapus (null-passthrough intentional)', () {
      const initial = AdminDashboardState(errorMessage: 'Ada error');
      final result = initial.copyWith(errorMessage: null);
      expect(result.errorMessage, isNull);
    });

    test('statistics dipertahankan saat copyWith() tanpa parameter (pola ?? intentional)', () {
      final initial = AdminDashboardState(
        statistics: {'totalStudents': 5, 'totalTeachers': 2, 'totalClasses': 1, 'totalExams': 4},
      );
      final result = initial.copyWith();
      expect(result.statistics, equals(initial.statistics));
    });

    test('recentActivities diupdate dengan list baru', () {
      const initial = AdminDashboardState();
      final newList = [
        {'type': 'exam_created', 'title': 'Ujian Baru', 'subtitle': 'Oleh Guru A', 'timeAgo': '5 menit lalu', 'color': 'blue'},
      ];
      final result = initial.copyWith(recentActivities: newList);
      expect(result.recentActivities, equals(newList));
    });

    test('tanpa parameter → semua field dipertahankan kecuali errorMessage', () {
      final initial = AdminDashboardState(
        statistics: {'totalStudents': 10, 'totalTeachers': 5, 'totalClasses': 3, 'totalExams': 8},
        recentActivities: [{'type': 'exam_created'}],
        isLoading: false,
        errorMessage: 'err',
      );
      final result = initial.copyWith();
      expect(result.statistics, equals(initial.statistics));
      expect(result.recentActivities, equals(initial.recentActivities));
      expect(result.isLoading, isFalse);
      expect(result.errorMessage, isNull); // null-passthrough untuk errorMessage
    });
  });
}
```

- [ ] **Step 3: Jalankan test — pastikan FAIL (file belum ada)**

```bash
flutter test test/admin_dashboard_notifier_test.dart
```

Expected: Error "Target of URI doesn't exist"

- [ ] **Step 4: Buat `dashboard_notifier.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : dashboard_notifier.dart
// Fungsi : State management dan business logic untuk Admin Dashboard
// Provider: adminDashboardProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/admin_service.dart';
import '../../../providers/notification_provider.dart';

// ========= STATE =========

class AdminDashboardState {
  final Map<String, int>? statistics;
  final List<Map<String, dynamic>> recentActivities;
  final bool isLoading;
  final String? errorMessage;

  const AdminDashboardState({
    this.statistics,
    this.recentActivities = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  AdminDashboardState copyWith({
    Map<String, int>? statistics,
    List<Map<String, dynamic>>? recentActivities,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AdminDashboardState(
      statistics: statistics ?? this.statistics,
      recentActivities: recentActivities ?? this.recentActivities,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // null → clear error (intentional)
    );
  }
}

// ========= NOTIFIER =========

class AdminDashboardNotifier extends StateNotifier<AdminDashboardState> {
  final Ref _ref;

  AdminDashboardNotifier(this._ref) : super(const AdminDashboardState()) {
    loadDashboardData();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat stats dan activities secara paralel dari AdminService
  // Dipanggil otomatis saat notifier dibuat, dan oleh refresh()
  Future<void> loadDashboardData() async {
    debugPrint('=== [AdminDashboard] loadDashboardData() dipanggil ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final statsFuture = AdminService.getSystemStatistics();
      final activitiesFuture = AdminService.getSystemActivities();
      final stats = await statsFuture;
      final activities = await activitiesFuture;

      if (mounted) {
        state = state.copyWith(
          statistics: stats,
          recentActivities: activities,
          isLoading: false,
        );
        debugPrint('[AdminDashboard] Data berhasil dimuat');
      }
    } catch (e, stackTrace) {
      debugPrint('[AdminDashboard] ERROR loadDashboardData: $e');
      debugPrint('[AdminDashboard] StackTrace: $stackTrace');
      if (mounted) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: e.toString(),
        );
        _ref.read(notificationProvider.notifier).showError('Gagal memuat data dashboard');
      }
    }
    debugPrint('=== [AdminDashboard] loadDashboardData() SELESAI ===');
  }

  // ========= GROUP: Refresh =========

  // Refresh semua data dashboard
  // Dipanggil oleh: dashboard_screen.dart → RefreshIndicator.onRefresh
  Future<void> refresh() async {
    debugPrint('=== [AdminDashboard] refresh() dipanggil ===');
    await loadDashboardData();
  }
}

// ========= PROVIDER =========

final adminDashboardProvider =
    StateNotifierProvider.autoDispose<AdminDashboardNotifier, AdminDashboardState>(
  (ref) => AdminDashboardNotifier(ref),
);
```

- [ ] **Step 5: Jalankan test — pastikan PASS**

```bash
flutter test test/admin_dashboard_notifier_test.dart
```

Expected: All tests PASS (5 tests)

- [ ] **Step 6: Verifikasi analyze**

```bash
dart analyze lib/screens/admin/dashboard/dashboard_notifier.dart
```

Expected: No issues found.

- [ ] **Step 7: Commit**

```bash
git add lib/screens/admin/dashboard/dashboard_notifier.dart test/admin_dashboard_notifier_test.dart
git commit -m "feat: add AdminDashboardNotifier with autoDispose provider"
```

---

## Task 2: Buat `welcome_section.dart`

**Files:**
- Create: `lib/screens/admin/dashboard/sections/welcome_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : welcome_section.dart
// SECTION: Welcome
// Fungsi : Menampilkan gradient card sambutan dengan nama admin
// State  : AuthProvider via authProviderProvider
// Methods: (tidak ada — hanya display)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../providers/auth_provider.dart';
import '../../../../theme/app_theme.dart';

class WelcomeSection extends ConsumerWidget {
  const WelcomeSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authProvider = ref.watch(authProviderProvider);
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return Card(
      elevation: AppTheme.elevationSm,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(isSmallScreen ? 16.0 : AppTheme.spacingLg),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          gradient: LinearGradient(
            colors: [
              AppTheme.primaryBlue,
              AppTheme.primaryBlue.withValues(alpha: 0.8),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Selamat Datang,',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppTheme.pureWhite.withValues(alpha: 0.9),
                fontSize: isSmallScreen ? 14 : 16,
              ),
            ),
            Text(
              authProvider.displayName,
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                color: AppTheme.pureWhite,
                fontWeight: FontWeight.bold,
                fontSize: isSmallScreen ? 20 : 24,
              ),
            ),
            SizedBox(height: isSmallScreen ? 4 : AppTheme.spacingSm),
            Text(
              'Administrator',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.pureWhite.withValues(alpha: 0.8),
                fontSize: isSmallScreen ? 12 : 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/admin/dashboard/sections/welcome_section.dart
```

Expected: No issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/admin/dashboard/sections/welcome_section.dart
git commit -m "feat: add WelcomeSection for admin dashboard"
```

---

## Task 3: Buat `statistics_section.dart`

**Files:**
- Create: `lib/screens/admin/dashboard/sections/statistics_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : statistics_section.dart
// SECTION: Statistics
// Fungsi : Menampilkan 4 stat cards (Total Siswa, Total Guru,
//          Total Kelas, Total Ujian) dalam 2 baris
// State  : AdminDashboardState via adminDashboardProvider
// Methods: _buildStatCard()
// Note   : statistics dijamin non-null karena section ini hanya
//          dirender setelah guard di dashboard_screen.dart
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../dashboard_notifier.dart';
import '../../../../theme/app_theme.dart';

class StatisticsSection extends ConsumerWidget {
  const StatisticsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminDashboardProvider).statistics!;
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Statistik Sistem',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context, 'Total Siswa', '${stats['totalStudents']}',
                Icons.people, AppTheme.primaryBlue, isSmallScreen,
              ),
            ),
            SizedBox(width: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                context, 'Total Guru', '${stats['totalTeachers']}',
                Icons.school, AppTheme.materialGreen, isSmallScreen,
              ),
            ),
          ],
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context, 'Total Kelas', '${stats['totalClasses']}',
                Icons.class_outlined, AppTheme.accentYellowOrange, isSmallScreen,
              ),
            ),
            SizedBox(width: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                context, 'Total Ujian', '${stats['totalExams']}',
                Icons.quiz, AppTheme.navyDarkGray, isSmallScreen,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
    bool isSmallScreen,
  ) {
    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? AppTheme.spacingSm : AppTheme.spacingMd),
        child: Column(
          children: [
            Icon(icon, size: isSmallScreen ? 28 : 32, color: color),
            SizedBox(height: isSmallScreen ? AppTheme.spacingXs : AppTheme.spacingSm),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: isSmallScreen ? 20 : 24,
              ),
            ),
            SizedBox(height: isSmallScreen ? AppTheme.spacingXs : AppTheme.spacingSm),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: isSmallScreen ? 11 : 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/admin/dashboard/sections/statistics_section.dart
```

Expected: No issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/admin/dashboard/sections/statistics_section.dart
git commit -m "feat: add StatisticsSection for admin dashboard"
```

---

## Task 4: Buat `management_section.dart`

**Files:**
- Create: `lib/screens/admin/dashboard/sections/management_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : management_section.dart
// SECTION: Management
// Fungsi : Menampilkan 3 kartu aksi manajemen admin dalam 1 baris
//          (Manajemen User, Manajemen Kelas, Semua Ujian)
// State  : (tidak ada — hanya navigasi)
// Methods: _buildManagementCard()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';

class ManagementSection extends ConsumerWidget {
  const ManagementSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pengelolaan Sistem',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        Row(
          children: [
            Expanded(
              child: _buildManagementCard(
                context,
                'Manajemen User',
                Icons.people,
                AppTheme.primaryBlue,
                () => context.go('/admin/users'),
                isSmallScreen,
              ),
            ),
            SizedBox(width: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            Expanded(
              child: _buildManagementCard(
                context,
                'Manajemen Kelas',
                Icons.class_outlined,
                AppTheme.materialGreen,
                () => context.go('/admin/classes'),
                isSmallScreen,
              ),
            ),
            SizedBox(width: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            Expanded(
              child: _buildManagementCard(
                context,
                'Semua Ujian',
                Icons.quiz,
                AppTheme.accentYellowOrange,
                () => context.go('/admin/exams'),
                isSmallScreen,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildManagementCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
    bool isSmallScreen,
  ) {
    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: EdgeInsets.all(isSmallScreen ? AppTheme.spacingMd : AppTheme.spacingLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: isSmallScreen ? 36 : 40, color: color),
              SizedBox(height: isSmallScreen ? AppTheme.spacingSm : AppTheme.spacingMd),
              Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                  fontSize: isSmallScreen ? 12 : 14,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/admin/dashboard/sections/management_section.dart
```

Expected: No issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/admin/dashboard/sections/management_section.dart
git commit -m "feat: add ManagementSection for admin dashboard"
```

---

## Task 5: Buat `recent_activities_section.dart`

**Files:**
- Create: `lib/screens/admin/dashboard/sections/recent_activities_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : recent_activities_section.dart
// SECTION: Recent Activities
// Fungsi : Menampilkan daftar aktivitas sistem terkini (max 5 item)
//          atau empty state jika belum ada aktivitas
// State  : AdminDashboardState via adminDashboardProvider
// Methods: _buildActivityItem(), _getActivityIcon(), _getActivityColor()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../dashboard_notifier.dart';
import '../../../../theme/app_theme.dart';

class RecentActivitiesSection extends ConsumerWidget {
  const RecentActivitiesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(adminDashboardProvider).recentActivities;
    final isSmallScreen = MediaQuery.of(context).size.width < 400;
    final displayedActivities = activities.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aktivitas Sistem Terkini',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        SizedBox(
          width: double.infinity,
          child: Card(
            elevation: AppTheme.elevationSm,
            color: Theme.of(context).colorScheme.surfaceContainer,
            child: activities.isEmpty
                ? Padding(
                    padding: EdgeInsets.all(isSmallScreen ? 16.0 : AppTheme.spacingLg),
                    child: Column(
                      children: [
                        Icon(
                          Icons.history,
                          size: isSmallScreen ? 36 : 48,
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                        SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingMd),
                        Text(
                          'Belum Ada Aktivitas',
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: isSmallScreen ? 14 : 16,
                          ),
                        ),
                        SizedBox(height: isSmallScreen ? 6.0 : AppTheme.spacingSm),
                        Text(
                          'Aktivitas sistem akan muncul di sini',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: isSmallScreen ? 12 : 14,
                          ),
                        ),
                      ],
                    ),
                  )
                : Padding(
                    padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
                    child: Column(
                      children: displayedActivities.asMap().entries.map((entry) {
                        final index = entry.key;
                        final activity = entry.value;
                        final total = displayedActivities.length;
                        return Column(
                          children: [
                            _buildActivityItem(
                              context,
                              activity['title']?.toString() ?? '',
                              '${activity['subtitle']} - ${activity['timeAgo']}',
                              _getActivityIcon(activity['type']?.toString() ?? ''),
                              _getActivityColor(activity['color']?.toString() ?? ''),
                              isSmallScreen,
                            ),
                            if (index < total - 1) const Divider(height: 1),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildActivityItem(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    Color color,
    bool isSmallScreen,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 8.0 : 16.0,
        vertical: isSmallScreen ? 4.0 : 8.0,
      ),
      leading: Icon(icon, color: color, size: isSmallScreen ? 18 : 24),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: isSmallScreen ? 12 : 14,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: isSmallScreen ? 10 : 12,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  IconData _getActivityIcon(String activityType) {
    switch (activityType) {
      case 'exam_created':
        return Icons.quiz_outlined;
      case 'exam_started':
        return Icons.play_circle_filled;
      case 'exam_completed':
        return Icons.check_circle;
      case 'user_registered':
        return Icons.person_add;
      case 'error':
        return Icons.error_outline;
      default:
        return Icons.info_outline;
    }
  }

  Color _getActivityColor(String colorName) {
    switch (colorName) {
      case 'green':
        return AppTheme.materialGreen;
      case 'orange':
        return AppTheme.materialOrange;
      case 'blue':
        return AppTheme.primaryBlue;
      case 'red':
        return AppTheme.materialRed;
      case 'purple':
        return AppTheme.materialPurple;
      default:
        return AppTheme.primaryBlue;
    }
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/admin/dashboard/sections/recent_activities_section.dart
```

Expected: No issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/admin/dashboard/sections/recent_activities_section.dart
git commit -m "feat: add RecentActivitiesSection for admin dashboard"
```

---

## Task 6: Buat `bottom_nav_section.dart`

**Files:**
- Create: `lib/screens/admin/dashboard/sections/bottom_nav_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : bottom_nav_section.dart
// SECTION: Bottom Navigation (mobile only)
// Fungsi : Wrapper AdminBottomNavigation untuk Admin Dashboard (index 0)
// State  : (tidak ada)
// Methods: (tidak ada)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../widgets/admin_bottom_navigation.dart';

class BottomNavSection extends ConsumerWidget {
  const BottomNavSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const AdminBottomNavigation(currentIndex: 0);
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/admin/dashboard/sections/bottom_nav_section.dart
```

Expected: No issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/admin/dashboard/sections/bottom_nav_section.dart
git commit -m "feat: add BottomNavSection wrapper for admin dashboard"
```

---

## Task 7: Buat `dashboard_screen.dart`

**Files:**
- Create: `lib/screens/admin/dashboard/dashboard_screen.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : dashboard_screen.dart
// Fungsi : Entry point halaman Admin Dashboard
//          Hanya berisi Scaffold, conditional body, dan susunan section
// Provider: adminDashboardProvider
// Note   : ConsumerWidget (bukan ConsumerStatefulWidget) karena
//          tidak ada form, GlobalKey, atau local mutable state
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'dashboard_notifier.dart';
import 'sections/welcome_section.dart';
import 'sections/statistics_section.dart';
import 'sections/management_section.dart';
import 'sections/recent_activities_section.dart';
import 'sections/bottom_nav_section.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminDashboardProvider);

    final body = RefreshIndicator(
      onRefresh: () => ref.read(adminDashboardProvider.notifier).refresh(),
      child: _buildBody(context, ref, state),
    );

    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
      ),
      body: body,
      bottomNavigationBar: const BottomNavSection(),
    );

    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
      ),
      body: body,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack(context);
      },
      child: ResponsiveLayoutWrapper(
        mobileChild: mobileLayout,
        webChild: webLayout,
      ),
    );
  }

  // Kembali ke halaman sebelumnya — tidak perlu dialog konfirmasi
  // karena dashboard adalah screen read-only (tidak ada unsaved data)
  // Dipanggil oleh: PopScope → onPopInvokedWithResult
  void _handleBack(BuildContext context) {
    context.pop();
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, AdminDashboardState state) {
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return _buildErrorState(context, ref, state.errorMessage!);
    }

    if (state.statistics == null) {
      return _buildEmptyState(context);
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const WelcomeSection(),
          SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingLg),
          const StatisticsSection(),
          SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingLg),
          const ManagementSection(),
          SizedBox(height: isSmallScreen ? 16.0 : AppTheme.spacingXl),
          const RecentActivitiesSection(),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, WidgetRef ref, String errorMessage) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              errorMessage,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () => ref.read(adminDashboardProvider.notifier).refresh(),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.dashboard_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Belum Ada Data',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Data sistem akan muncul di sini',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi seluruh folder**

```bash
dart analyze lib/screens/admin/dashboard/
```

Expected: No issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/admin/dashboard/dashboard_screen.dart
git commit -m "feat: add AdminDashboardScreen using new notifier and sections"
```

---

## Task 8: Update Router + Test Manual

**Files:**
- Modify: `lib/app_router.dart`

- [ ] **Step 1: Update import di `app_router.dart`**

Cari baris (sekitar line 26):
```dart
import 'screens/admin/admin_dashboard_screen.dart';
```

Ganti dengan:
```dart
import 'screens/admin/dashboard/dashboard_screen.dart';
```

Class name `AdminDashboardScreen` tidak berubah — tidak ada perubahan lain di router.

- [ ] **Step 2: Verifikasi analyze seluruh project**

```bash
dart analyze lib/
```

Expected: No issues found (atau tidak ada error baru).

- [ ] **Step 3: Test manual — jalankan app**

```bash
flutter run
```

Checklist:
- [ ] Halaman Dashboard Admin bisa dibuka
- [ ] Nama admin tampil di WelcomeSection (gradient card)
- [ ] 4 stat cards tampil dengan angka dari Supabase
- [ ] 3 management cards tampil dalam 1 baris
- [ ] Klik "Manajemen User" → navigasi ke `/admin/users`
- [ ] Klik "Manajemen Kelas" → navigasi ke `/admin/classes`
- [ ] Klik "Semua Ujian" → navigasi ke `/admin/exams`
- [ ] Recent Activities tampil (atau empty state jika kosong)
- [ ] Pull-to-refresh berfungsi
- [ ] Bottom nav tampil di mobile, tidak tampil di web
- [ ] Bottom nav index 0 (Dashboard) aktif

- [ ] **Step 4: Commit router update**

```bash
git add lib/app_router.dart
git commit -m "refactor: switch router to new AdminDashboardScreen in dashboard/ folder"
```

---

## Task 9: Cleanup + Update Blueprint History

**Files:**
- Delete: `lib/screens/admin/admin_dashboard_screen.dart`
- Delete: `lib/providers/admin_provider.dart`
- Modify: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`

- [ ] **Step 1: Verifikasi tidak ada import ke file lama**

```bash
dart analyze lib/
```

Pastikan tidak ada error sebelum menghapus.

- [ ] **Step 2: Hapus file lama**

```bash
rm lib/screens/admin/admin_dashboard_screen.dart
rm lib/providers/admin_provider.dart
```

- [ ] **Step 3: Verifikasi analyze setelah hapus**

```bash
dart analyze lib/
```

Expected: No issues found. Jika ada error, berarti masih ada import ke file lama — cari dan perbaiki dulu.

- [ ] **Step 4: Update tabel riwayat di blueprint**

Buka `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`, tambahkan baris baru di tabel Riwayat Implementasi:

```markdown
| 2026-04-11 | AdminDashboardScreen | Admin | `docs/Fitur/Admin/admin_dashboard_refactor_design.md` |
```

- [ ] **Step 5: Buat file dokumentasi fitur**

Buat `docs/Fitur/Admin/admin_dashboard_refactor_design.md`:

```markdown
# Admin Dashboard Refactor Design

**Tanggal:** 2026-04-11
**Screen:** AdminDashboardScreen
**Spec:** `docs/superpowers/specs/2026-04-11-admin-dashboard-refactor-design.md`

## Ringkasan

Refactor `admin_dashboard_screen.dart` (429 baris, monolitik) menjadi folder
`screens/admin/dashboard/` dengan 5 section widgets dan 1 notifier terpisah.

## Perubahan Utama

- `admin_provider.dart` dihapus → digantikan `adminDashboardProvider` (autoDispose)
- `recentActivitiesProvider` (FutureProvider) dihapus → digabung ke `AdminDashboardNotifier`
- Stats + activities dimuat paralel via `Future.wait` pattern
- ManagementSection: 3 cards dalam 1 Row (sebelumnya 2+1 dengan empty placeholder)
- `BottomNavSection` membungkus `AdminBottomNavigation` yang dipakai bersama 6 screen lain

## Struktur Baru

```
lib/screens/admin/dashboard/
├── dashboard_screen.dart
├── dashboard_notifier.dart
└── sections/
    ├── welcome_section.dart
    ├── statistics_section.dart
    ├── management_section.dart
    ├── recent_activities_section.dart
    └── bottom_nav_section.dart
```
```

- [ ] **Step 6: Jalankan test akhir**

```bash
flutter test test/admin_dashboard_notifier_test.dart
```

Expected: All 5 tests PASS.

- [ ] **Step 7: Final commit**

```bash
git add -A
git commit -m "refactor: complete AdminDashboardScreen refactor, remove old files"
```
