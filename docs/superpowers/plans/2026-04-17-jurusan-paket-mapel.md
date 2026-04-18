# Jurusan + Paket Mata Pelajaran Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tambah tabel `jurusan` sebagai jembatan antara kelas dan mata pelajaran, lengkap dengan layar admin untuk mengelola jurusan dan memperbarui kelas management dengan dropdown jurusan.

**Architecture:** Service layer static methods → StateNotifier → Screen/Dialog. Tabel baru `jurusan` + `jurusan_subjects` (junction many-to-many) + kolom nullable `jurusan_id` di `classes`. Admin layar baru menggunakan `ResponsiveLayoutWrapper` dengan mobile card list + desktop layout. Class management dialogs diperbarui dengan jurusan dropdown.

**Tech Stack:** Flutter + Riverpod (StateNotifier) + Supabase + go_router, ResponsiveLayoutWrapper (breakpoint 768px), AdminBottomNavigation (5 items), AppSidebar

---

## File Map

**Create:**
- `supabase/migrations/20260417000000_add_jurusan.sql` — migration tabel jurusan + jurusan_subjects + alter classes
- `lib/services/admin/admin_jurusan_service.dart` — CRUD jurusan + subject package management
- `lib/screens/admin/jurusan_management/jurusan_management_notifier.dart` — StateNotifier + provider
- `lib/screens/admin/jurusan_management/jurusan_management_screen.dart` — responsive screen
- `lib/screens/admin/jurusan_management/sections/jurusan_card.dart` — card widget per jurusan
- `lib/screens/admin/jurusan_management/sections/add_edit_jurusan_dialog.dart` — dialog tambah/edit

**Modify:**
- `lib/services/admin/admin_class_service.dart` — tambah `jurusan_id` ke createClass, updateClass, fetchAllClasses
- `lib/screens/admin/class_management/class_management_notifier.dart` — tambah `allJurusan` ke state + loadJurusan
- `lib/screens/admin/class_management/sections/class_list/add_class_dialog.dart` — tambah jurusan dropdown
- `lib/screens/admin/class_management/sections/class_list/edit_class_dialog.dart` — tambah jurusan dropdown
- `lib/screens/admin/class_management/sections/class_list/class_list_section.dart` — tambah chip jurusan di card
- `lib/app_router.dart` — tambah route `/admin/jurusan`
- `lib/widgets/admin_bottom_navigation.dart` — tidak diubah (bottom nav tetap 5 item, jurusan bisa diakses dari sidebar/extra menu)
- `lib/widgets/app_sidebar.dart` — tambah item Jurusan di admin menu

---

### Task 1: Database Migration

**Files:**
- Create: `supabase/migrations/20260417000000_add_jurusan.sql`

- [ ] **Step 1: Buat migration file**

```sql
-- supabase/migrations/20260417000000_add_jurusan.sql

-- Tabel jurusan
CREATE TABLE IF NOT EXISTS jurusan (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name        TEXT UNIQUE NOT NULL,
  description TEXT,
  created_at  TIMESTAMPTZ DEFAULT NOW(),
  updated_at  TIMESTAMPTZ DEFAULT NOW()
);

-- Junction many-to-many jurusan ↔ subjects
CREATE TABLE IF NOT EXISTS jurusan_subjects (
  jurusan_id UUID REFERENCES jurusan(id) ON DELETE CASCADE,
  subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
  PRIMARY KEY (jurusan_id, subject_id)
);

-- Tambah FK nullable jurusan_id ke classes
ALTER TABLE classes
  ADD COLUMN IF NOT EXISTS jurusan_id UUID REFERENCES jurusan(id) ON DELETE SET NULL;

-- RLS: jurusan — read semua authenticated, write hanya Admin
ALTER TABLE jurusan ENABLE ROW LEVEL SECURITY;

CREATE POLICY "jurusan_read_authenticated" ON jurusan
  FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "jurusan_write_admin" ON jurusan
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE users.id = auth.uid() AND users.role = 'Admin'
    )
  );

-- RLS: jurusan_subjects — sama dengan jurusan
ALTER TABLE jurusan_subjects ENABLE ROW LEVEL SECURITY;

CREATE POLICY "jurusan_subjects_read_authenticated" ON jurusan_subjects
  FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "jurusan_subjects_write_admin" ON jurusan_subjects
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE users.id = auth.uid() AND users.role = 'Admin'
    )
  );
```

- [ ] **Step 2: Apply migration via Supabase MCP**

Gunakan `mcp__plugin_supabase_supabase__apply_migration` dengan content file di atas dan nama `add_jurusan`.

- [ ] **Step 3: Verifikasi tabel ada**

Gunakan `mcp__plugin_supabase_supabase__execute_sql`:
```sql
SELECT table_name FROM information_schema.tables
WHERE table_schema = 'public'
AND table_name IN ('jurusan', 'jurusan_subjects');
```
Expected: 2 baris dikembalikan.

```sql
SELECT column_name FROM information_schema.columns
WHERE table_name = 'classes' AND column_name = 'jurusan_id';
```
Expected: 1 baris dikembalikan.

- [ ] **Step 4: Commit**

```bash
git add supabase/migrations/20260417000000_add_jurusan.sql
git commit -m "feat: add jurusan + jurusan_subjects tables + classes.jurusan_id FK"
```

---

### Task 2: AdminJurusanService

**Files:**
- Create: `lib/services/admin/admin_jurusan_service.dart`

- [ ] **Step 1: Tulis service**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : admin_jurusan_service.dart
// DOMAIN : Admin — manajemen jurusan + paket mata pelajaran
// Methods: fetchAllJurusan, createJurusan, updateJurusan, deleteJurusan,
//          fetchAllSubjects
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminJurusanService {
  static final _supabase = Supabase.instance.client;

  // Fetch semua jurusan beserta daftar subject_id dalam paketnya
  static Future<List<Map<String, dynamic>>> fetchAllJurusan() async {
    debugPrint('[AdminJurusanService] fetchAllJurusan');
    final result = await _supabase
        .from('jurusan')
        .select('''
          id,
          name,
          description,
          created_at,
          jurusan_subjects(
            subject_id,
            subjects(id, name)
          )
        ''')
        .order('name');
    return List<Map<String, dynamic>>.from(result);
  }

  // Fetch semua subjects untuk multi-select di dialog
  static Future<List<Map<String, dynamic>>> fetchAllSubjects() async {
    final result = await _supabase
        .from('subjects')
        .select('id, name')
        .order('name');
    return List<Map<String, dynamic>>.from(result);
  }

  // Buat jurusan baru + insert subject package sekaligus
  static Future<void> createJurusan({
    required String name,
    String? description,
    required List<String> subjectIds,
  }) async {
    debugPrint('[AdminJurusanService] createJurusan: $name');
    final created = await _supabase
        .from('jurusan')
        .insert({
          'name': name,
          'description': description?.isEmpty == true ? null : description,
        })
        .select()
        .single();

    if (subjectIds.isNotEmpty) {
      await _supabase.from('jurusan_subjects').insert(
        subjectIds.map((id) => {
          'jurusan_id': created['id'],
          'subject_id': id,
        }).toList(),
      );
    }
  }

  // Update jurusan: update name/description + replace seluruh subject package
  static Future<void> updateJurusan({
    required String jurusanId,
    required String name,
    String? description,
    required List<String> subjectIds,
  }) async {
    debugPrint('[AdminJurusanService] updateJurusan: $jurusanId');
    await _supabase.from('jurusan').update({
      'name': name,
      'description': description?.isEmpty == true ? null : description,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', jurusanId);

    // Replace package: hapus semua lama, insert semua baru
    await _supabase.from('jurusan_subjects').delete().eq('jurusan_id', jurusanId);
    if (subjectIds.isNotEmpty) {
      await _supabase.from('jurusan_subjects').insert(
        subjectIds.map((id) => {
          'jurusan_id': jurusanId,
          'subject_id': id,
        }).toList(),
      );
    }
  }

  // Hapus jurusan — ON DELETE CASCADE handles jurusan_subjects,
  // ON DELETE SET NULL handles classes.jurusan_id
  static Future<void> deleteJurusan(String jurusanId) async {
    debugPrint('[AdminJurusanService] deleteJurusan: $jurusanId');
    await _supabase.from('jurusan').delete().eq('id', jurusanId);
  }
}
```

- [ ] **Step 2: Verifikasi kompilasi**

```bash
flutter analyze lib/services/admin/admin_jurusan_service.dart
```
Expected: No errors.

- [ ] **Step 3: Commit**

```bash
git add lib/services/admin/admin_jurusan_service.dart
git commit -m "feat: add AdminJurusanService with CRUD + subject package management"
```

---

### Task 3: JurusanManagementNotifier

**Files:**
- Create: `lib/screens/admin/jurusan_management/jurusan_management_notifier.dart`

- [ ] **Step 1: Tulis notifier**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : jurusan_management_notifier.dart
// Fungsi : State management untuk JurusanManagementScreen
// Provider: jurusanManagementProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/admin/admin_jurusan_service.dart';

class JurusanManagementState {
  final List<Map<String, dynamic>> jurusanList;
  final List<Map<String, dynamic>> allSubjects;
  final bool isLoading;

  const JurusanManagementState({
    this.jurusanList = const [],
    this.allSubjects = const [],
    this.isLoading = false,
  });

  JurusanManagementState copyWith({
    List<Map<String, dynamic>>? jurusanList,
    List<Map<String, dynamic>>? allSubjects,
    bool? isLoading,
  }) {
    return JurusanManagementState(
      jurusanList: jurusanList ?? this.jurusanList,
      allSubjects: allSubjects ?? this.allSubjects,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class JurusanManagementNotifier extends StateNotifier<JurusanManagementState> {
  final Ref _ref;

  JurusanManagementNotifier(this._ref) : super(const JurusanManagementState()) {
    loadData();
  }

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true);
    try {
      final results = await Future.wait([
        AdminJurusanService.fetchAllJurusan(),
        AdminJurusanService.fetchAllSubjects(),
      ]);
      state = state.copyWith(
        jurusanList: results[0],
        allSubjects: results[1],
        isLoading: false,
      );
    } catch (e, st) {
      debugPrint('[JurusanManagement] ERROR loadData: $e\n$st');
      state = state.copyWith(isLoading: false);
      _ref.read(notificationProvider.notifier).showError('Gagal memuat data jurusan: $e');
    }
  }

  Future<bool> createJurusan({
    required String name,
    String? description,
    required List<String> subjectIds,
  }) async {
    try {
      await AdminJurusanService.createJurusan(
        name: name,
        description: description,
        subjectIds: subjectIds,
      );
      _ref.read(notificationProvider.notifier).showSuccess('Jurusan berhasil ditambahkan');
      await loadData();
      return true;
    } catch (e, st) {
      debugPrint('[JurusanManagement] ERROR createJurusan: $e\n$st');
      _ref.read(notificationProvider.notifier).showError('Gagal menambahkan jurusan: $e');
      return false;
    }
  }

  Future<bool> updateJurusan({
    required String jurusanId,
    required String name,
    String? description,
    required List<String> subjectIds,
  }) async {
    try {
      await AdminJurusanService.updateJurusan(
        jurusanId: jurusanId,
        name: name,
        description: description,
        subjectIds: subjectIds,
      );
      _ref.read(notificationProvider.notifier).showSuccess('Jurusan berhasil diperbarui');
      await loadData();
      return true;
    } catch (e, st) {
      debugPrint('[JurusanManagement] ERROR updateJurusan: $e\n$st');
      _ref.read(notificationProvider.notifier).showError('Gagal memperbarui jurusan: $e');
      return false;
    }
  }

  Future<bool> deleteJurusan(String jurusanId) async {
    try {
      await AdminJurusanService.deleteJurusan(jurusanId);
      _ref.read(notificationProvider.notifier).showSuccess('Jurusan berhasil dihapus');
      await loadData();
      return true;
    } catch (e, st) {
      debugPrint('[JurusanManagement] ERROR deleteJurusan: $e\n$st');
      _ref.read(notificationProvider.notifier).showError('Gagal menghapus jurusan: $e');
      return false;
    }
  }
}

final jurusanManagementProvider = StateNotifierProvider
    .autoDispose<JurusanManagementNotifier, JurusanManagementState>(
  (ref) => JurusanManagementNotifier(ref),
);
```

- [ ] **Step 2: Verifikasi kompilasi**

```bash
flutter analyze lib/screens/admin/jurusan_management/jurusan_management_notifier.dart
```
Expected: No errors.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/admin/jurusan_management/jurusan_management_notifier.dart
git commit -m "feat: add JurusanManagementNotifier with CRUD operations"
```

---

### Task 4: Add/Edit Jurusan Dialog

**Files:**
- Create: `lib/screens/admin/jurusan_management/sections/add_edit_jurusan_dialog.dart`

- [ ] **Step 1: Tulis dialog**

Dialog dipakai untuk tambah (jurusan == null) dan edit (jurusan != null). Multi-select subjects dengan checkboxes + search field.

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : add_edit_jurusan_dialog.dart
// DIALOG : Tambah / Edit Jurusan
// Fungsi : Form dengan nama, deskripsi, multi-select mata pelajaran
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../jurusan_management_notifier.dart';

class AddEditJurusanDialog extends ConsumerStatefulWidget {
  // null = mode tambah, non-null = mode edit
  final Map<String, dynamic>? jurusan;

  const AddEditJurusanDialog({super.key, this.jurusan});

  @override
  ConsumerState<AddEditJurusanDialog> createState() =>
      _AddEditJurusanDialogState();
}

class _AddEditJurusanDialogState extends ConsumerState<AddEditJurusanDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  final TextEditingController _subjectSearchController =
      TextEditingController();

  late Set<String> _selectedSubjectIds;
  String _subjectSearchQuery = '';

  bool get _isEdit => widget.jurusan != null;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.jurusan?['name'] ?? '');
    _descriptionController =
        TextEditingController(text: widget.jurusan?['description'] ?? '');

    // Pre-fill selected subjects dari jurusan yang di-edit
    if (_isEdit) {
      final rawSubjects =
          widget.jurusan!['jurusan_subjects'] as List? ?? [];
      _selectedSubjectIds = rawSubjects
          .map((js) => js['subject_id'] as String)
          .toSet();
    } else {
      _selectedSubjectIds = {};
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _subjectSearchController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama jurusan wajib diisi')),
      );
      return;
    }
    if (_selectedSubjectIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih minimal 1 mata pelajaran')),
      );
      return;
    }

    final notifier = ref.read(jurusanManagementProvider.notifier);
    bool success;

    if (_isEdit) {
      success = await notifier.updateJurusan(
        jurusanId: widget.jurusan!['id'] as String,
        name: name,
        description: _descriptionController.text.trim(),
        subjectIds: _selectedSubjectIds.toList(),
      );
    } else {
      success = await notifier.createJurusan(
        name: name,
        description: _descriptionController.text.trim(),
        subjectIds: _selectedSubjectIds.toList(),
      );
    }

    if (success && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final allSubjects =
        ref.watch(jurusanManagementProvider).allSubjects;
    final filteredSubjects = _subjectSearchQuery.isEmpty
        ? allSubjects
        : allSubjects
            .where((s) => s['name']
                .toString()
                .toLowerCase()
                .contains(_subjectSearchQuery.toLowerCase()))
            .toList();

    return AlertDialog(
      title: Text(_isEdit ? 'Edit Jurusan' : 'Tambah Jurusan'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Jurusan *',
                  border: OutlineInputBorder(),
                  hintText: 'Contoh: IPA, IPS, Teknik Informatika',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              Text(
                'Mata Pelajaran *',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _subjectSearchController,
                decoration: const InputDecoration(
                  hintText: 'Cari mata pelajaran...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) =>
                    setState(() => _subjectSearchQuery = v),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 240),
                child: filteredSubjects.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Tidak ada mata pelajaran ditemukan'),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: filteredSubjects.length,
                        itemBuilder: (context, i) {
                          final subject = filteredSubjects[i];
                          final id = subject['id'] as String;
                          return CheckboxListTile(
                            dense: true,
                            title: Text(subject['name'] as String),
                            value: _selectedSubjectIds.contains(id),
                            onChanged: (checked) {
                              setState(() {
                                if (checked == true) {
                                  _selectedSubjectIds.add(id);
                                } else {
                                  _selectedSubjectIds.remove(id);
                                }
                              });
                            },
                          );
                        },
                      ),
              ),
              if (_selectedSubjectIds.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  '${_selectedSubjectIds.length} mata pelajaran dipilih',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(_isEdit ? 'Simpan' : 'Tambah'),
        ),
      ],
    );
  }
}
```

- [ ] **Step 2: Verifikasi kompilasi**

```bash
flutter analyze lib/screens/admin/jurusan_management/sections/add_edit_jurusan_dialog.dart
```
Expected: No errors.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/admin/jurusan_management/sections/add_edit_jurusan_dialog.dart
git commit -m "feat: add AddEditJurusanDialog with multi-select subjects"
```

---

### Task 5: JurusanCard + JurusanManagementScreen

**Files:**
- Create: `lib/screens/admin/jurusan_management/sections/jurusan_card.dart`
- Create: `lib/screens/admin/jurusan_management/jurusan_management_screen.dart`

- [ ] **Step 1: Tulis JurusanCard**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : jurusan_card.dart
// Fungsi : Card widget untuk satu jurusan di list
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../jurusan_management_notifier.dart';
import 'add_edit_jurusan_dialog.dart';

class JurusanCard extends ConsumerWidget {
  final Map<String, dynamic> jurusan;

  const JurusanCard({super.key, required this.jurusan});

  List<Map<String, dynamic>> _getSubjects() {
    final rawList = jurusan['jurusan_subjects'] as List? ?? [];
    return rawList
        .map((js) => js['subjects'] as Map<String, dynamic>? ?? {})
        .where((s) => s['name'] != null)
        .toList();
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Jurusan'),
        content: Text(
          'Hapus "${jurusan['name']}"?\n\n'
          'Kelas yang menggunakan jurusan ini akan kehilangan penjurusannya. '
          'Penugasan guru yang terkait tidak ikut terhapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.materialRed,
              foregroundColor: AppTheme.pureWhite,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await ref
          .read(jurusanManagementProvider.notifier)
          .deleteJurusan(jurusan['id'] as String);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = _getSubjects();

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    jurusan['name'] as String,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Edit',
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => AddEditJurusanDialog(jurusan: jurusan),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline,
                      color: AppTheme.materialRed),
                  tooltip: 'Hapus',
                  onPressed: () => _confirmDelete(context, ref),
                ),
              ],
            ),
            if (jurusan['description'] != null &&
                (jurusan['description'] as String).isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                jurusan['description'] as String,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 8),
            if (subjects.isEmpty)
              Text(
                'Belum ada mata pelajaran',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: subjects
                    .map((s) => Chip(
                          label: Text(s['name'] as String),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ))
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Tulis JurusanManagementScreen**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : jurusan_management_screen.dart
// Route  : /admin/jurusan
// Layout : ResponsiveLayoutWrapper — mobile card list, web 2-col grid
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import '../../../widgets/admin_bottom_navigation.dart';
import 'jurusan_management_notifier.dart';
import 'sections/jurusan_card.dart';
import 'sections/add_edit_jurusan_dialog.dart';

class JurusanManagementScreen extends ConsumerWidget {
  const JurusanManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(jurusanManagementProvider);

    final body = _JurusanBody(state: state);

    return ResponsiveLayoutWrapper(
      mobileChild: Scaffold(
        appBar: AppBar(title: const Text('Manajemen Jurusan')),
        body: body,
        floatingActionButton: FloatingActionButton(
          onPressed: () => showDialog(
            context: context,
            builder: (_) => const AddEditJurusanDialog(),
          ),
          child: const Icon(Icons.add),
        ),
        bottomNavigationBar: const AdminBottomNavigation(currentIndex: 2),
      ),
      webChild: Scaffold(
        appBar: AppBar(
          title: const Text('Manajemen Jurusan'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: ElevatedButton.icon(
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => const AddEditJurusanDialog(),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Jurusan'),
              ),
            ),
          ],
        ),
        body: body,
      ),
    );
  }
}

class _JurusanBody extends StatelessWidget {
  final JurusanManagementState state;

  const _JurusanBody({required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.jurusanList.isEmpty) {
      return const Center(
        child: Text('Belum ada jurusan. Tap + untuk menambahkan.'),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 768;
        final padding = const EdgeInsets.all(16);

        if (isDesktop) {
          // Grid 2 kolom di desktop
          return GridView.builder(
            padding: padding,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 0,
              childAspectRatio: 2.5,
            ),
            itemCount: state.jurusanList.length,
            itemBuilder: (_, i) => JurusanCard(jurusan: state.jurusanList[i]),
          );
        }

        // List vertikal di mobile
        return ListView.builder(
          padding: padding,
          itemCount: state.jurusanList.length,
          itemBuilder: (_, i) => JurusanCard(jurusan: state.jurusanList[i]),
        );
      },
    );
  }
}
```

- [ ] **Step 3: Verifikasi kompilasi**

```bash
flutter analyze lib/screens/admin/jurusan_management/
```
Expected: No errors.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/admin/jurusan_management/
git commit -m "feat: add JurusanManagementScreen with responsive layout + card list"
```

---

### Task 6: Update AdminClassService — jurusan_id Support

**Files:**
- Modify: `lib/services/admin/admin_class_service.dart`

- [ ] **Step 1: Baca file saat ini**

Baca `lib/services/admin/admin_class_service.dart` untuk memastikan versi terkini.

- [ ] **Step 2: Tambah method `fetchJurusanForDropdown` + update `fetchAllClasses` signature**

Tambah method baru setelah `deleteClass`. Juga update `fetchAllClasses` agar mengambil `jurusan_id` dan `jurusan(name)`.

Ubah query di `fetchAllClasses` fallback direct query, dari:
```dart
final result = await _supabase
    .from('classes')
    .select('id, name, description, grade_level, created_at, updated_at')
    .order('grade_level', ascending: true)
    .order('name', ascending: true);
```
Menjadi:
```dart
final result = await _supabase
    .from('classes')
    .select('id, name, description, grade_level, jurusan_id, jurusan:jurusan_id(name), created_at, updated_at')
    .order('grade_level', ascending: true)
    .order('name', ascending: true);
```

Tambah method baru di akhir class (sebelum tutup `}`):
```dart
  // Fetch semua jurusan untuk dropdown di class dialogs
  static Future<List<Map<String, dynamic>>> fetchJurusanForDropdown() async {
    final result = await _supabase
        .from('jurusan')
        .select('id, name, jurusan_subjects(subject_id, subjects(name))')
        .order('name');
    return List<Map<String, dynamic>>.from(result);
  }
```

Ubah `createClass` signature dan implementasi — tambah parameter `jurusanId`:
```dart
  static Future<void> createClass({
    required String name,
    required int gradeLevel,
    String? description,
    String? jurusanId,
  }) async {
    debugPrint('[AdminClassService] createClass: $name');
    await _supabase.rpc('create_class_for_admin', params: {
      'p_name': name,
      'p_grade_level': gradeLevel,
      'p_description': description?.isEmpty == true ? null : description,
      'p_jurusan_id': jurusanId,
    });
  }
```

Ubah `updateClass` signature dan implementasi — tambah parameter `jurusanId`:
```dart
  static Future<void> updateClass({
    required String classId,
    required String name,
    required int gradeLevel,
    String? description,
    String? jurusanId,
  }) async {
    debugPrint('[AdminClassService] updateClass: $classId');
    final success = await _supabase.rpc('update_class_for_admin', params: {
      'p_class_id': classId,
      'p_name': name,
      'p_grade_level': gradeLevel,
      'p_description': description?.isEmpty == true ? null : description,
      'p_jurusan_id': jurusanId,
    });
    if (success != true) throw Exception('Update kelas gagal');
  }
```

- [ ] **Step 3: Update Supabase RPC functions**

Kedua RPC (`create_class_for_admin` dan `update_class_for_admin`) perlu menerima parameter `p_jurusan_id`. Gunakan `mcp__plugin_supabase_supabase__execute_sql` untuk melihat definisi saat ini:
```sql
SELECT pg_get_functiondef(oid)
FROM pg_proc
WHERE proname IN ('create_class_for_admin', 'update_class_for_admin');
```

Kemudian buat migration baru `supabase/migrations/20260417000001_update_class_rpc_jurusan.sql` yang DROP dan CREATE ulang kedua fungsi dengan parameter `p_jurusan_id UUID DEFAULT NULL`. Contoh template:
```sql
-- Drop dan recreate create_class_for_admin dengan p_jurusan_id
CREATE OR REPLACE FUNCTION create_class_for_admin(
  p_name TEXT,
  p_grade_level INT,
  p_description TEXT DEFAULT NULL,
  p_jurusan_id UUID DEFAULT NULL
) RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  INSERT INTO classes (name, grade_level, description, jurusan_id)
  VALUES (p_name, p_grade_level, p_description, p_jurusan_id);
END;
$$;

-- Drop dan recreate update_class_for_admin dengan p_jurusan_id
CREATE OR REPLACE FUNCTION update_class_for_admin(
  p_class_id UUID,
  p_name TEXT,
  p_grade_level INT,
  p_description TEXT DEFAULT NULL,
  p_jurusan_id UUID DEFAULT NULL
) RETURNS BOOLEAN
LANGUAGE plpgsql SECURITY DEFINER AS $$
DECLARE
  rows_updated INT;
BEGIN
  UPDATE classes
  SET name = p_name,
      grade_level = p_grade_level,
      description = p_description,
      jurusan_id = p_jurusan_id,
      updated_at = NOW()
  WHERE id = p_class_id;
  GET DIAGNOSTICS rows_updated = ROW_COUNT;
  RETURN rows_updated > 0;
END;
$$;
```

**Catatan:** Baca definisi RPC yang ada lebih dulu sebelum mereplace — sesuaikan template di atas dengan struktur yang sudah ada (tambah parameter, jangan ganti yang sudah ada).

- [ ] **Step 4: Apply migration RPC**

Apply file `20260417000001_update_class_rpc_jurusan.sql` via Supabase MCP.

- [ ] **Step 5: Verifikasi kompilasi**

```bash
flutter analyze lib/services/admin/admin_class_service.dart
```
Expected: No errors.

- [ ] **Step 6: Commit**

```bash
git add lib/services/admin/admin_class_service.dart supabase/migrations/20260417000001_update_class_rpc_jurusan.sql
git commit -m "feat: update AdminClassService + RPC functions with jurusan_id support"
```

---

### Task 7: Update ClassManagementNotifier — jurusan Data

**Files:**
- Modify: `lib/screens/admin/class_management/class_management_notifier.dart`

- [ ] **Step 1: Baca file saat ini**

Baca `lib/screens/admin/class_management/class_management_notifier.dart`.

- [ ] **Step 2: Tambah `allJurusan` ke state dan load**

Tambah field `allJurusan` ke `ClassManagementState`:
```dart
class ClassManagementState {
  final List<Map<String, dynamic>> allClasses;
  final List<Map<String, dynamic>> filteredClasses;
  final List<Map<String, dynamic>> allJurusan;   // ← baru
  final String searchQuery;
  final bool isLoading;

  const ClassManagementState({
    this.allClasses = const [],
    this.filteredClasses = const [],
    this.allJurusan = const [],                  // ← baru
    this.searchQuery = '',
    this.isLoading = false,
  });

  bool get isEmpty => allClasses.isEmpty;

  ClassManagementState copyWith({
    List<Map<String, dynamic>>? allClasses,
    List<Map<String, dynamic>>? filteredClasses,
    List<Map<String, dynamic>>? allJurusan,      // ← baru
    String? searchQuery,
    bool? isLoading,
  }) {
    return ClassManagementState(
      allClasses: allClasses ?? this.allClasses,
      filteredClasses: filteredClasses ?? this.filteredClasses,
      allJurusan: allJurusan ?? this.allJurusan, // ← baru
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}
```

Update `loadClasses()` method untuk juga load jurusan:
```dart
  Future<void> loadClasses() async {
    debugPrint('=== [ClassManagement] loadClasses() dipanggil ===');
    state = state.copyWith(isLoading: true);
    try {
      final results = await Future.wait([
        AdminClassService.fetchAllClasses(),
        AdminClassService.fetchJurusanForDropdown(),
      ]);
      final classes = results[0];
      final jurusan = results[1];
      state = state.copyWith(
        allClasses: classes,
        filteredClasses: classes,
        allJurusan: jurusan,
        isLoading: false,
      );
      debugPrint('[ClassManagement] ${classes.length} kelas berhasil dimuat');
    } catch (e, st) {
      debugPrint('[ClassManagement] ERROR loadClasses: $e');
      debugPrint('[ClassManagement] StackTrace: $st');
      state = state.copyWith(isLoading: false);
      _ref.read(notificationProvider.notifier).showError('Gagal memuat data kelas: $e');
    }
  }
```

Update `createClass` dan `updateClass` methods untuk menerima `jurusanId`:
```dart
  Future<bool> createClass({
    required String name,
    required String description,
    required int gradeLevel,
    String? jurusanId,               // ← baru
  }) async {
    debugPrint('=== [ClassManagement] createClass() dipanggil ===');
    try {
      await AdminClassService.createClass(
        name: name,
        gradeLevel: gradeLevel,
        description: description.isEmpty ? null : description,
        jurusanId: jurusanId,        // ← baru
      );
      // ...rest unchanged
    }
  }

  Future<bool> updateClass({
    required String classId,
    required String name,
    required String description,
    required int gradeLevel,
    String? jurusanId,               // ← baru
  }) async {
    debugPrint('=== [ClassManagement] updateClass() dipanggil ===');
    try {
      await AdminClassService.updateClass(
        classId: classId,
        name: name,
        gradeLevel: gradeLevel,
        description: description.isEmpty ? null : description,
        jurusanId: jurusanId,        // ← baru
      );
      // ...rest unchanged
    }
  }
```

- [ ] **Step 3: Verifikasi kompilasi**

```bash
flutter analyze lib/screens/admin/class_management/class_management_notifier.dart
```
Expected: No errors.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/admin/class_management/class_management_notifier.dart
git commit -m "feat: add allJurusan to ClassManagementState + jurusanId params to createClass/updateClass"
```

---

### Task 8: Update Class Dialogs + Class List — jurusan UI

**Files:**
- Modify: `lib/screens/admin/class_management/sections/class_list/add_class_dialog.dart`
- Modify: `lib/screens/admin/class_management/sections/class_list/edit_class_dialog.dart`
- Modify: `lib/screens/admin/class_management/sections/class_list/class_list_section.dart` (atau file yang menampilkan list item kelas)

- [ ] **Step 1: Baca files yang akan diubah**

Baca ketiga file tersebut.

- [ ] **Step 2: Update AddClassDialog — tambah jurusan dropdown**

Tambah state `String? _selectedJurusanId` dan dropdown di dalam form. Tambah di `_AddClassDialogState`:

```dart
String? _selectedJurusanId;
```

Di dalam `_submit()`, tambah `jurusanId: _selectedJurusanId` ke pemanggilan `createClass`:
```dart
final success = await ref.read(classManagementProvider.notifier).createClass(
  name: _nameController.text.trim(),
  description: _descriptionController.text.trim(),
  gradeLevel: gradeLevel,
  jurusanId: _selectedJurusanId,   // ← baru
);
```

Di dalam `build()`, setelah field `grade_level`, tambah jurusan dropdown + preview chip:
```dart
const SizedBox(height: 16),
Consumer(
  builder: (context, ref, _) {
    final jurusanList =
        ref.watch(classManagementProvider).allJurusan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String?>(
          value: _selectedJurusanId,
          decoration: const InputDecoration(
            labelText: 'Jurusan',
            border: OutlineInputBorder(),
          ),
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('-- Tanpa Jurusan --'),
            ),
            ...jurusanList.map(
              (j) => DropdownMenuItem<String?>(
                value: j['id'] as String,
                child: Text(j['name'] as String),
              ),
            ),
          ],
          onChanged: (v) => setState(() => _selectedJurusanId = v),
        ),
        // Preview mapel paket (read-only)
        if (_selectedJurusanId != null) ...[
          const SizedBox(height: 8),
          _buildSubjectPreview(jurusanList, _selectedJurusanId!),
        ],
      ],
    );
  },
),
```

Tambah helper method di `_AddClassDialogState`:
```dart
Widget _buildSubjectPreview(
    List<Map<String, dynamic>> jurusanList, String jurusanId) {
  final jurusan =
      jurusanList.firstWhere((j) => j['id'] == jurusanId, orElse: () => {});
  final rawSubjects = jurusan['jurusan_subjects'] as List? ?? [];
  final subjects = rawSubjects
      .map((js) => js['subjects']?['name'] as String?)
      .whereType<String>()
      .toList();
  if (subjects.isEmpty) return const SizedBox.shrink();
  return Wrap(
    spacing: 4,
    runSpacing: 4,
    children: subjects
        .map((name) => Chip(
              label: Text(name, style: const TextStyle(fontSize: 11)),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ))
        .toList(),
  );
}
```

- [ ] **Step 3: Update EditClassDialog — tambah jurusan dropdown**

Sama seperti AddClassDialog, dengan perbedaan:
- Pre-fill `_selectedJurusanId` dari `widget.cls['jurusan_id']`
- Pass `jurusanId: _selectedJurusanId` ke `updateClass()`

Di `initState()`:
```dart
_selectedJurusanId = widget.cls['jurusan_id'] as String?;
```

Di `_submit()`:
```dart
final success = await ref.read(classManagementProvider.notifier).updateClass(
  classId: widget.cls['id'],
  name: _nameController.text.trim(),
  description: _descriptionController.text.trim(),
  gradeLevel: gradeLevel,
  jurusanId: _selectedJurusanId,   // ← baru
);
```

Tambah dropdown yang sama persis dengan AddClassDialog (copy `Consumer` block dan `_buildSubjectPreview` helper).

- [ ] **Step 4: Update class list — tambah chip jurusan**

Baca file class_list_section.dart (atau file yang menampilkan item kelas). Cari tempat di mana nama kelas ditampilkan. Tambah chip jurusan di bawah nama kelas:

```dart
// Di item list kelas, setelah Text(cls['name']), tambah:
if (cls['jurusan'] != null)
  Chip(
    label: Text(cls['jurusan']['name'] as String),
    visualDensity: VisualDensity.compact,
    padding: EdgeInsets.zero,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
  )
else
  Text('—', style: Theme.of(context).textTheme.bodySmall),
```

- [ ] **Step 5: Verifikasi kompilasi**

```bash
flutter analyze lib/screens/admin/class_management/
```
Expected: No errors.

- [ ] **Step 6: Commit**

```bash
git add lib/screens/admin/class_management/sections/class_list/
git commit -m "feat: add jurusan dropdown + preview chips to class dialogs + jurusan chip in list"
```

---

### Task 9: Routes + Navigation (Jurusan)

**Files:**
- Modify: `lib/app_router.dart`
- Modify: `lib/widgets/app_sidebar.dart`

- [ ] **Step 1: Baca files**

Baca `lib/app_router.dart` dan `lib/widgets/app_sidebar.dart`.

- [ ] **Step 2: Tambah route `/admin/jurusan` ke app_router.dart**

Tambah import di bagian atas:
```dart
import 'screens/admin/jurusan_management/jurusan_management_screen.dart';
```

Di dalam admin routes section (cari `path: 'classes'` sebagai anchor), tambah route baru setelahnya:
```dart
GoRoute(
  path: 'jurusan',
  name: 'admin_jurusan',
  builder: (context, state) => const JurusanManagementScreen(),
),
```

- [ ] **Step 3: Tambah item Jurusan ke app_sidebar.dart**

Di `case UserRole.admin:` di dalam `_buildMenuItems()`, tambah setelah item `Classes`:
```dart
_SidebarMenuItem(
  icon: Icons.category_outlined,
  label: 'Jurusan',
  route: '/admin/jurusan',
),
```

- [ ] **Step 4: Verifikasi kompilasi**

```bash
flutter analyze lib/app_router.dart lib/widgets/app_sidebar.dart
```
Expected: No errors.

- [ ] **Step 5: Commit**

```bash
git add lib/app_router.dart lib/widgets/app_sidebar.dart
git commit -m "feat: add /admin/jurusan route + Jurusan item to admin sidebar"
```

---

### Task 10: Full Flutter Analyze

- [ ] **Step 1: Run full analyze**

```bash
flutter analyze lib/
```
Expected: No errors, no warnings (kecuali existing ones yang tidak terkait).

- [ ] **Step 2: Test manual (smoke test)**

Jalankan app, navigasi ke `/admin/jurusan`. Verifikasi:
- Screen tampil kosong dengan pesan "Belum ada jurusan"
- FAB/tombol Tambah Jurusan bisa dibuka
- Dialog tambah dengan multi-select subjects berfungsi
- Jurusan tersimpan dan muncul di list dengan chips mapel
- Edit jurusan: data pre-filled, bisa ubah subjects
- Hapus jurusan: warning dialog muncul
- Navigasi ke Kelas, buka dialog Edit Kelas: dropdown Jurusan muncul
- Pilih jurusan → chips preview mapel muncul di bawah dropdown
- Simpan → kelas tersimpan dengan jurusan_id
- List kelas menampilkan chip jurusan di tiap card

- [ ] **Step 3: Commit final**

```bash
git add .
git commit -m "feat: complete Jurusan + Paket Mapel subsystem"
```
