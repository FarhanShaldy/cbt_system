# Teacher Dashboard Screen — Refactor Design
**Tanggal:** 2026-03-22
**Status:** Selesai Diimplementasi

## Overview

`dashboard_screen.dart` (monolitik di `lib/screens/teacher/`) telah direfactor menjadi folder fitur terstruktur menggunakan pendekatan **Riverpod StateNotifier + Feature Folder**.

## Perbandingan Sebelum & Sesudah

| | Sebelum | Sesudah |
|---|---|---|
| Jumlah file | 1 | 7 |
| State management | Local StatefulWidget + setState | Riverpod StateNotifier |
| Provider | — | `dashboardProvider` (autoDispose) |
| Lokasi file | `lib/screens/teacher/dashboard_screen.dart` | `lib/screens/teacher/dashboard/` |

## Struktur Folder

```
lib/screens/teacher/dashboard/
├── dashboard_screen.dart              # Entry point, Scaffold + AppBar + susunan section
├── dashboard_notifier.dart            # State + business logic
└── sections/
    ├── welcome_section.dart           # Sambutan + nama guru
    ├── statistics_section.dart        # Kartu statistik ujian & siswa
    ├── quick_actions_section.dart     # Tombol aksi cepat (buat ujian, dll)
    ├── recent_activities_section.dart # Daftar aktivitas terkini
    └── bottom_nav_section.dart        # BottomNavigationBar teacher
```

## State yang Dikelola (DashboardState)

| Field | Tipe | Keterangan |
|---|---|---|
| `dashboardStats` | `Map<String, dynamic>?` | Data statistik dari Supabase (nullable, preserve-on-null (`??`) di copyWith) |
| `recentActivities` | `List<Map<String, dynamic>>` | Daftar aktivitas terbaru, default `[]` |
| `isLoading` | `bool` | Status loading saat fetch data, default `false` |
| `errorMessage` | `String?` | Pesan error untuk ditampilkan di UI (nullable, null-passthrough di copyWith) |

> `dashboardStats` menggunakan pola **preserve-on-null (`??`)** di `copyWith` — passing `null` mempertahankan nilai lama. Hanya `errorMessage` yang menggunakan true **null-passthrough** (tanpa `??`) agar bisa di-reset ke `null` jika diperlukan.

## Provider Definition

```dart
final dashboardProvider =
    StateNotifierProvider.autoDispose<DashboardNotifier, DashboardState>(
  (ref) => DashboardNotifier(ref),
);
```

`autoDispose` memastikan state bersih saat user keluar halaman. Data di-load otomatis saat `DashboardNotifier` dibuat via `loadDashboardData()`.

## Konvensi yang Diikuti

- Semua sections adalah `ConsumerWidget` tanpa constructor parameter (kecuali `super.key`)
- `BottomNavSection` diekstrak ke file tersendiri sesuai aturan #9 blueprint
- Error/empty state di-handle sebagai private method di screen (aturan #10 blueprint)
- `PopScope + _handleBack()` dipertahankan meski screen read-only — konsistensi dengan template (aturan #11 blueprint)

## Link ke Spesifikasi

Lihat spesifikasi lengkap di: `docs/superpowers/specs/2026-03-22-dashboard-refactor-design.md`
