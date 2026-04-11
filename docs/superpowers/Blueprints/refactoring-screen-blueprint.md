# Screen Refactoring Blueprint
**Versi:** 1.0
**Tanggal:** 2026-03-21
**Referensi Implementasi Pertama:** `docs/Fitur/Teacher/exam_creation_refactor_design.md`

---

## Tujuan

Panduan ini digunakan sebagai acuan standar setiap kali melakukan refactoring
screen Flutter yang sudah terlalu besar. Ikuti panduan ini secara berurutan
agar proses refactoring aman, terstruktur, dan menghasilkan kode yang konsisten
di seluruh project.

---

## Kapan Sebuah Screen Perlu Di-Refactor?

Lakukan refactoring jika screen memenuhi **minimal 2** dari kondisi berikut:

- [ ] File screen > 500 baris
- [ ] Ada lebih dari 3 section UI yang berbeda
- [ ] Ada dialog yang bisa berdiri sendiri sebagai file terpisah
- [ ] Ada logika bisnis / Supabase calls langsung di dalam widget `build()`
- [ ] Sulit memahami isi file tanpa membaca dari atas ke bawah

---

## Struktur Folder Target

```
lib/screens/{role}/{feature_name}/
├── {feature_name}_screen.dart       # Scaffold + AppBar + susun section, ~150-200 baris
├── {feature_name}_notifier.dart     # State + business logic, ~300-400 baris
└── sections/
    ├── {section_a}_section.dart     # Section sederhana, ~50-80 baris
    ├── {section_b}_section.dart
    ├── {section_c}_section.dart
    └── {complex_section}/           # Section kompleks punya subfolder sendiri
        ├── {complex_section}_section.dart   # ← file section ada di DALAM subfolder
        ├── {dialog_a}_dialog.dart
        └── {dialog_b}_dialog.dart
```

**Kapan section perlu subfolder sendiri?**
Jika section tersebut memiliki lebih dari 1 file pendukung (dialog, sub-widget, dll).
File section utama (`{complex_section}_section.dart`) juga diletakkan **di dalam** subfolder
tersebut — bukan di parent folder — agar semua file terkait berada di satu tempat.

---

## Aturan Wajib

### 1. Screen hanya boleh berisi UI struktural
```dart
// ✅ BOLEH di screen
Scaffold, AppBar, Form, SingleChildScrollView, Column
Section widgets (BasicInfoSection(), ConfigSection(), dst)
Tombol submit & back navigation
GlobalKey<FormState> — milik screen, bukan state

// ❌ TIDAK BOLEH di screen
Logika bisnis, validasi bisnis, Supabase calls
setState() untuk update data
Dialog builders
```

### 2. Semua state dan logika bisnis di Notifier
```dart
// Semua ini harus ada di Notifier, bukan di widget:
- Supabase read/write
- File parsing
- Validasi bisnis (jumlah soal, waktu, dll)
- Kalkulasi (misal: mcWeight, auto-update durasi)
- Konversi timezone
```

### 3. Widget tidak menerima parameter state via constructor
```dart
// ❌ JANGAN — prop drilling
class BasicInfoSection extends StatelessWidget {
  final String title;
  final Function(String) onTitleChanged;
  BasicInfoSection({required this.title, required this.onTitleChanged});
}

// ✅ LAKUKAN — akses langsung via ref
class BasicInfoSection extends ConsumerWidget {
  const BasicInfoSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(featureProvider);
    final notifier = ref.read(featureProvider.notifier);
    // akses state.title langsung, panggil notifier.updateTitle()
  }
}
```

### 4. Selalu gunakan autoDispose
```dart
// State bersih otomatis saat user keluar halaman
final featureProvider =
    StateNotifierProvider.autoDispose<FeatureNotifier, FeatureState>(
  (ref) => FeatureNotifier(ref),
);
```

### 5. Error di-handle di Notifier, bukan di widget
```dart
// Widget hanya trigger aksi:
onPressed: () => ref.read(featureProvider.notifier).doSomething()

// Notifier yang handle error + debug log:
Future<void> doSomething() async {
  try {
    // ... logic
  } catch (e, stackTrace) {
    debugPrint('[FeatureName] ERROR: $e');
    debugPrint('[FeatureName] StackTrace: $stackTrace');
    ref.read(notificationProvider.notifier).showError('Pesan error untuk user');
  }
}
```

### 6. Validasi form di widget, validasi bisnis di Notifier
```dart
// Widget (via Form validator): field kosong, format salah
// Notifier (dalam submit()): jumlah soal, relasi antar field, aturan bisnis

// Alur submit yang benar:
void _handleSubmit(BuildContext context, WidgetRef ref) async {
  if (!_formKey.currentState!.validate()) return; // ← cek form dulu
  final success = await ref.read(featureProvider.notifier).submit(); // ← lalu notifier
  if (success && context.mounted) context.go('/tujuan');
}
```

### 7. DateTime selalu disimpan dalam UTC di state
```dart
// Picker mengembalikan local time (WIB) → konversi di Notifier sebelum masuk state
void updateStartTime(DateTime wibTime) {
  state = state.copyWith(
    startTime: wibTime.subtract(const Duration(hours: 7)), // WIB → UTC
  );
}

// Untuk tampilkan ke user, konversi balik di widget:
final displayTime = state.startTime.add(const Duration(hours: 7)); // UTC → WIB
```

### 8. Konvensi debug logging
```dart
// Prefix: [NamaFeature] — gunakan konsisten di seluruh file notifier
debugPrint('=== [FeatureName] namaOperasi() dipanggil ===');
debugPrint('[FeatureName] parameter: $value');
debugPrint('[FeatureName] Langkah berhasil');
debugPrint('[FeatureName] ERROR: $e');
debugPrint('[FeatureName] StackTrace: $stackTrace');
debugPrint('=== [FeatureName] namaOperasi() SELESAI ===');
```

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

---

## Konvensi Komentar di File Baru

### Header setiap file
```dart
// ══════════════════════════════════════════════════════════════
// FILE   : basic_info_section.dart
// SECTION: Basic Info
// Fungsi : Menampilkan form input judul dan deskripsi
// State  : FeatureState via featureProvider
// Methods: updateTitle(), updateDescription()
// ══════════════════════════════════════════════════════════════
```

### Header setiap method di Notifier
```dart
// Update judul ujian di state
// Dipanggil oleh: basic_info_section.dart → TextFormField onChanged
void updateTitle(String value) { ... }
```

### Pemisah antar group method di Notifier
```dart
// ========= GROUP: Inisialisasi =========
// ========= GROUP: Basic Info =========
// ========= GROUP: Konfigurasi =========
// ========= GROUP: Submit =========
```

---

## Template: FeatureState (Immutable)

```dart
class FeatureState {
  final String title;
  final bool isLoading;
  final String? errorMessage;
  // ... tambahkan semua field state

  const FeatureState({
    this.title = '',
    this.isLoading = false,
    this.errorMessage,
  });

  FeatureState copyWith({
    String? title,
    bool? isLoading,
    String? errorMessage,
  }) {
    return FeatureState(
      title: title ?? this.title,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,  // null berarti hapus error — INTENTIONAL, bukan bug
    );
  }
}
```

> **Penting — Pola null-passthrough di `copyWith`:**
> Ada dua jenis field nullable yang berbeda perilakunya di `copyWith`:
>
> - **Field yang bisa di-clear** (misal: `errorMessage`, `questionsFileName`, `answersFileName`):
>   Gunakan **tanpa** `?? this.field` — passing `null` berarti "hapus nilainya".
>   ```dart
>   errorMessage: errorMessage,          // null → hapus error
>   questionsFileName: questionsFileName, // null → hapus nama file
>   ```
>
> - **Field yang tidak boleh null** (misal: `title`, `isLoading`, `mcQuestions`):
>   Gunakan **dengan** `?? this.field` — passing `null` berarti "pertahankan nilai lama".
>   ```dart
>   title: title ?? this.title,
>   isLoading: isLoading ?? this.isLoading,
>   ```
>
> Terapkan pola ini secara konsisten ke semua nullable field di `ExamCreationState`:
> `errorMessage`, `questionsFileName`, `answersFileName`, `selectedSubjectId`,
> `selectedClassId`, `selectedExamTypeId` — semua menggunakan pola tanpa `??`
> agar bisa di-reset ke `null` jika diperlukan.

---

## Template: Notifier

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : feature_notifier.dart
// Fungsi : State management dan business logic untuk [NamaFeature]
// Provider: featureProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

class FeatureNotifier extends StateNotifier<FeatureState> {
  final Ref _ref;
  static final _supabase = Supabase.instance.client;

  FeatureNotifier(this._ref) : super(const FeatureState()) {
    loadInitialData();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat data awal dari Supabase dan inisialisasi nilai default
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadInitialData() async {
    debugPrint('=== [FeatureName] loadInitialData() ===');
    try {
      // fetch data dari supabase...
      // set nilai default (misal: startTime, endTime, dll)
      debugPrint('[FeatureName] Data berhasil dimuat');
    } catch (e, stackTrace) {
      debugPrint('[FeatureName] ERROR loadInitialData: $e');
      debugPrint('[FeatureName] StackTrace: $stackTrace');
      _ref.read(notificationProvider.notifier).showError('Gagal memuat data');
    }
  }

  // ========= GROUP: Submit =========

  // Validasi bisnis dan simpan data ke Supabase
  // Dipanggil oleh: feature_screen.dart → _handleSubmit()
  //                 (setelah formKey.currentState!.validate() = true)
  // Return: true jika berhasil, false jika gagal
  Future<bool> submit() async {
    debugPrint('=== [FeatureName] submit() dipanggil ===');
    state = state.copyWith(isLoading: true);
    try {
      // validasi bisnis...
      // kirim ke supabase atau service...
      debugPrint('=== [FeatureName] submit() SELESAI ===');
      return true;
    } catch (e, stackTrace) {
      debugPrint('=== [FeatureName] ERROR di submit() ===');
      debugPrint('[FeatureName] Error: $e');
      debugPrint('[FeatureName] StackTrace: $stackTrace');
      _ref.read(notificationProvider.notifier).showError('Gagal menyimpan: $e');
      return false;
    } finally {
      if (mounted) state = state.copyWith(isLoading: false);
    }
  }
}

// Provider definition — letakkan di bagian paling bawah file
final featureProvider =
    StateNotifierProvider.autoDispose<FeatureNotifier, FeatureState>(
  (ref) => FeatureNotifier(ref),
);
```

---

## Template: Section Widget

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : basic_info_section.dart
// SECTION: Basic Info
// Fungsi : [Deskripsi singkat apa yang ditampilkan section ini]
// State  : FeatureState via featureProvider
// Methods: method1(), method2()
// ══════════════════════════════════════════════════════════════

class BasicInfoSection extends ConsumerWidget {
  const BasicInfoSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(featureProvider);
    final notifier = ref.read(featureProvider.notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Judul Section', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            // Widget konten section
          ],
        ),
      ),
    );
  }
}
```

---

## Template: Screen (Entry Point)

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : feature_screen.dart
// Fungsi : Entry point halaman [NamaHalaman]
//          Hanya berisi Scaffold, AppBar, Form, dan susunan section
// Provider: featureProvider
// Note   : formKey dideklarasikan di sini karena merupakan
//          infrastruktur UI, bukan business state
// ══════════════════════════════════════════════════════════════

class FeatureScreen extends ConsumerStatefulWidget {
  const FeatureScreen({super.key});

  @override
  ConsumerState<FeatureScreen> createState() => _FeatureScreenState();
}

class _FeatureScreenState extends ConsumerState<FeatureScreen> {
  // FormKey di sini karena milik UI, bukan state Notifier
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(featureProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Judul Halaman'),
          actions: [
            TextButton(
              onPressed: _handleBack,
              child: const Text('Batal'),
            ),
            IconButton(
              icon: state.isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              onPressed: state.isLoading ? null : _handleSubmit,
              tooltip: 'Simpan',
            ),
          ],
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: const Column(
              children: [
                SectionA(),
                SizedBox(height: 16),
                SectionB(),
                SizedBox(height: 16),
                SectionC(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Cek data sebelum kembali — tampilkan konfirmasi jika ada perubahan
  // CATATAN: jangan deklarasikan `notifier` di sini jika tidak dipakai —
  // akan menghasilkan warning `unused_local_variable` dari dart analyzer
  void _handleBack() {
    final hasData = ref.read(featureProvider).hasUnsavedData;

    if (!hasData) {
      context.pop();
      return;
    }

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Keluar halaman?'),
        content: const Text('Data yang sudah diisi tidak akan tersimpan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Lanjut Edit'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context); // tutup dialog
              context.pop();          // kembali ke halaman sebelumnya
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  // Validasi form dulu, lalu serahkan ke Notifier
  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    final success = await ref.read(featureProvider.notifier).submit();
    if (success && mounted) {
      context.go('/route-tujuan');
    }
  }
}
```

---

## Urutan Fase Implementasi

### Fase 1 — Setup Struktur & Notifier
```
✦ Buat folder lib/screens/{role}/{feature_name}/
✦ Buat folder lib/screens/{role}/{feature_name}/sections/
✦ Buat subfolder untuk section kompleks (jika ada)
✦ Buat {feature_name}_notifier.dart:
    - FeatureState (immutable + copyWith)
    - FeatureNotifier (semua method + debug logging)
    - Provider definition (autoDispose) di baris paling bawah
✦ Verifikasi: dart analyze — tidak ada error
```

### Fase 2 — Buat Section Widgets (simpel → kompleks)
```
✦ Mulai dari section dengan paling sedikit dependensi
✦ Urutan yang disarankan:
    1. Section toggle / switch (paling simpel)
    2. Section text field
    3. Section date/time picker
    4. Section dropdown
    5. Section status indicator
    6. Section dengan file upload
    7. Dialog-dialog
    8. Section orchestrator (yang memanggil dialog)
✦ Verifikasi tiap file: dart analyze
```

### Fase 3 — Buat Screen Baru
```
✦ Buat {feature_name}_screen.dart di dalam folder baru
✦ Deklarasikan formKey di screen (bukan di state)
✦ Susun semua section widget
✦ Implementasikan _handleSubmit() → validate → notifier.submit()
✦ Implementasikan _handleBack() dengan konfirmasi dialog
✦ Verifikasi: dart analyze — tidak ada error
```

### Fase 4 — Switch Router & Test Manual
```
✦ Update app_router.dart:
    - Ganti import ke file baru di dalam folder
✦ Hot restart app
✦ Test checklist manual:
    □ Halaman bisa dibuka
    □ Data awal termuat (dropdown terisi, nilai default benar)
    □ Semua field bisa diisi
    □ Validasi form muncul saat field kosong
    □ Semua fitur utama berjalan
    □ Submit berhasil → navigasi ke halaman benar
    □ Submit gagal → pesan error muncul + debug log di console
    □ Back dengan data diisi → konfirmasi dialog muncul
    □ Back tanpa data → langsung kembali
```

### Fase 5 — Dokumentasi & Cleanup
```
✦ Step 1: Verifikasi route baru berjalan normal

✦ Step 2: Dokumentasi file lama
    Tambah komentar pemisah di setiap section di file lama:

    // ========= SECTION: Nama Section =========
    // Fungsi : Deskripsi singkat fungsi section ini
    // Fields : _field1, _field2
    // Methods: _methodA(), _methodB()
    // =========================================

    Tambah komentar di setiap method:
    // Fungsi  : ...
    // Dipanggil oleh: ...
    // Side effect: ...

✦ Step 3: Tulis / update dokumentasi fitur
    Buat atau update: docs/Fitur/{Role}/{feature_name}_refactor_design.md

✦ Step 4: Update tabel Riwayat Implementasi di blueprint ini
    (bagian paling bawah dokumen ini)

✦ Step 5: Hapus file lama
    - dart analyze — pastikan tidak ada import yang rusak
    - Commit dengan pesan yang jelas
```

---

## Checklist Sebelum Dianggap Selesai

```
□ dart analyze tanpa error atau warning baru
□ Semua fitur screen lama berjalan di screen baru
□ File lama sudah dihapus
□ Route sudah mengarah ke file baru (dalam folder baru)
□ Dokumentasi fitur sudah ditulis di docs/Fitur/
□ Tabel riwayat di blueprint ini sudah diupdate
□ Commit sudah dibuat dengan pesan yang jelas
```

---

## Riwayat Implementasi

| Tanggal | Screen | Role | Lokasi Dokumentasi |
|---|---|---|---|
| 2026-03-21 | ExamCreationScreen | Teacher | `docs/Fitur/Teacher/exam_creation_refactor_design.md` |
| 2026-03-22 | TeacherExamEditScreen | Teacher | `docs/Fitur/Teacher/exam_edit_refactor_design.md` |
| 2026-03-22 | TeacherDashboardScreen | Teacher | `docs/Fitur/Teacher/teacher_dashboard_refactor.md` |
| 2026-03-22 | TeacherExamDetailScreen | Teacher | `docs/Fitur/Teacher/exam_detail_refactor_design.md` |
| 2026-03-23 | ExamMonitorScreen | Teacher | `docs/Fitur/Teacher/exam_monitor_refactor_design.md` |
| 2026-03-23 | ExamsScreen | Teacher | `docs/Fitur/Teacher/exams_refactor_design.md` |
| 2026-03-29 | StudentDashboardScreen | Student | `docs/Fitur/Student/student_dashboard_refactor_design.md` |
| 2026-03-29 | ExamListScreen | Student | `docs/Fitur/Student/exam_list_refactor_design.md` |
| 2026-03-30 | ExamResultScreen | Student | `docs/Fitur/Student/exam_result_refactor_design.md` |
| 2026-03-30 | ExamScreen | Student | `docs/Fitur/Student/exam_screen_refactor_design.md` |
| 2026-04-08 | StudentAnswerReviewScreen | Student | `docs/Fitur/Student/answer_review_refactor_design.md` |
| 2026-04-08 | StudentCourseScreen | Student | `docs/Fitur/Student/student_course_refactor_design.md` |
| 2026-04-09 | StudentResultsScreen | Student | `docs/Fitur/Student/student_results_refactor_design.md` |
| 2026-04-10 | StudentResultDetailScreen | Student | `docs/Fitur/Student/student_result_detail_refactor_design.md` |
| 2026-04-10 | StudentSubjectDetailScreen | Student | `docs/Fitur/Student/student_subject_detail_refactor_design.md` |
| 2026-04-10 | RegisterScreen | Auth | `docs/Fitur/Auth/register_refactor_design.md` |
| 2026-04-11 | LoginScreen | Auth | `docs/Fitur/Auth/login_refactor_design.md` |
| 2026-04-11 | AdminDashboardScreen | Admin | `docs/Fitur/Admin/admin_dashboard_refactor_design.md` |

> Tambahkan baris baru setiap kali blueprint ini diimplementasikan ke screen lain.
