# Design Spec: Teacher Dashboard Screen Refactor
**Tanggal:** 2026-03-22
**Screen:** `lib/screens/teacher/dashboard_screen.dart`
**Role:** Teacher
**Blueprint Referensi:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`

---

## Latar Belakang

`dashboard_screen.dart` saat ini memiliki 653 baris dan memenuhi syarat refactor berdasarkan blueprint:

- File > 500 baris
- Ada lebih dari 3 section UI berbeda (Welcome, Statistics, Quick Actions, Recent Activities)
- Business logic / Supabase calls langsung di dalam widget (`_loadDashboardData()` memanggil `ExamService` langsung)
- State management menggunakan `setState` — bukan Riverpod StateNotifier

---

## Pendekatan

**Full Refactor sesuai Blueprint** — buat folder baru, notifier, screen, dan sections secara penuh, lalu hapus file lama.

---

## Struktur Folder Target

```
lib/screens/teacher/dashboard/
├── dashboard_screen.dart              # ~100-150 baris
├── dashboard_notifier.dart            # ~150-200 baris
└── sections/
    ├── welcome_section.dart           # ~60 baris
    ├── statistics_section.dart        # ~100 baris
    ├── quick_actions_section.dart     # ~80 baris
    ├── recent_activities_section.dart # ~100 baris
    └── bottom_nav_section.dart        # ~50 baris
```

**Catatan struktur:**
- Tidak ada subfolder di `sections/` — tidak ada section yang memiliki lebih dari 1 file pendukung (tidak ada dialog)
- `bottom_nav_section.dart` hanya dipakai di mobile layout
- `_buildStatCard` menjadi private method di `statistics_section.dart`
- `_buildActivityItem`, `_getActivityIcon()`, `_getActivityColor()` menjadi private method di `recent_activities_section.dart`

---

## DashboardState

```dart
class DashboardState {
  final Map<String, dynamic>? dashboardStats;  // null → belum dimuat
  final List<Map<String, dynamic>> recentActivities;
  final bool isLoading;
  final String? errorMessage;                  // null → tidak ada error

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
      dashboardStats: dashboardStats ?? this.dashboardStats, // pertahankan sampai data baru tiba
      recentActivities: recentActivities ?? this.recentActivities,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,              // null → clear error (intentional)
    );
  }
}
```

**Pola `copyWith`:**
- `errorMessage`: tanpa `??` — di-clear ke `null` setiap kali load baru dimulai
- `dashboardStats`, `recentActivities`, `isLoading`: dengan `??` — dipertahankan sampai data baru tiba

> **Catatan:** `dashboardStats` menggunakan `??` agar pemanggilan `copyWith(isLoading: false)` tidak secara tidak sengaja men-clear data yang sudah berhasil dimuat.

---

## DashboardNotifier

```dart
final dashboardProvider =
    StateNotifierProvider.autoDispose<DashboardNotifier, DashboardState>(
  (ref) => DashboardNotifier(ref),
);
```

**Method list:**

| Method | Dipanggil oleh | Keterangan |
|---|---|---|
| `loadDashboardData()` | Constructor (otomatis) | Fetch stats + activities dari `ExamService` |
| `refresh()` | `dashboard_screen.dart` → `RefreshIndicator.onRefresh` | Delegate ke `loadDashboardData()` |

**Konvensi:**
- Debug logging dengan prefix `[TeacherDashboard]`
- Error ditangani di notifier, disimpan di `state.errorMessage`
- Tidak ada `submit()` — dashboard adalah screen read-only

---

## Screen (`dashboard_screen.dart`)

**Widget type:** `ConsumerWidget`

> **Alasan `ConsumerWidget` bukan `ConsumerStatefulWidget`:** Dashboard tidak memiliki form, tidak memerlukan `GlobalKey<FormState>`, dan tidak memiliki local mutable state apapun. `ConsumerWidget` sudah cukup dan lebih sederhana.

**Struktur:**
- `PopScope` + `_handleBack()` — langsung `context.pop()` tanpa dialog (screen read-only, tidak ada unsaved data)
- `ResponsiveLayoutWrapper` di level screen:
  - Mobile layout: `Scaffold` + body + `BottomNavSection()`
  - Web layout: `Scaffold` + body (tanpa bottom nav)
- `RefreshIndicator` membungkus body, memanggil `ref.read(dashboardProvider.notifier).refresh()`

**Conditional rendering body:**
```
state.isLoading        → CircularProgressIndicator (center)
state.errorMessage != null → _buildErrorState()   ← private method di screen
state.dashboardStats == null → _buildEmptyState() ← private method di screen
else                   → SingleChildScrollView + sections
```

**Error & Empty state:** Tetap sebagai private method di screen (bukan file section tersendiri) — keduanya sederhana, jarang tampil, dan merupakan conditional body bukan section UI mandiri.

Detail implementasi yang wajib dipertahankan:
- `_buildErrorState()`: tombol "Coba Lagi" memanggil `ref.read(dashboardProvider.notifier).refresh()`
- `_buildEmptyState()`: tombol "Buat Ujian Pertama" memanggil `context.push('/teacher/exams/create')`

**Estimasi panjang screen:** ~150–180 baris (bukan 100–150), memperhitungkan `PopScope`, `ResponsiveLayoutWrapper` dengan dua Scaffold, `RefreshIndicator`, conditional body, serta `_buildErrorState()` dan `_buildEmptyState()`.

**Susunan sections dalam body:**
```dart
WelcomeSection()
SizedBox(height: ...)
StatisticsSection()
SizedBox(height: ...)
QuickActionsSection()
SizedBox(height: ...)
RecentActivitiesSection()
```

---

## Sections

### `welcome_section.dart`
- Gradient card dengan teks "Selamat Datang" + nama guru
- Membaca nama via `ref.watch(authProviderProvider).displayName`
- Membaca `isSmallScreen` dari `MediaQuery` sendiri

### `statistics_section.dart`
- Judul "Statistik Overview" + 4 stat cards dalam 2 row
- Membaca data dari `ref.watch(dashboardProvider).dashboardStats`
- `_buildStatCard()` sebagai private method di dalam file ini
- Membaca `isSmallScreen` dari `MediaQuery` sendiri

### `quick_actions_section.dart`
- Judul "Aksi Cepat" + 2 action cards (Buat Ujian, Monitoring)
- Navigasi via `context.push('/teacher/exams/create')` dan `context.go('/teacher/exams')`
- Tidak perlu membaca dari `dashboardProvider`
- `_buildQuickActionCard()` sebagai private method di dalam file ini
- Membaca `isSmallScreen` dari `MediaQuery` sendiri

### `recent_activities_section.dart`
- Judul "Aktivitas Terkini" + dua branch rendering:
  - **Empty:** icon + teks "Belum Ada Aktivitas" + subtitle (ketika `recentActivities.isEmpty`)
  - **Populated:** list aktivitas (max 5 item) + tombol "Lihat Semua" (jika `recentActivities.length > 5`)
- Membaca data dari `ref.watch(dashboardProvider).recentActivities`
- Private methods: `_buildActivityItem()`, `_getActivityIcon()`, `_getActivityColor()`
- Membaca `isSmallScreen` dari `MediaQuery` sendiri
- **Catatan route:** Tombol "Lihat Semua Aktivitas" memanggil `context.go('/teacher/activities')` — route ini **belum ada** di `app_router.dart`. Untuk saat ini tetap dipertahankan agar tidak kehilangan fungsionalitas yang sudah ada, tapi perlu dibuat route-nya di sprint mendatang atau tombol dihilangkan jika route memang tidak direncanakan.

### `bottom_nav_section.dart`
- `BottomNavigationBar` dengan 3 tab: Dashboard, Ujian, Profile
- `_handleNavigation()` sebagai private method untuk routing via `context.go`
- Hanya dipakai di mobile layout pada `dashboard_screen.dart`

---

## Dead Code yang Dihapus

| Method | Alasan |
|---|---|
| `_getIconFromString()` | Tidak dipanggil di mana pun (verified via grep) |

---

## Urutan Implementasi (sesuai Blueprint)

1. **Fase 1** — Buat folder + `dashboard_notifier.dart` (state + notifier + provider)
2. **Fase 2** — Buat sections (simpel → kompleks): `welcome_section` → `statistics_section` → `quick_actions_section` → `recent_activities_section` → `bottom_nav_section`
3. **Fase 3** — Buat `dashboard_screen.dart` baru di dalam folder
4. **Fase 4** — Update router, test manual
5. **Fase 5** — Update blueprint (3 hal baru), dokumentasi, hapus file lama, commit

---

## Update Blueprint yang Diperlukan (Fase 5)

Setelah refactor selesai, tambahkan ke `refactoring-screen-blueprint.md`:

1. **Bottom nav sebagai section** — `BottomNavigationBar` diekstrak ke `bottom_nav_section.dart`, bukan private method di screen
2. **Error/Empty state di screen** — Widget error dan empty state yang sederhana dan jarang tampil tetap sebagai private method di screen, bukan file section tersendiri
3. **"Utamakan konsistensi"** — Jika ragu antara sederhana vs konsisten dengan template, pilih konsistensi (contoh: tetap pakai `PopScope` + `_handleBack()` meski screen read-only)

---

## Checklist Sebelum Dianggap Selesai

```
□ dart analyze tanpa error atau warning baru
□ Semua fitur screen lama berjalan di screen baru
□ File lama sudah dihapus
□ Route sudah mengarah ke file baru (dalam folder baru)
□ Blueprint sudah diupdate (3 hal baru)
□ Dokumentasi fitur sudah ditulis di docs/Fitur/Teacher/
□ Tabel riwayat di blueprint sudah diupdate
□ Commit sudah dibuat dengan pesan yang jelas
```
