# Panduan Refactoring Manual
**Versi:** 1.0
**Tanggal:** 2026-04-15
**Untuk:** Developer (bukan AI) yang ingin refactor atau membuat screen Flutter baru

---

> **Cara pakai dokumen ini:**
> - **Baru mulai?** Ikuti BAGIAN 1 dari atas ke bawah.
> - **Sedang di tengah pekerjaan dan bingung?** Loncat ke BAGIAN 2 dan Ctrl+F kata kunci masalahmu.
> - **Aturan arsitektur lengkap?** Lihat `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`.

---

# BAGIAN 1 — FASE KERJA

---

## Fase 0: Analisis Screen

**Tujuan:** Pahami isi file lama sebelum menyentuh kode apapun.

### Langkah 1 — Baca sekilas dari atas ke bawah

Saat membaca file lama, tandai dengan komentar mental (atau sticky note) hal berikut:

---

**`setState()`** → ini adalah state yang akan dipindah ke Notifier

```dart
// Kamu menemukan ini di file lama:
void _updateTitle(String value) {
  setState(() {
    _title = value;       // ← _title adalah state → pindah ke Notifier
  });
}

void _setLoading(bool value) {
  setState(() {
    _isLoading = value;   // ← _isLoading adalah state → pindah ke Notifier
  });
}
```

---

**`_namaMethod()`** → ini adalah logic yang akan dipindah ke Notifier

```dart
// Kamu menemukan method seperti ini di file lama:
Future<void> _loadData() async {          // ← logic fetch → pindah ke Notifier
  final data = await supabase.from(...).select();
  setState(() { _items = data; });
}

Future<void> _handleDelete(String id) async {  // ← logic hapus → pindah ke Notifier
  await supabase.from('table').delete().eq('id', id);
  await _loadData();
}

bool _validateInput() {                   // ← validasi bisnis → pindah ke Notifier
  return _title.isNotEmpty && _items.length >= 5;
}
```

> **Pengecualian:** Method yang namanya `_build...()` atau `_handle...()` yang
> hanya berisi UI (showDialog, Navigator.pop, context.go) — ini tetap di screen atau section.

---

**Blok UI yang berdiri sendiri** (Card, Column besar, ListTile group) → ini calon section

```dart
// Kamu menemukan blok seperti ini di dalam build():
Widget build(BuildContext context) {
  return SingleChildScrollView(
    child: Column(
      children: [

        // ↓ ini satu section (BasicInfoSection)
        Card(
          child: Column(children: [
            TextFormField(/* judul */),
            TextFormField(/* deskripsi */),
          ]),
        ),

        // ↓ ini satu section (ConfigSection)
        Card(
          child: Column(children: [
            DropdownButton(/* tipe ujian */),
            SwitchListTile(/* acak soal */),
          ]),
        ),

        // ↓ ini satu section (ScheduleSection)
        Card(
          child: Column(children: [
            ListTile(/* tanggal mulai */),
            ListTile(/* tanggal selesai */),
          ]),
        ),

      ],
    ),
  );
}
```

---

**`showDialog(...)`** → ini calon file dialog terpisah

```dart
// Kamu menemukan ini di file lama:
void _openAddQuestionDialog() {
  showDialog(
    context: context,
    builder: (_) => AlertDialog(     // ← konten dialog ini → pindah ke mc_question_dialog.dart
      title: Text('Tambah Soal PG'),
      content: Column(children: [
        TextFormField(/* pertanyaan */),
        TextFormField(/* opsi A */),
        // ... panjang
      ]),
      actions: [...],
    ),
  );
}
```

---

**`initState()` / `dispose()`** → perhatikan apa yang diinisialisasi dan dibersihkan

```dart
// Kamu menemukan ini di file lama:
@override
void initState() {
  super.initState();
  _loadData();                          // ← logic fetch → pindah ke Notifier (loadInitialData)
  _timer = Timer.periodic(             // ← timer → pindah ke Notifier, override dispose()
    Duration(seconds: 5), (_) => _refresh()
  );
  _titleController = TextEditingController();  // ← controller → tetap di screen
  _scrollController = ScrollController();     // ← controller → tetap di screen
}

@override
void dispose() {
  _timer?.cancel();                     // ← harus dipindah ke Notifier.dispose()
  _titleController.dispose();           // ← tetap di screen (controller milik screen)
  _scrollController.dispose();          // ← tetap di screen
  super.dispose();
}
```

### Langkah 2 — Isi tabel analisis ini

Buat tabel sederhana di kertas atau file catatan sebelum mulai coding:

```
SCREEN: NamaScreen
Baris : XXX baris

STATE yang ada:
  - _namaVariabel (tipe) → pindah ke Notifier sebagai: namaField

SECTION yang teridentifikasi:
  - Section A: [nama] → file: nama_section.dart
  - Section B: [nama] → file: nama_section.dart (+ subfolder jika ada dialog)

DIALOG yang ada:
  - Dialog X → file: nama_dialog.dart (masuk subfolder section mana?)

PROVIDER TYPE:
  □ Biasa (tidak butuh parameter)
  □ Family (butuh parameter, misal ID dari route)

TIMER / SUBSCRIPTION:
  □ Ada → perlu override dispose() di Notifier
  □ Tidak ada
```

### Langkah 3 — Putuskan section mana perlu subfolder

> Aturan: Section perlu subfolder jika punya **lebih dari 1 file pendukung** (dialog, sub-widget).

```
QuestionSection → ada mc_question_dialog.dart + essay_question_dialog.dart
→ PERLU subfolder: sections/questions/

ScoreSection → tidak ada dialog, berdiri sendiri
→ TIDAK perlu subfolder: sections/score_section.dart
```

### Tanda Fase 0 Selesai
- [ ] Tabel analisis sudah terisi
- [ ] Semua section dan dialog sudah diidentifikasi
- [ ] Sudah tahu provider type yang akan dipakai

---

## Fase 1: Rencanakan Struktur Folder

**Tujuan:** Tentukan nama folder dan file sebelum membuat apapun.

### Tulis rencana struktur ini dulu:

```
lib/screens/{role}/{feature_name}/
├── {feature_name}_screen.dart
├── {feature_name}_notifier.dart
└── sections/
    ├── {section_a}_section.dart
    ├── {section_b}_section.dart
    └── {section_kompleks}/           ← jika ada dialog pendukung
        ├── {section_kompleks}_section.dart
        ├── {dialog_a}_dialog.dart
        └── {dialog_b}_dialog.dart
```

### Aturan penamaan

| Yang dibuat | Konvensi nama |
|---|---|
| Folder fitur | `snake_case` (misal: `exam_creation`) |
| File screen | `{feature}_screen.dart` |
| File notifier | `{feature}_notifier.dart` |
| File section | `{nama_section}_section.dart` |
| File dialog | `{nama_dialog}_dialog.dart` |
| Class screen | `{Feature}Screen` (PascalCase) |
| Class notifier | `{Feature}Notifier` |
| Class section | `{NamaSection}Section` |
| Provider | `{feature}Provider` (camelCase) |

### Tanda Fase 1 Selesai
- [ ] Struktur folder sudah ditulis di kertas/catatan
- [ ] Semua nama file dan class sudah ditentukan

---

## Fase 2: Buat Notifier

**Tujuan:** Pindahkan semua state dan logic dari widget ke Notifier.

### Langkah 1 — Buat FeatureState

```dart
class FeatureState {
  // Salin semua variabel dari _state lama widget di sini
  final String judulContoh;
  final bool isLoading;
  final String? errorMessage;   // nullable → bisa di-clear

  const FeatureState({
    this.judulContoh = '',
    this.isLoading = false,
    this.errorMessage,
  });

  FeatureState copyWith({
    String? judulContoh,
    bool? isLoading,
    String? errorMessage,       // TANPA ?? this.errorMessage → lihat R4 tantangan #4
  }) {
    return FeatureState(
      judulContoh: judulContoh ?? this.judulContoh,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,   // null = hapus error (intentional)
    );
  }
}
```

> **Tips computed getter:** Jika ada nilai yang selalu dihitung dari state lain,
> taruh sebagai getter di State — bukan field tersendiri.
> ```dart
> int get answeredCount => answers.length;
> String get formattedTime => /* hitung dari remainingTime */;
> ```

### Langkah 2 — Pilih tipe provider

**Tipe biasa** — screen tidak butuh parameter dari luar:
```dart
final featureProvider =
    StateNotifierProvider.autoDispose<FeatureNotifier, FeatureState>(
  (ref) => FeatureNotifier(ref),
);
```

**Tipe family** — screen butuh parameter (misal `examId` dari route):
```dart
final featureProvider = StateNotifierProvider
    .autoDispose
    .family<FeatureNotifier, FeatureState, String>(
  (ref, examId) => FeatureNotifier(ref, examId),
);

// Cara pakai di widget:
final state = ref.watch(featureProvider(examId));
final notifier = ref.read(featureProvider(examId).notifier);
```

> **Kapan pakai family?** Saat screen-mu menerima parameter ID dari router
> (misal `GoRouter` passes `examId` via `state.pathParameters`), dan
> Notifier perlu ID itu untuk fetch data.

### Langkah 3 — Buat FeatureNotifier

Susun method dalam grup berurutan:

```dart
class FeatureNotifier extends StateNotifier<FeatureState> {
  final Ref _ref;
  static final _supabase = Supabase.instance.client;

  // Jika ada timer/subscription, deklarasikan di sini:
  // Timer? _timer;
  // StreamSubscription? _subscription;

  FeatureNotifier(this._ref) : super(const FeatureState()) {
    loadInitialData();
  }

  // Jika ada timer/subscription, override dispose():
  // @override
  // void dispose() {
  //   _timer?.cancel();
  //   _subscription?.cancel();
  //   super.dispose();
  // }

  // ========= GROUP: Inisialisasi =========
  Future<void> loadInitialData() async { ... }

  // ========= GROUP: Update Fields =========
  void updateJudul(String value) { ... }

  // ========= GROUP: Submit =========
  Future<bool> submit() async { ... }
}

// Provider di baris paling bawah file
final featureProvider = ...
```

### Langkah 4 — Verifikasi

```bash
dart analyze lib/screens/{role}/{feature}/
```

Tidak boleh ada error sebelum lanjut ke Fase 3.

### Tanda Fase 2 Selesai
- [ ] `FeatureState` dengan semua field dan `copyWith` sudah dibuat
- [ ] `FeatureNotifier` dengan semua method sudah dibuat
- [ ] Provider sudah dideklarasikan di baris paling bawah
- [ ] `dart analyze` tidak ada error

---

## Fase 3: Buat Sections

**Tujuan:** Pindahkan blok UI dari widget lama ke file section masing-masing.

### Urutan yang disarankan (simpel → kompleks)

1. Section toggle / switch (paling sedikit dependensi)
2. Section text field / form biasa
3. Section date/time picker
4. Section dropdown
5. Section status / indikator
6. Section dengan file upload
7. Dialog-dialog
8. Section orchestrator (yang memanggil dialog)
9. BottomNavigationBar section (jika ada)

### Template section standar

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : nama_section.dart
// SECTION: Nama Section
// Fungsi : [Deskripsi singkat apa yang ditampilkan]
// State  : FeatureState via featureProvider
// Methods: method1(), method2()
// ══════════════════════════════════════════════════════════════

class NamaSection extends ConsumerWidget {
  const NamaSection({super.key});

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
            // UI section di sini
          ],
        ),
      ),
    );
  }
}
```

### Kapan section boleh punya constructor param?

Section **tidak boleh** menerima data state via constructor (prop drilling).
Tapi **boleh** menerima parameter UI murni yang bukan bagian dari state:

```dart
// ✅ BOLEH — ini UI concern, bukan state
class QuestionCardSection extends ConsumerWidget {
  final String examId;           // dibutuhkan untuk memanggil provider family
  final int questionIndex;       // index UI, bukan state
  final TextEditingController? essayController;  // controller UI

  const QuestionCardSection({
    super.key,
    required this.examId,
    required this.questionIndex,
    this.essayController,
  });
}

// ❌ JANGAN — ini prop drilling state
class BasicInfoSection extends ConsumerWidget {
  final String title;            // ini state — akses via ref.watch()
  final Function(String) onChanged;
}
```

### TextEditingController: milik siapa?

`TextEditingController` adalah UI concern — dipegang oleh **screen** (bukan Notifier),
lalu diteruskan ke section via constructor jika diperlukan.

```dart
// Di screen (_FeatureScreenState):
final _essayController = TextEditingController();

@override
void dispose() {
  _essayController.dispose();
  super.dispose();
}

// Di build():
QuestionCardSection(
  essayController: _essayController,
  ...
)
```

### Tanda Fase 3 Selesai
- [ ] Semua section sudah dibuat
- [ ] Tidak ada section yang menerima data state via constructor
- [ ] `dart analyze` tidak ada error baru setelah setiap file dibuat

---

## Fase 4: Buat Screen Baru

**Tujuan:** Susun Scaffold + AppBar + semua section di file screen baru.

### Screen hanya boleh berisi:

```
✅ Scaffold, AppBar, Form, SingleChildScrollView, Column
✅ Section widgets: BasicInfoSection(), ConfigSection(), dst
✅ Tombol submit dan back navigation
✅ GlobalKey<FormState> — milik screen
✅ TextEditingController — milik screen
✅ _handleBack() dan _handleSubmit() sebagai private method
✅ _buildErrorState() dan _buildEmptyState() sebagai private method
```

### Template screen

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : feature_screen.dart
// Fungsi : Entry point halaman [NamaHalaman]
//          Hanya berisi Scaffold, AppBar, Form, dan susunan section
// Provider: featureProvider
// ══════════════════════════════════════════════════════════════

class FeatureScreen extends ConsumerStatefulWidget {
  const FeatureScreen({super.key});

  @override
  ConsumerState<FeatureScreen> createState() => _FeatureScreenState();
}

class _FeatureScreenState extends ConsumerState<FeatureScreen> {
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
            if (!state.isLoading)
              TextButton(onPressed: _handleBack, child: const Text('Batal')),
            IconButton(
              icon: state.isLoading
                  ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.check),
              onPressed: state.isLoading ? null : _handleSubmit,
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _handleBack() {
    // Jika screen read-only (tidak ada form), cukup:
    // context.pop();

    // Jika screen punya form dengan data:
    final hasData = ref.read(featureProvider).hasUnsavedData;
    if (!hasData) { context.pop(); return; }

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
            onPressed: () { Navigator.pop(context); context.pop(); },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    final success = await ref.read(featureProvider.notifier).submit();
    if (success && mounted) context.go('/route-tujuan');
  }
}
```

### Tanda Fase 4 Selesai
- [ ] Screen sudah dibuat dan menggunakan semua section
- [ ] `_handleBack()` dan `_handleSubmit()` sudah diimplementasikan
- [ ] `dart analyze` tidak ada error

---

## Fase 5: Switch Router & Test Manual

**Tujuan:** Sambungkan screen baru ke router dan verifikasi semua fitur berjalan.

### Update router

```dart
// Di app_router.dart — ganti import ke file baru:
import 'screens/{role}/{feature}/{feature}_screen.dart';
// (hapus import ke file lama)
```

Lakukan **hot restart** (bukan hot reload) setelah ganti router.

### Checklist test manual

```
□ Halaman bisa dibuka dari navigasi sebelumnya
□ Data awal termuat (dropdown terisi, nilai default benar)
□ Semua field bisa diisi
□ Validasi form muncul saat field kosong / format salah
□ Semua fitur utama berjalan (filter, search, toggle, upload, dst)
□ Submit berhasil → navigasi ke halaman yang benar
□ Submit gagal → pesan error muncul + debug log tercetak di console
□ Back dengan data diisi → dialog konfirmasi muncul
□ Back tanpa data → langsung kembali
□ (Jika ada timer) Timer berjalan dan berhenti dengan benar
□ (Jika ada polling) Data refresh otomatis sesuai interval
```

### Tanda Fase 5 Selesai
- [ ] Semua item checklist dicentang
- [ ] Tidak ada error di console saat penggunaan normal

---

## Fase 6: Cleanup & Dokumentasi

**Tujuan:** Hapus file lama, dokumentasikan, commit.

### Langkah berurutan

**Step 1 — Verifikasi sekali lagi**
```bash
dart analyze
```
Tidak ada error atau warning baru.

**Step 2 — Dokumentasi file lama** *(sebelum dihapus)*
Jika ada bagian yang kompleks dan perlu catatan, tambahkan komentar di file lama sebelum hapus.

**Step 3 — Hapus file lama**
Hapus file screen lama (yang monolitik). Cek tidak ada import yang rusak:
```bash
dart analyze
```

**Step 4 — Update riwayat blueprint**
Tambah baris di tabel Riwayat Implementasi di `refactoring-screen-blueprint.md`:
```
| YYYY-MM-DD | NamaScreen | Role | docs/Fitur/{Role}/nama_refactor_design.md |
```

**Step 5 — Commit**
```
git add lib/screens/{role}/{feature}/
git commit -m "refactor: NamaScreen ke folder {feature}/"
```

### Tanda Fase 6 Selesai
- [ ] File lama sudah dihapus
- [ ] `dart analyze` bersih
- [ ] Riwayat blueprint sudah diupdate
- [ ] Commit sudah dibuat

---

---

# BAGIAN 2 — REFERENSI CEPAT

---

## R1: Cara Identifikasi Section dari File Besar

Buka file lama dan cari pola berikut — setiap pola ini kemungkinan besar adalah satu section:

| Pola yang dicari | Artinya |
|---|---|
| `Card(child: ...)` yang berdiri sendiri | Satu section |
| `Column(children: [...])` besar yang diberi komentar | Satu section |
| Blok `if (kondisi) ... else ...` yang besar | Section kondisional |
| `showDialog(...)` yang merender widget panjang | Satu dialog file |
| `BottomNavigationBar(...)` | Section bottom nav |
| Group method private yang berkaitan: `_buildSoalList()`, `_buildSoalItem()` | Satu section + sub-widget |

**Cara cepat:** Cari semua method yang namanya `_build...()` di file lama —
setiap method ini kemungkinan adalah calon section atau sub-widget.

---

## R2: Cara Identifikasi State dari StatefulWidget

Buka file lama dan cari:

```
1. Semua variabel yang dideklarasikan di dalam class _NamaScreenState { }
2. Semua pemanggilan setState(() { ... }) — isinya adalah mutasi state
3. Semua variabel di initState() yang di-assign nilainya
```

**Pisahkan mana state, mana UI concern:**

| Ini STATE → pindah ke Notifier | Ini UI CONCERN → tetap di screen |
|---|---|
| Data dari Supabase | `GlobalKey<FormState>` |
| Status loading / error | `TextEditingController` |
| Nilai form (judul, deskripsi, dst) | `ScrollController` |
| List data (soal, siswa, dst) | `TabController` |
| Filter yang dipilih | Index animasi |
| Flag boolean bisnis | `FocusNode` |

---

## R3: Keputusan Cepat (FAQ)

### Provider biasa atau family?

```
Apakah screen-mu menerima parameter ID dari route? (misal examId, userId)
  → YA  : pakai .family
  → TIDAK: pakai biasa (autoDispose)
```

### Section perlu subfolder?

```
Apakah section ini punya lebih dari 1 file pendukung?
(dialog, sub-widget terpisah, card terpisah)
  → YA  : buat subfolder, taruh section utama DI DALAM subfolder
  → TIDAK: taruh langsung di folder sections/
```

### State ini di Notifier atau di widget?

```
Apakah nilai ini perlu diakses dari lebih dari satu section?
  → YA  : taruh di Notifier

Apakah nilai ini berubah karena aksi user (input, tombol, pilihan)?
  → YA  : taruh di Notifier

Apakah nilai ini adalah data dari Supabase?
  → YA  : taruh di Notifier

Apakah nilai ini murni UI (controller, key, index animasi)?
  → YA  : tetap di widget / screen
```

### Section boleh punya constructor param?

```
Apakah param itu adalah state? (judul, list data, status)
  → JANGAN — akses via ref.watch() saja

Apakah param itu adalah UI concern? (index, controller, examId untuk family)
  → BOLEH — ini pengecualian yang valid
```

### Screen perlu ConsumerStatefulWidget atau ConsumerWidget?

```
Apakah screen punya GlobalKey<FormState>, TextEditingController,
ScrollController, atau perlu override initState/dispose?
  → YA  : pakai ConsumerStatefulWidget
  → TIDAK: pakai ConsumerWidget (lebih simpel)
```

---

## R4: Tantangan Umum & Solusinya

### Tantangan 1 — Provider family: cara pakai di widget

**Masalah:** Screen pakai `examProvider(examId)` tapi tidak tahu cara pass `examId` ke section.

**Solusi:** Pass `examId` via constructor (ini UI concern yang valid), atau ambil dari widget parameter di level screen.

```dart
// Di screen — ambil dari route:
final examId = GoRouterState.of(context).pathParameters['examId']!;

// Pass ke section via constructor:
QuestionCardSection(examId: examId, questionIndex: i)

// Di section — pakai untuk panggil provider:
final state = ref.watch(examProvider(examId));
```

---

### Tantangan 2 — Timer / polling: lupa cancel

**Masalah:** App crash atau memory leak karena timer tidak di-cancel saat halaman ditutup.

**Solusi:** Selalu override `dispose()` di Notifier jika ada Timer atau StreamSubscription.

```dart
class FeatureNotifier extends StateNotifier<FeatureState> {
  Timer? _timer;
  StreamSubscription? _sub;

  FeatureNotifier(this._ref) : super(const FeatureState()) {
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) refresh();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sub?.cancel();
    super.dispose();   // ← JANGAN lupa ini
  }
}
```

---

### Tantangan 3 — WidgetRef disimpan di constructor (anti-pattern)

**Masalah:** Menyimpan `ref` sebagai field constructor di ConsumerWidget menyebabkan compile error atau stale ref.

**Solusi:** ConsumerWidget menerima `ref` segar di `build()` — tidak perlu simpan.

```dart
// ❌ SALAH
class MySection extends ConsumerWidget {
  final WidgetRef ref;   // compile error!
  const MySection({required this.ref});
}

// ✅ BENAR
class MySection extends ConsumerWidget {
  const MySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ref di sini selalu segar
    final notifier = ref.read(featureProvider.notifier);
  }
}
```

---

### Tantangan 4 — copyWith untuk field nullable yang perlu di-clear

**Masalah:** Ingin set `errorMessage` kembali ke `null` lewat copyWith, tapi selalu tertimpa nilai lama.

**Solusi:** Ada dua pola di copyWith — pilih sesuai kebutuhan field.

```dart
FeatureState copyWith({
  String? judul,
  bool? isLoading,
  String? errorMessage,      // field yang bisa di-clear
}) {
  return FeatureState(
    judul: judul ?? this.judul,          // null = "jangan ubah"
    isLoading: isLoading ?? this.isLoading,
    errorMessage: errorMessage,           // null = "hapus error" ← TANPA ??
  );
}

// Cara pakai:
state = state.copyWith(errorMessage: null);    // ✅ hapus error
state = state.copyWith(errorMessage: 'Gagal'); // ✅ set error
```

Jika butuh lebih eksplisit, pakai flag boolean:
```dart
// Alternatif dengan flag — lebih verbose tapi lebih jelas:
FeatureState copyWith({
  bool clearError = false,
  String? errorMessage,
}) {
  return FeatureState(
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
  );
}
state = state.copyWith(clearError: true);
```

---

### Tantangan 5 — Computed getter vs field state

**Masalah:** Bingung apakah nilai turunan (seperti jumlah jawaban, format waktu) perlu jadi field state tersendiri.

**Solusi:** Jika nilainya selalu bisa dihitung dari field lain yang sudah ada di state, jadikan **getter** — bukan field.

```dart
class ExamState {
  final List<Map<String, dynamic>> answers;
  final Duration remainingTime;

  // ✅ Getter — dihitung dari answers, tidak perlu disimpan
  int get answeredCount => answers.length;

  // ✅ Getter — dihitung dari remainingTime, tidak perlu disimpan
  String get formattedTime {
    final m = remainingTime.inMinutes.remainder(60);
    final s = remainingTime.inSeconds.remainder(60);
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}
```

---

### Tantangan 6 — State filter: allItems vs filteredItems

**Masalah:** Bingung apakah harus simpan semua data dan data terfilter, atau hanya salah satu.

**Solusi:** Simpan **keduanya** di state. Filter dilakukan di Notifier setiap kali filter berubah.

```dart
class FeatureState {
  final List<Map<String, dynamic>> allItems;       // data asli dari Supabase
  final List<Map<String, dynamic>> filteredItems;  // yang ditampilkan
  final String selectedFilter;
  final String searchQuery;
}

// Di Notifier — jalankan filter setiap kali query berubah:
void updateSearch(String query) {
  state = state.copyWith(
    searchQuery: query,
    filteredItems: _applyFilter(state.allItems, query, state.selectedFilter),
  );
}

List<Map<String, dynamic>> _applyFilter(List items, String query, String filter) {
  return items.where((item) {
    final matchesSearch = item['name'].toString().toLowerCase().contains(query.toLowerCase());
    final matchesFilter = filter == 'Semua' || item['type'] == filter;
    return matchesSearch && matchesFilter;
  }).toList();
}
```

---

### Tantangan 7 — Section kompleks: orchestrator memanggil dialog

**Masalah:** Section yang memiliki tombol untuk membuka dialog — bagaimana strukturnya?

**Solusi:** Section utama adalah **orchestrator** — dia yang panggil `showDialog()`, bukan screen.

```dart
class QuestionSection extends ConsumerWidget {
  const QuestionSection({super.key});

  // Method dialog ada di section, bukan di screen
  void _openAddDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => const MCQuestionDialog(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        ElevatedButton(
          onPressed: () => _openAddDialog(context),
          child: const Text('Tambah Soal'),
        ),
      ],
    );
  }
}
```

---

### Tantangan 8 — Screen read-only: apakah tetap perlu Notifier?

**Masalah:** Screen hanya menampilkan data (tidak ada form), apakah tetap perlu dibuat Notifier?

**Solusi:** Ya, tetap buat Notifier. Fetch data dari Supabase tetap logic bisnis yang harus ada di Notifier, bukan di widget.

```dart
// ✅ Notifier untuk screen read-only tetap valid
class DetailNotifier extends StateNotifier<DetailState> {
  DetailNotifier(this._ref, this._id) : super(const DetailState()) {
    loadData();
  }

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true);
    final data = await _supabase.from('table').select(...).eq('id', _id).single();
    state = state.copyWith(data: data, isLoading: false);
  }
}
```

Screen read-only tetap pakai `ConsumerStatefulWidget` jika perlu `PopScope`
untuk konsistensi, atau `ConsumerWidget` jika benar-benar sederhana.

---

## R5: Template Kode Lengkap

### Template FeatureState

```dart
class FeatureState {
  final String title;
  final List<Map<String, dynamic>> items;
  final bool isLoading;
  final String? errorMessage;

  const FeatureState({
    this.title = '',
    this.items = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  // Computed getter contoh:
  bool get hasItems => items.isNotEmpty;

  FeatureState copyWith({
    String? title,
    List<Map<String, dynamic>>? items,
    bool? isLoading,
    String? errorMessage,    // tanpa ?? → bisa di-clear ke null
  }) {
    return FeatureState(
      title: title ?? this.title,
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}
```

### Template FeatureNotifier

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

  // Memuat data awal dari Supabase
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadInitialData() async {
    debugPrint('=== [Feature] loadInitialData() ===');
    state = state.copyWith(isLoading: true);
    try {
      final data = await _supabase.from('table').select('*');
      state = state.copyWith(
        items: List<Map<String, dynamic>>.from(data),
        isLoading: false,
      );
      debugPrint('[Feature] Data berhasil dimuat: ${data.length} item');
    } catch (e, st) {
      debugPrint('[Feature] ERROR loadInitialData: $e');
      debugPrint('[Feature] StackTrace: $st');
      state = state.copyWith(isLoading: false, errorMessage: 'Gagal memuat data');
      _ref.read(notificationProvider.notifier).showError('Gagal memuat data');
    }
  }

  // ========= GROUP: Submit =========

  // Validasi bisnis dan simpan ke Supabase
  // Return: true jika berhasil, false jika gagal
  Future<bool> submit() async {
    debugPrint('=== [Feature] submit() dipanggil ===');
    state = state.copyWith(isLoading: true);
    try {
      await _supabase.from('table').insert({...});
      debugPrint('=== [Feature] submit() SELESAI ===');
      return true;
    } catch (e, st) {
      debugPrint('[Feature] ERROR submit: $e');
      debugPrint('[Feature] StackTrace: $st');
      _ref.read(notificationProvider.notifier).showError('Gagal menyimpan');
      return false;
    } finally {
      if (mounted) state = state.copyWith(isLoading: false);
    }
  }
}

final featureProvider =
    StateNotifierProvider.autoDispose<FeatureNotifier, FeatureState>(
  (ref) => FeatureNotifier(ref),
);
```

### Template Section

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : nama_section.dart
// SECTION: Nama Section
// Fungsi : [Deskripsi singkat]
// State  : FeatureState via featureProvider
// Methods: method1(), method2()
// ══════════════════════════════════════════════════════════════

class NamaSection extends ConsumerWidget {
  const NamaSection({super.key});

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
            Text('Judul Section',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            // konten section
          ],
        ),
      ),
    );
  }
}
```

---

## R6: Checklist Selesai

Sebelum PR / commit final, centang semua ini:

```
□ dart analyze — tidak ada error atau warning baru
□ Semua fitur screen lama berjalan di screen baru
□ File lama sudah dihapus
□ Route sudah mengarah ke file baru (dalam folder)
□ Semua section tidak ada yang menerima state via constructor
□ Provider pakai autoDispose
□ Notifier punya dispose() jika ada Timer/StreamSubscription
□ Debug log pakai prefix [NamaFeature] konsisten
□ Riwayat di refactoring-screen-blueprint.md sudah diupdate
□ Commit sudah dibuat dengan pesan yang jelas
```
