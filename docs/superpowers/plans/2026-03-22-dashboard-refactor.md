# Teacher Dashboard Screen Refactor — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor `lib/screens/teacher/dashboard_screen.dart` (653 baris, setState-based) menjadi arsitektur Riverpod StateNotifier sesuai Screen Refactoring Blueprint, dengan memecah file monolith menjadi notifier + screen + 5 section widgets.

**Architecture:** State dan business logic dipindah ke `DashboardNotifier` (Riverpod `StateNotifier.autoDispose`). Screen hanya berisi Scaffold + conditional rendering + sections. Setiap section adalah `ConsumerWidget` mandiri yang membaca state via `ref.watch`.

**Tech Stack:** Flutter, Riverpod (StateNotifier), go_router, Supabase (via ExamService static methods), AppTheme constants.

---

## File Map

| Aksi | Path | Tanggung Jawab |
|---|---|---|
| Create | `lib/screens/teacher/dashboard/dashboard_notifier.dart` | DashboardState + DashboardNotifier + dashboardProvider |
| Create | `lib/screens/teacher/dashboard/sections/welcome_section.dart` | Gradient welcome card |
| Create | `lib/screens/teacher/dashboard/sections/statistics_section.dart` | 4 stat cards dalam 2 row |
| Create | `lib/screens/teacher/dashboard/sections/quick_actions_section.dart` | 2 quick action cards |
| Create | `lib/screens/teacher/dashboard/sections/recent_activities_section.dart` | Aktivitas list + empty state |
| Create | `lib/screens/teacher/dashboard/sections/bottom_nav_section.dart` | BottomNavigationBar mobile |
| Create | `lib/screens/teacher/dashboard/dashboard_screen.dart` | Entry point — Scaffold + conditional body + sections |
| Modify | `lib/app_router.dart` | Ganti import dari file lama ke file baru |
| Delete | `lib/screens/teacher/dashboard_screen.dart` | File lama dihapus |
| Modify | `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` | Tambah 3 aturan baru |

---

## Task 1: Buat `dashboard_notifier.dart`

**Files:**
- Create: `lib/screens/teacher/dashboard/dashboard_notifier.dart`

- [ ] **Step 1: Buat folder**

```bash
mkdir -p lib/screens/teacher/dashboard/sections
```

- [ ] **Step 2: Buat file `dashboard_notifier.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : dashboard_notifier.dart
// Fungsi : State management dan business logic untuk Teacher Dashboard
// Provider: dashboardProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/exam_service.dart';
import '../../../providers/notification_provider.dart';

// ========= STATE =========

class DashboardState {
  final Map<String, dynamic>? dashboardStats;
  final List<Map<String, dynamic>> recentActivities;
  final bool isLoading;
  final String? errorMessage;

  const DashboardState({
    this.dashboardStats,
    this.recentActivities = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  DashboardState copyWith({
    Map<String, dynamic>? dashboardStats,
    List<Map<String, dynamic>>? recentActivities,
    bool? isLoading,
    String? errorMessage,
  }) {
    return DashboardState(
      dashboardStats: dashboardStats ?? this.dashboardStats,
      recentActivities: recentActivities ?? this.recentActivities,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // null → clear error (intentional)
    );
  }
}

// ========= NOTIFIER =========

class DashboardNotifier extends StateNotifier<DashboardState> {
  final Ref _ref;

  DashboardNotifier(this._ref) : super(const DashboardState()) {
    loadDashboardData();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat data dashboard dari ExamService
  // Dipanggil otomatis saat notifier dibuat, dan oleh refresh()
  Future<void> loadDashboardData() async {
    debugPrint('=== [TeacherDashboard] loadDashboardData() dipanggil ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final stats = await ExamService.getTeacherDashboardStats();
      final activities = await ExamService.getTeacherSystemActivities();

      if (mounted) {
        state = state.copyWith(
          dashboardStats: stats,
          recentActivities: activities,
          isLoading: false,
        );
        debugPrint('[TeacherDashboard] Data berhasil dimuat');
      }
    } catch (e, stackTrace) {
      debugPrint('[TeacherDashboard] ERROR loadDashboardData: $e');
      debugPrint('[TeacherDashboard] StackTrace: $stackTrace');
      if (mounted) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: e.toString(),
        );
        _ref.read(notificationProvider.notifier).showError('Gagal memuat data dashboard');
      }
    }
    debugPrint('=== [TeacherDashboard] loadDashboardData() SELESAI ===');
  }

  // ========= GROUP: Refresh =========

  // Refresh semua data dashboard
  // Dipanggil oleh: dashboard_screen.dart → RefreshIndicator.onRefresh
  Future<void> refresh() async {
    debugPrint('=== [TeacherDashboard] refresh() dipanggil ===');
    await loadDashboardData();
  }
}

// ========= PROVIDER =========

final dashboardProvider =
    StateNotifierProvider.autoDispose<DashboardNotifier, DashboardState>(
  (ref) => DashboardNotifier(ref),
);
```

- [ ] **Step 3: Verifikasi — tidak ada error**

```bash
dart analyze lib/screens/teacher/dashboard/dashboard_notifier.dart
```

Expected: `No issues found!`

- [ ] **Step 4: Commit**

```bash
git add lib/screens/teacher/dashboard/dashboard_notifier.dart
git commit -m "feat: tambah DashboardNotifier untuk Teacher Dashboard refactor"
```

---

## Task 2: Buat `welcome_section.dart`

**Files:**
- Create: `lib/screens/teacher/dashboard/sections/welcome_section.dart`

**Reference:** Lihat `lib/screens/teacher/dashboard_screen.dart` baris 113–158 untuk UI aslinya.

- [ ] **Step 1: Buat file `welcome_section.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : welcome_section.dart
// SECTION: Welcome
// Fungsi : Menampilkan gradient card sambutan dengan nama guru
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
              'Guru',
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
dart analyze lib/screens/teacher/dashboard/sections/welcome_section.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/dashboard/sections/welcome_section.dart
git commit -m "feat: tambah WelcomeSection untuk Teacher Dashboard"
```

---

## Task 3: Buat `statistics_section.dart`

**Files:**
- Create: `lib/screens/teacher/dashboard/sections/statistics_section.dart`

**Reference:** Lihat `lib/screens/teacher/dashboard_screen.dart` baris 179–283 untuk UI aslinya.

- [ ] **Step 1: Buat file `statistics_section.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : statistics_section.dart
// SECTION: Statistics Overview
// Fungsi : Menampilkan 4 stat cards (Total Ujian, Siswa Aktif,
//          Rata-rata Nilai, Tingkat Kelulusan) dalam 2 row
// State  : DashboardState via dashboardProvider
// Methods: (tidak ada — hanya display)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../dashboard_notifier.dart';
import '../../../../theme/app_theme.dart';

class StatisticsSection extends ConsumerWidget {
  const StatisticsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // dashboardStats dijamin non-null di sini karena StatisticsSection
    // hanya dirender setelah guard di dashboard_screen.dart:
    // `if (state.dashboardStats == null) return _buildEmptyState()`
    // JANGAN pindahkan section ini ke luar guard tersebut.
    final stats = ref.watch(dashboardProvider).dashboardStats!;
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Statistik Overview',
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
                context,
                'Total Ujian',
                '${stats['total_exams']}',
                Icons.quiz_outlined,
                AppTheme.primaryBlue,
                isSmallScreen,
              ),
            ),
            SizedBox(width: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                context,
                'Siswa Aktif',
                '${stats['active_sessions']}',
                Icons.people_outline,
                AppTheme.materialGreen,
                isSmallScreen,
              ),
            ),
          ],
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context,
                'Rata-rata Nilai',
                '${stats['overall_average_score']}',
                Icons.assessment_outlined,
                AppTheme.accentYellowOrange,
                isSmallScreen,
              ),
            ),
            SizedBox(width: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                context,
                'Tingkat Kelulusan',
                '${stats['completion_rate']}%',
                Icons.trending_up,
                stats['completion_rate'] != null &&
                        double.tryParse(stats['completion_rate'].toString())! >= 70
                    ? AppTheme.materialGreen
                    : AppTheme.materialRed,
                isSmallScreen,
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
dart analyze lib/screens/teacher/dashboard/sections/statistics_section.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/dashboard/sections/statistics_section.dart
git commit -m "feat: tambah StatisticsSection untuk Teacher Dashboard"
```

---

## Task 4: Buat `quick_actions_section.dart`

**Files:**
- Create: `lib/screens/teacher/dashboard/sections/quick_actions_section.dart`

**Reference:** Lihat `lib/screens/teacher/dashboard_screen.dart` baris 285–325 dan 482–523 untuk UI aslinya.

- [ ] **Step 1: Buat file `quick_actions_section.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : quick_actions_section.dart
// SECTION: Quick Actions
// Fungsi : Menampilkan 2 tombol aksi cepat (Buat Ujian, Monitoring)
// State  : (tidak ada — hanya navigasi)
// Methods: (tidak ada)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';

class QuickActionsSection extends ConsumerWidget {
  const QuickActionsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aksi Cepat',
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
              child: _buildQuickActionCard(
                context,
                'Buat Ujian',
                Icons.add_circle,
                AppTheme.primaryBlue,
                () => context.push('/teacher/exams/create'),
                isSmallScreen,
              ),
            ),
            SizedBox(width: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            Expanded(
              child: _buildQuickActionCard(
                context,
                'Monitoring',
                Icons.monitor_heart,
                AppTheme.accentYellowOrange,
                () => context.go('/teacher/exams'),
                isSmallScreen,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionCard(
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
                maxLines: 1,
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
dart analyze lib/screens/teacher/dashboard/sections/quick_actions_section.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/dashboard/sections/quick_actions_section.dart
git commit -m "feat: tambah QuickActionsSection untuk Teacher Dashboard"
```

---

## Task 5: Buat `recent_activities_section.dart`

**Files:**
- Create: `lib/screens/teacher/dashboard/sections/recent_activities_section.dart`

**Reference:** Lihat `lib/screens/teacher/dashboard_screen.dart` baris 327–405 dan 525–651 untuk UI dan helper methods aslinya.

- [ ] **Step 1: Buat file `recent_activities_section.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : recent_activities_section.dart
// SECTION: Recent Activities
// Fungsi : Menampilkan daftar aktivitas terkini (max 5 item)
//          atau pesan kosong jika belum ada aktivitas
// State  : DashboardState via dashboardProvider
// Methods: _buildActivityItem(), _getActivityIcon(), _getActivityColor()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../dashboard_notifier.dart';
import '../../../../theme/app_theme.dart';

class RecentActivitiesSection extends ConsumerWidget {
  const RecentActivitiesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(dashboardProvider).recentActivities;
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aktivitas Terkini',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        Card(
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
                        'Aktivitas siswa akan muncul di sini',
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
                    children: activities.take(5).map((activity) {
                      return Column(
                        children: [
                          _buildActivityItem(
                            context,
                            activity['title'],
                            '${activity['subtitle']} - ${activity['timeAgo']}',
                            _getActivityIcon(activity['type']),
                            _getActivityColor(activity['color']),
                            isSmallScreen,
                          ),
                          if (activity != activities.last) const Divider(height: 1),
                        ],
                      );
                    }).toList(),
                  ),
                ),
        ),
        // Tombol "Lihat Semua" — NOTE: route '/teacher/activities' belum ada di app_router.dart
        // Perlu dibuat di sprint mendatang atau tombol dihilangkan jika route tidak direncanakan
        if (activities.length > 5)
          Padding(
            padding: EdgeInsets.only(top: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            child: TextButton(
              onPressed: () => context.go('/teacher/activities'),
              style: TextButton.styleFrom(
                textStyle: TextStyle(fontSize: isSmallScreen ? 12 : 14),
              ),
              child: const Text('Lihat Semua Aktivitas'),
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
      case 'exam_started':
        return Icons.play_circle_filled;
      case 'exam_completed':
        return Icons.check_circle;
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
      default:
        return AppTheme.primaryBlue;
    }
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/teacher/dashboard/sections/recent_activities_section.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/dashboard/sections/recent_activities_section.dart
git commit -m "feat: tambah RecentActivitiesSection untuk Teacher Dashboard"
```

---

## Task 6: Buat `bottom_nav_section.dart`

**Files:**
- Create: `lib/screens/teacher/dashboard/sections/bottom_nav_section.dart`

**Reference:** Lihat `lib/screens/teacher/dashboard_screen.dart` baris 564–603 untuk UI aslinya.

- [ ] **Step 1: Buat file `bottom_nav_section.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : bottom_nav_section.dart
// SECTION: Bottom Navigation (mobile only)
// Fungsi : BottomNavigationBar dengan 3 tab: Dashboard, Ujian, Profile
// State  : (tidak ada — hanya navigasi)
// Methods: _handleNavigation()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class BottomNavSection extends ConsumerWidget {
  const BottomNavSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BottomNavigationBar(
      currentIndex: 0,
      onTap: (index) => _handleNavigation(context, index),
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_outlined),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.quiz_outlined),
          label: 'Ujian',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ],
    );
  }

  void _handleNavigation(BuildContext context, int index) {
    switch (index) {
      case 0:
        // Sudah di halaman ini
        break;
      case 1:
        context.go('/teacher/exams');
        break;
      case 2:
        context.go('/teacher/profile');
        break;
    }
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/teacher/dashboard/sections/bottom_nav_section.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/dashboard/sections/bottom_nav_section.dart
git commit -m "feat: tambah BottomNavSection untuk Teacher Dashboard"
```

---

## Task 7: Buat `dashboard_screen.dart` (baru)

**Files:**
- Create: `lib/screens/teacher/dashboard/dashboard_screen.dart`

**Reference:** Lihat `lib/screens/teacher/dashboard_screen.dart` baris 56–84 untuk struktur `ResponsiveLayoutWrapper`, baris 407–479 untuk `_buildErrorState` dan `_buildEmptyState`.

- [ ] **Step 1: Buat file `dashboard_screen.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : dashboard_screen.dart
// Fungsi : Entry point halaman Teacher Dashboard
//          Hanya berisi Scaffold, conditional body, dan susunan section
// Provider: dashboardProvider
// Note   : ConsumerWidget (bukan ConsumerStatefulWidget) karena
//          tidak ada form, GlobalKey, atau local mutable state
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'dashboard_notifier.dart';
import 'sections/welcome_section.dart';
import 'sections/statistics_section.dart';
import 'sections/quick_actions_section.dart';
import 'sections/recent_activities_section.dart';
import 'sections/bottom_nav_section.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';

class TeacherDashboardScreen extends ConsumerWidget {
  const TeacherDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardProvider);

    final body = RefreshIndicator(
      onRefresh: () => ref.read(dashboardProvider.notifier).refresh(),
      child: _buildBody(context, ref, state),
    );

    final mobileLayout = Scaffold(
      appBar: AppBar(title: const Text('Dashboard Guru')),
      body: body,
      bottomNavigationBar: const BottomNavSection(),
    );

    final webLayout = Scaffold(
      appBar: AppBar(title: const Text('Dashboard Guru')),
      body: body,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.pop();
      },
      child: ResponsiveLayoutWrapper(
        mobileChild: mobileLayout,
        webChild: webLayout,
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, DashboardState state) {
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return _buildErrorState(context, ref, state.errorMessage!);
    }

    if (state.dashboardStats == null) {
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
          const QuickActionsSection(),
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
              onPressed: () => ref.read(dashboardProvider.notifier).refresh(),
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
              'Mulai dengan membuat ujian pertama Anda',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () => context.push('/teacher/exams/create'),
              icon: const Icon(Icons.add_circle),
              label: const Text('Buat Ujian Pertama'),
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
dart analyze lib/screens/teacher/dashboard/dashboard_screen.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Verifikasi seluruh folder sekaligus**

```bash
dart analyze lib/screens/teacher/dashboard/
```

Expected: `No issues found!`

- [ ] **Step 4: Commit**

```bash
git add lib/screens/teacher/dashboard/dashboard_screen.dart
git commit -m "feat: tambah TeacherDashboardScreen baru (folder dashboard/)"
```

---

## Task 8: Update Router & Test Manual

**Files:**
- Modify: `lib/app_router.dart` baris 17

- [ ] **Step 1: Ganti import di `app_router.dart`**

Cari baris:
```dart
import 'screens/teacher/dashboard_screen.dart';
```

Ganti dengan:
```dart
import 'screens/teacher/dashboard/dashboard_screen.dart';
```

Nama class `TeacherDashboardScreen` tetap sama — tidak ada perubahan di bagian router lainnya.

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/app_router.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Verifikasi seluruh project**

```bash
dart analyze lib/
```

Expected: `No issues found!` (atau hanya warning yang sudah ada sebelumnya, bukan error baru)

- [ ] **Step 4: Hot restart app dan test manual**

Checklist:
```
□ Halaman dashboard bisa dibuka setelah login sebagai guru
□ Nama guru tampil di welcome card
□ 4 stat cards terisi dengan data (Total Ujian, Siswa Aktif, Rata-rata Nilai, Tingkat Kelulusan)
□ Tombol "Buat Ujian" → navigasi ke /teacher/exams/create
□ Tombol "Monitoring" → navigasi ke /teacher/exams
□ Pull-to-refresh berjalan (data reload)
□ Jika data gagal dimuat: error state tampil + tombol "Coba Lagi" berfungsi
□ Mobile: bottom navigation bar tampil dengan 3 tab
□ Mobile: tab Ujian → navigasi ke /teacher/exams
□ Mobile: tab Profile → navigasi ke /teacher/profile
□ Web: sidebar navigation (bukan bottom nav)
```

- [ ] **Step 5: Commit**

```bash
git add lib/app_router.dart
git commit -m "feat: update router ke TeacherDashboardScreen folder baru"
```

---

## Task 9: Cleanup & Dokumentasi

**Files:**
- Delete: `lib/screens/teacher/dashboard_screen.dart`
- Modify: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`

- [ ] **Step 1: Hapus file lama**

```bash
rm lib/screens/teacher/dashboard_screen.dart
```

- [ ] **Step 2: Verifikasi tidak ada import yang rusak**

```bash
dart analyze lib/
```

Expected: `No issues found!`

- [ ] **Step 3: Update blueprint — tambah 3 aturan baru**

Buka `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` dan tambahkan di bagian **Aturan Wajib** (setelah aturan #8 yang sudah ada):

```markdown
### 9. BottomNavigationBar diekstrak ke section tersendiri
```dart
// ✅ LAKUKAN — bottom nav sebagai section mandiri
// lib/screens/{role}/{feature}/sections/bottom_nav_section.dart
class BottomNavSection extends ConsumerWidget { ... }

// Dipanggil di screen hanya untuk mobile layout:
bottomNavigationBar: const BottomNavSection(),
```

### 10. Error/Empty state tetap di screen sebagai private method
```dart
// ✅ Widget error dan empty state yang sederhana dan jarang tampil
// tidak perlu dipisah ke file section tersendiri.
// Tetap sebagai private method di screen — lebih pragmatis.
Widget _buildErrorState(BuildContext context, WidgetRef ref, String message) { ... }
Widget _buildEmptyState(BuildContext context) { ... }
```

### 11. Utamakan konsistensi
```dart
// Jika ragu antara "lebih sederhana" vs "konsisten dengan template blueprint",
// pilih konsistensi. Contoh: tetap pakai PopScope + _handleBack() meski
// screen read-only dan tidak ada unsaved data.
```
```

- [ ] **Step 4: Update tabel Riwayat Implementasi di blueprint**

Cari tabel di bagian bawah blueprint dan tambahkan baris baru:

```markdown
| 2026-03-22 | TeacherDashboardScreen | Teacher | `docs/superpowers/specs/2026-03-22-dashboard-refactor-design.md` |
```

- [ ] **Step 5: Buat dokumentasi fitur**

Buat file `docs/Fitur/Teacher/teacher_dashboard_refactor.md` mengikuti pola yang sama dengan `exam_creation_refactor_design.md` di folder yang sama. Isi minimal:

- Deskripsi singkat perubahan
- Struktur folder baru
- State yang dikelola (DashboardState fields)
- Link ke spec: `docs/superpowers/specs/2026-03-22-dashboard-refactor-design.md`

- [ ] **Step 6: Commit semua perubahan cleanup**

```bash
git add -A
git commit -m "feat: selesai refactor TeacherDashboardScreen ke folder dashboard/

- Hapus file lama dashboard_screen.dart
- Update blueprint: aturan #9 (bottom nav section), #10 (error/empty di screen), #11 (utamakan konsistensi)
- Update tabel riwayat implementasi
- Tambah dokumentasi fitur di docs/Fitur/Teacher/"
```
