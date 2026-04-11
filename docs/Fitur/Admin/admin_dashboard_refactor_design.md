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
