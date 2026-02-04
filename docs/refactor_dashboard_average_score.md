# 🔄 REFACTOR ANALYSIS: Dashboard Average Score Calculation

## 🔍 Current Implementation (FLAWED)

**Lokasi:** `lib/screens/student/student_dashboard_screen.dart:891-900`

```dart
String _calculateAverageScore() {
  if (_recentResults.isEmpty) return '0';

  double total = 0;
  for (final result in _recentResults) {
    total += (result['percentage'] ?? 0).toDouble();
  }

  return (total / _recentResults.length).toStringAsFixed(1);
}
```

### ❌ **Masalah:**

1. **Sama dengan FLAW di Database!**
   - Menghitung rata-rata HANYA dari ujian yang **DITUGASKAN/DIKERJAKAN**
   - Tidak memperhitungkan ujian yang tidak dikerjakan sebagai 0
   - Tidak sinkron dengan view `student_progress` yang sudah diperbaiki

2. **Kurang Efisien:**
   - Harus menghitung manual di client-side (Flutter)
   - Memproses semua `student_results` setiap kali dashboard load
   - Berat jika data banyak

3. **Inconsistent dengan Database:**
   - Database view: `average_score = 41.67%` (termasuk 0)
   - Dashboard: `average_score = 83.34%` (hanya yang dikerjakan)
   - **Student bingung melihat nilai berbeda!**

---

## ✅ Solution: Use `student_progress` View

### **Keuntungan:**

1. ✅ **Single Source of Truth**
   - Rata-rata dihitung di database (view `student_progress`)
   - Dashboard hanya menampilkan, tidak hitung manual
   - Konsisten di seluruh aplikasi

2. ✅ **Lebih Efisien**
   - Tidak perlu loop dan hitung manual
   - Satu query ke view `student_progress`
   - Lebih cepat

3. ✅ **Sudah Termasuk Ujian Tidak Dikerjakan**
   - Logic perhitungan sudah diperbaiki di database
   - Otomatis sinkron dengan perubahan database

---

## 🔧 Implementasi Proposal

### **Step 1: Update ExamService**

Tambahkan method baru di `lib/services/exam_service.dart`:

```dart
// Get student progress from view
static Future<Map<String, dynamic>?> getStudentProgress() async {
  try {
    final userId = AuthService.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final response = await _supabase
        .from('student_progress')
        .select()
        .eq('student_id', userId)
        .maybeSingle();

    return response;
  } catch (e) {
    debugPrint('Error getting student progress: $e');
    return null;
  }
}
```

### **Step 2: Update StudentDashboardScreen**

**Ganti logic lama:**

```dart
// ❌ LAMA: Hitung manual di client
String _calculateAverageScore() {
  if (_recentResults.isEmpty) return '0';

  double total = 0;
  for (final result in _recentResults) {
    total += (result['percentage'] ?? 0).toDouble();
  }

  return (total / _recentResults.length).toStringAsFixed(1);
}
```

**Dengan yang baru:**

```dart
// ✅ BARU: Ambil dari view student_progress
Map<String, dynamic>? _studentProgress; // Tambah state

Future<void> _loadDashboardData() async {
  setState(() {
    _isLoading = true;
    _errorMessage = null;
  });

  try {
    final availableExams = await ExamService.getAvailableExams();
    final recentResults = await ExamService.getStudentResults();
    final classInfo = await AuthService.getStudentClass();
    final studentProgress = await ExamService.getStudentProgress(); // ✅ New

    setState(() {
      _availableExams = availableExams.where((exam) {
        final status = exam['status']?.toString().toLowerCase();
        return status == 'scheduled' || status == 'active';
      }).toList();

      _recentResults = recentResults;
      _studentClass = classInfo;
      _studentProgress = studentProgress; // ✅ Store progress
      _isLoading = false;
    });
  } catch (e) {
    setState(() {
      _errorMessage = e.toString();
      _isLoading = false;
    });
  }
}

// ❌ HAPUS: Method _calculateAverageScore() tidak diperlukan lagi

// ✅ GUNAKAN: Langsung dari _studentProgress
Widget _buildQuickStats() {
  // ... kode lain ...

  return Column(
    children: [
      Text('Statistik Cepat'),
      // ... stat cards ...

      // ✅ BARU: Average dari student_progress view
      Expanded(
        child: _buildStatCard(
          'Rata-rata Nilai',
          _studentProgress?['average_score']?.toString() ?? '0', // ✅ From DB
          Icons.assessment_outlined,
          Theme.of(context).colorScheme.onSurface,
        ),
      ),
    ],
  );
}
```

---

## 📊 Perbandingan: Lama vs Baru

### **Scenario: siswa2 (Kelas 10 A)**

**Data:**
- Mengerjakan: 2 dari 4 ujian
- Scores: 66.67%, 100%
- Tidak dikerjakan: 2 ujian = 0%

**Code Lama:**
```dart
// RecentResults = [66.67, 100] (hanya yang dikerjakan)
Average = (66.67 + 100) / 2 = 83.34% ❌
```

**Code Baru:**
```dart
// student_progress['average_score'] dari database
Average = 41.67% ✅ (sudah termasuk 0)
```

---

## 🎯 Additional Benefits

### **1. Bisa Tambah Info Lainnya:**

Dari view `student_progress`, kita bisa dapat:
- `total_exams_in_class` - Total ujian di kelas
- `exams_taken` - Jumlah ujian dikerjakan
- `exams_passed` - Jumlah ujian lulus
- `average_score` - Rata-rata (sudah fix)
- `last_exam_date` - Tanggal ujian terakhir

**Bisa ditambah ke dashboard:**

```dart
// Card tambahan
_buildStatCard(
  'Kelengkapan Ujian',
  '${_studentProgress?['exams_taken']}/${_studentProgress?['total_exams_in_class']}',
  Icons.assignment_turned_in,
  AppTheme.primaryBlue,
),
```

### **2. Performance Improvement:**

**Before:**
- Load semua `student_results`
- Loop hitung manual di client
- Berat jika ada banyak history

**After:**
- Satu query ke view `student_progress`
- Database sudah hitung semua
- Lebih cepat dan efisien

---

## ✅ Checklist Refactor

- [ ] Tambah method `getStudentProgress()` di `ExamService`
- [ ] Tambah state `_studentProgress` di `StudentDashboardScreen`
- [ ] Load data progress di `_loadDashboardData()`
- [ ] Hapus method `_calculateAverageScore()`
- [ ] Update `_buildQuickStats()` gunakan `_studentProgress['average_score']`
- [ ] Test di emulator/device
- [ ] Verify nilai sama dengan database

---

## 🚀 Implementation Priority

**Priority: MEDIUM**

**Alasan:**
- Bug fixed di database, tapi Flutter app masih menggunakan logic lama
- Inconsistent data antara dashboard dan database
- Perbaikan performance dan maintainability

---

**Dokumentasi:** 4 Februari 2026
**Status:** Identified, awaiting implementation
**Author:** Claude Code Analysis
