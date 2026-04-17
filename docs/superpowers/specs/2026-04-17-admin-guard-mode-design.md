# Admin Guard Mode Monitoring — Design Spec
**Date:** 2026-04-17  
**Status:** Approved  
**Scope:** Fitur monitoring Guard Mode untuk role Admin (live session monitoring + terminate + Guard Mode toggle di edit ujian)

---

## Ringkasan

Admin mendapatkan dua penambahan terkait Guard Mode:

1. **Halaman Monitor Live** (`/admin/exams/:examId/monitor`) — mirip dengan monitor guru, tapi tanpa filter `created_by`. Admin bisa melihat sesi aktif semua ujian, melihat siapa yang flagged, dan terminate sesi siswa.
2. **Toggle Guard Mode di Edit Ujian Admin** — settings_section.dart admin ditambah SwitchListTile Guard Mode (sama persis seperti teacher exam edit).

---

## Komponen Baru

| File | Fungsi |
|---|---|
| `lib/screens/admin/exam_monitor/exam_monitor_screen.dart` | Layar monitoring live admin — TabBar 3 tab (Aktif, Selesai, Semua) |
| `lib/screens/admin/exam_monitor/exam_monitor_notifier.dart` | State + polling 5 detik + terminateStudentSession + sortActiveSessions |

---

## Komponen Dimodifikasi

| File | Perubahan |
|---|---|
| `lib/services/admin/admin_exam_detail_service.dart` | `getExamSessions()`: tambah `is_flagged`, `violation_count`, `email` di SELECT |
| `lib/screens/admin/exam_detail/exam_detail_screen.dart` | Tambah action "Pantau Live" di AppBar — hanya muncul jika `exam['status'] == 'Active'` |
| `lib/screens/admin/exam_edit/exam_edit_notifier.dart` | Tambah field `guardMode` di `ExamEditState`, `toggleGuardMode()`, load dari DB, include di `updateExam()` |
| `lib/screens/admin/exam_edit/sections/settings_section.dart` | Tambah SwitchListTile Guard Mode dengan `Icons.shield_outlined` |
| `lib/app_router.dart` | Tambah route `':examId/monitor'` → `AdminExamMonitorScreen` |

---

## Reuse dari Fitur Guru (Zero Modification)

Komponen berikut dipakai langsung tanpa perubahan:

| File (dari teacher) | Dipakai oleh admin untuk |
|---|---|
| `sections/session_cards/active_session_card.dart` | Kartu sesi aktif (sudah support flagged state) |
| `sections/session_cards/completed_session_card.dart` | Kartu sesi selesai |
| `sections/session_cards/terminate_session_dialog.dart` | Dialog konfirmasi terminate |
| `TeacherSessionService.terminateStudentSession()` | Tidak ada filter user — langsung dipakai admin |

---

## Arsitektur AdminExamMonitorNotifier

```dart
class AdminExamMonitorState {
  final Map<String, dynamic>? exam;
  final List<Map<String, dynamic>> activeSessions;   // sorted flagged first
  final List<Map<String, dynamic>> completedSessions;
  final List<Map<String, dynamic>> allSessions;
  final bool isLoading;
  final String? errorMessage;
}

class AdminExamMonitorNotifier extends StateNotifier<AdminExamMonitorState> {
  // Polling setiap 5 detik (sama seperti ExamMonitorNotifier guru)
  // loadExamData() — pakai AdminExamDetailService (tidak ada filter created_by)
  // terminateStudentSession(sessionId) — pakai TeacherSessionService
  // sortActiveSessions() — public, flagged (violation_count desc) lalu start_time asc
}

final adminExamMonitorProvider = StateNotifierProvider.autoDispose
    .family<AdminExamMonitorNotifier, AdminExamMonitorState, String>(...);
```

**Perbedaan dari `ExamMonitorNotifier` guru:**
- Query data via `AdminExamDetailService` bukan `TeacherExamService`/`TeacherSessionService`
- Tidak ada filter `created_by = current_user`
- Tidak ada `forTest()` constructor (cukup untuk sekarang, bisa ditambah nanti)

---

## Navigasi

```
AdminExamDetailScreen (AppBar)
  → IconButton(Icons.monitor) "Pantau Live"
  → hanya tampil jika state.exam?['status'] == 'Active'
  → context.go('/admin/exams/$examId/monitor')

AdminExamMonitorScreen (AppBar)
  → back button → context.go('/admin/exams/$examId')
  → action InfoOutline → context.go('/admin/exams/$examId')
```

**Route baru di `app_router.dart`** — ditambahkan sebagai sibling dari `:examId` dan `:examId/edit`:
```dart
GoRoute(
  path: ':examId/monitor',
  name: 'admin_exam_monitor',
  builder: (context, state) {
    final examId = state.pathParameters['examId']!;
    return AdminExamMonitorScreen(examId: examId);
  },
),
```

---

## UI AdminExamMonitorScreen

Struktur identik dengan `ExamMonitorScreen` guru:

```
AppBar: "Monitor Ujian"
  subtitle implisit dari exam title
  back → /admin/exams/:examId
  action: InfoOutline → /admin/exams/:examId

TabBar: [Aktif (X)] [Selesai (X)] [Semua (X)]

Tab Aktif:
  - EmptyState jika tidak ada sesi aktif
  - ListView → ActiveSessionCard (reuse dari teacher)
    • Normal: orange badge "Aktif", tombol "Akhiri Sesi"
    • Flagged: merah, badge "CURANG", crisis_alert + violation_count
    • Tombol → TerminateSessionDialog (reuse)

Tab Selesai:
  - ListView → CompletedSessionCard (reuse dari teacher)

Tab Semua:
  - ListView → gabungan semua sesi (sama seperti guru)
```

---

## Guard Mode Toggle di Admin Edit Ujian

### `ExamEditState` (admin)
Tambah field setelah `showResultsImmediately`:
```dart
final bool guardMode;  // default: false
```

### `AdminExamEditNotifier`
```dart
void toggleGuardMode() =>
    state = state.copyWith(guardMode: !state.guardMode, hasUnsavedData: true);
```

Load dari DB di `loadExamForEdit()`:
```dart
guardMode: examData['guard_mode'] as bool? ?? false,
```

Include di payload `updateExam()`:
```dart
'guard_mode': state.guardMode,
```

### `AdminExamDetailService`
`loadExamForEdit()` — tambah `guard_mode` ke SELECT.
`updateExam()` — sudah menerima `Map<String, dynamic>` dinamis, tidak perlu diubah.

### `settings_section.dart` (admin)
```dart
SwitchListTile(
  secondary: const Icon(Icons.shield_outlined),
  title: const Text('Guard Mode'),
  subtitle: const Text(
    'Aktifkan keamanan anti-kecurangan. Siswa tidak dapat keluar dari layar ujian.',
  ),
  value: state.guardMode,
  onChanged: (_) => notifier.toggleGuardMode(),
),
```

---

## `AdminExamDetailService.getExamSessions()` — Updated SELECT

Tambah `is_flagged`, `violation_count`, `email` ke query:

```dart
final result = await _supabase
    .from('student_exam_sessions')
    .select('''
      id,
      student_id,
      start_time,
      end_time,
      status,
      remaining_time,
      current_question,
      is_flagged,
      violation_count,
      users!inner(full_name, email),
      student_results(score)
    ''')
    .eq('exam_id', examId)
    .order('start_time', ascending: false);
```

---

## Error Handling

| Skenario | Penanganan |
|---|---|
| `loadExamData()` gagal | Tampilkan error state dengan retry button |
| `terminateStudentSession()` gagal | showError notification, tidak navigate |
| Ujian bukan status Active | Tombol "Pantau Live" tidak muncul di detail screen |
| Guard mode toggle saat ujian Active | Diizinkan (sama seperti teacher — admin punya akses penuh) |

---

## Yang Tidak Dicakup (Out of Scope)

- Notifikasi push ke admin saat ada pelanggaran (polling sudah cukup)
- Admin melihat semua ujian active lintas sistem sekaligus (bukan per ujian)
- Admin melihat riwayat pelanggaran per siswa di luar konteks ujian
