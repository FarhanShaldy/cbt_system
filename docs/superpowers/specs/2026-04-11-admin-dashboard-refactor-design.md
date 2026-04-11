# Admin Dashboard Refactor Design
**Tanggal:** 2026-04-11
**Screen:** AdminDashboardScreen
**Role:** Admin
**Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`
**Referensi:** `lib/screens/teacher/dashboard/`, `lib/screens/student/dashboard/`

---

## Latar Belakang

`lib/screens/admin/admin_dashboard_screen.dart` saat ini memiliki ~429 baris dengan 4+ section UI berbeda, semua logika bisnis inline di `_buildDashboardContent()`, dan menggunakan `adminProvider` + `recentActivitiesProvider` yang tidak autoDispose. Perlu direfactor mengikuti blueprint standar.

---

## Folder Target

```
lib/screens/admin/dashboard/
├── dashboard_screen.dart              # ~100-120 baris
├── dashboard_notifier.dart            # ~120 baris
└── sections/
    ├── welcome_section.dart           # ~50 baris
    ├── statistics_section.dart        # ~80 baris
    ├── management_section.dart        # ~70 baris
    ├── recent_activities_section.dart # ~120 baris
    └── bottom_nav_section.dart        # ~15 baris
```

---

## State & Notifier

### AdminDashboardState

```dart
class AdminDashboardState {
  final Map<String, int>? statistics;
  // keys: totalStudents, totalTeachers, totalClasses, totalExams
  final List<Map<String, dynamic>> recentActivities;
  final bool isLoading;
  final String? errorMessage;
}
```

- `statistics` nullable → guard di screen, sections akses dengan `!` (aman)
- `errorMessage` menggunakan pola null-passthrough (null = clear error)
- `recentActivities` default `const []`

### AdminDashboardNotifier

```dart
class AdminDashboardNotifier extends StateNotifier<AdminDashboardState> {
  AdminDashboardNotifier(this._ref) : super(const AdminDashboardState()) {
    loadDashboardData();
  }

  // GROUP: Inisialisasi
  Future<void> loadDashboardData() async { ... }

  // GROUP: Refresh
  Future<void> refresh() async { ... }
}

final adminDashboardProvider =
    StateNotifierProvider.autoDispose<AdminDashboardNotifier, AdminDashboardState>(
  (ref) => AdminDashboardNotifier(ref),
);
```

- `loadDashboardData()` memanggil `AdminService.getSystemStatistics()` dan `AdminService.getSystemActivities()` secara **paralel** via `Future.wait`
- `refresh()` hanya memanggil `loadDashboardData()`
- Debug logging dengan prefix `[AdminDashboard]`

---

## Screen

- `ConsumerWidget` (bukan StatefulWidget — tidak ada form/GlobalKey)
- `PopScope(canPop: false)` + `_handleBack()` (langsung `context.pop()`, tidak ada unsaved data)
- `RefreshIndicator` membungkus body
- `ResponsiveLayoutWrapper`: mobile (dengan `BottomNavSection`) vs web (tanpa)
- Pola guard body:
  1. `isLoading` → `CircularProgressIndicator`
  2. `errorMessage != null` → `_buildErrorState()` (private method di screen)
  3. `statistics == null` → `_buildEmptyState()` (private method di screen)
  4. Data ada → `SingleChildScrollView` dengan column sections

---

## Sections

### WelcomeSection
- Gradient card dengan nama admin dari `authProviderProvider`
- Label: `'Administrator'` (bukan 'Guru')
- Responsive `isSmallScreen` untuk font size dan padding

### StatisticsSection
- Membaca `ref.watch(adminDashboardProvider).statistics!`
- 4 stat cards dalam 2 baris (2+2): Total Siswa, Total Guru, Total Kelas, Total Ujian
- Responsive: ukuran icon, font, padding mengikuti `isSmallScreen`

### ManagementSection
- **3 cards dalam 1 Row** (tidak ada empty placeholder)
- Cards: Manajemen User, Manajemen Kelas, Semua Ujian
- Tidak ada state — hanya navigasi via `context.go()`
- Responsive: `isSmallScreen` untuk icon size, font, padding

### RecentActivitiesSection
- Membaca `ref.watch(adminDashboardProvider).recentActivities`
- `_getActivityIcon(type)` dan `_getActivityColor(color)` sebagai private method
- Empty state dengan ikon history jika activities kosong
- Tampilkan max 5 aktivitas (`activities.take(5)`)
- Activity types yang didukung: `exam_created`, `exam_started`, `exam_completed`, `user_registered`, `error`

### BottomNavSection
- Wrapper tipis: `return AdminBottomNavigation(currentIndex: 0);`
- Tidak menggantikan `AdminBottomNavigation` (dipakai 6 admin screen lain)

---

## Yang Dihapus

- `lib/screens/admin/admin_dashboard_screen.dart` (file lama)
- `lib/providers/admin_provider.dart` (hanya dipakai dashboard — digantikan `adminDashboardProvider`)

---

## Router Update

```dart
// lib/app_router.dart
// Ganti import lama:
import 'screens/admin/admin_dashboard_screen.dart';
// Menjadi:
import 'screens/admin/dashboard/dashboard_screen.dart';

// Class name tetap: AdminDashboardScreen
```

---

## Fase Implementasi

1. **Fase 1** — Buat folder + `dashboard_notifier.dart`
2. **Fase 2** — Buat section widgets (simpel → kompleks)
3. **Fase 3** — Buat `dashboard_screen.dart`
4. **Fase 4** — Update router, test manual
5. **Fase 5** — Hapus file lama, update blueprint history, commit

---

## Checklist

- [ ] `dart analyze` tanpa error baru
- [ ] Halaman bisa dibuka
- [ ] Stats termuat dari Supabase
- [ ] Refresh berfungsi (pull-to-refresh)
- [ ] Management cards navigasi ke route yang benar
- [ ] Recent activities tampil / empty state muncul jika kosong
- [ ] Error state tampil jika network gagal
- [ ] Bottom nav berfungsi (mobile)
- [ ] Web layout tanpa bottom nav
- [ ] File lama dihapus
- [ ] `admin_provider.dart` dihapus
- [ ] Blueprint history diupdate
