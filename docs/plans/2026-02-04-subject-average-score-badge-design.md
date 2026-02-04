# Menampilkan Nilai Rata-rata per Mata Pelajaran - Design Document

**Date:** 2026-02-04
**Status:** Design Complete
**Priority:** Medium

## Overview

Menambahkan badge nilai rata-rata pada setiap kartu mata pelajaran di halaman `StudentCourseScreen`. Badge menampilkan nilai dengan kode warna (hijau/kuning/merah) dan menangani edge case untuk subject yang belum ada ujian atau ujian yang dilewatkan.

## Problem Statement

Saat ini halaman Mata Pelajaran (`lib/screens/student/student_course_screen.dart`) hanya menampilkan icon panah di sebelah kanan setiap kartu mata pelajaran. Siswa tidak dapat melihat performa akademik mereka secara cepat untuk setiap mata pelajaran tanpa membuka detail mata pelajaran tersebut.

## Solution

Menambahkan badge nilai berbentuk rounded rectangle (chip/pill) yang menampilkan:
- Nilai rata-rata jika sudah ada ujian yang dikerjakan
- Warna sesuai nilai: hijau (≥80), kuning (75-79), merah (<75)
- "-" (abu-abu) jika belum ada ujian tersedia
- "0" (merah) jika melewatkan semua ujian yang tersedia

## Architecture

### Database Layer

**1. RPC Function `get_subject_progress_summary(p_student_id UUID)`**

Mengembalikan statistik nilai per subject untuk student tertentu:

```sql
CREATE OR REPLACE FUNCTION get_subject_progress_summary(p_student_id UUID)
RETURNS TABLE (
  subject_id UUID,
  subject_name TEXT,
  subject_icon TEXT,
  exams_available BIGINT,
  exams_taken BIGINT,
  average_score NUMERIC,
  missed_exams BIGINT,
  status TEXT
) AS $$
BEGIN
  RETURN QUERY
  SELECT
    sub.id AS subject_id,
    sub.name AS subject_name,
    sub.icon AS subject_icon,
    COUNT(DISTINCT e.id) AS exams_available,
    COUNT(DISTINCT sr.exam_id) AS exams_taken,
    ROUND(AVG(sr.percentage)::numeric, 2) AS average_score,
    COUNT(DISTINCT CASE
      WHEN e.end_time < NOW()
        AND e.status IN ('Active', 'Inactive')
        AND sr.exam_id IS NULL
      THEN e.id
    END) AS missed_exams,
    CASE
      WHEN COUNT(DISTINCT sr.exam_id) > 0 THEN 'has_score'
      WHEN COUNT(DISTINCT CASE
        WHEN e.end_time < NOW() AND sr.exam_id IS NULL
        THEN e.id
      END) > 0 THEN 'all_missed'
      ELSE 'not_started'
    END AS status
  FROM subjects sub
  LEFT JOIN exams e ON e.subject_id = sub.id
  LEFT JOIN student_results sr ON sr.exam_id = e.exam_id AND sr.student_id = p_student_id
  WHERE sub.id IN (
    SELECT DISTINCT subject_id FROM exams e
    JOIN teacher_courses tc ON e.class_id = tc.class_id
    WHERE tc.teacher_id IS NOT NULL
  )
  GROUP BY sub.id, sub.name, sub.icon;
END;
$$ LANGUAGE plpgsql;
```

**Kolom yang dikembalikan:**
- `subject_id`: ID mata pelajaran
- `subject_name`: Nama mata pelajaran
- `subject_icon`: Nama icon untuk UI
- `exams_available`: Jumlah ujian yang tersedia
- `exams_taken`: Jumlah ujian yang sudah dikerjakan
- `average_score`: Rata-rata nilai (NULL jika belum ada)
- `missed_exams`: Jumlah ujian yang dilewatkan
- `status`: 'has_score' | 'all_missed' | 'not_started'

### Service Layer

**Method baru di `ExamService`:**

```dart
static Future<List<Map<String, dynamic>>> getSubjectProgressSummary() async {
  try {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final response = await _supabase.rpc('get_subject_progress_summary',
      params: {'p_student_id': user.id}
    );

    return List<Map<String, dynamic>>.from(response);
  } catch (e) {
    debugPrint('❌ Error getting subject progress: $e');
    return [];
  }
}
```

### UI Layer

**Widget `_ScoreBadge` (baru):**

```dart
class _ScoreBadge extends StatelessWidget {
  final String? score;
  final String status;

  const _ScoreBadge({
    required this.status,
    this.score,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Color backgroundColor;
    Color textColor;
    String displayText;

    if (status == 'not_started') {
      backgroundColor = Colors.grey.shade300;
      textColor = Colors.grey.shade700;
      displayText = '-';
    } else if (status == 'all_missed') {
      backgroundColor = Colors.red.shade400;
      textColor = Colors.white;
      displayText = '0';
    } else if (status == 'has_score' && score != null) {
      final scoreValue = double.tryParse(score!);
      if (scoreValue == null || scoreValue.isNaN) {
        backgroundColor = Colors.grey.shade300;
        textColor = Colors.grey.shade700;
        displayText = '-';
      } else if (scoreValue >= 80) {
        backgroundColor = Colors.green.shade400;
        textColor = Colors.white;
        displayText = score!;
      } else if (scoreValue >= 75) {
        backgroundColor = Colors.amber.shade400;
        textColor = Colors.white;
        displayText = score!;
      } else {
        backgroundColor = Colors.red.shade400;
        textColor = Colors.white;
        displayText = score!;
      }
    } else {
      backgroundColor = Colors.grey.shade300;
      textColor = Colors.grey.shade700;
      displayText = '-';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        displayText,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
```

**Modifikasi `StudentCourseScreen`:**

1. Tambah state untuk progress data:
```dart
class _StudentCourseScreenState extends ConsumerState<StudentCourseScreen> {
  List<Map<String, dynamic>> _subjects = [];
  Map<String, Map<String, dynamic>> _subjectProgress = {};
  bool _isLoading = true;
  String? _errorMessage;
```

2. Update `_loadSubjects()`:
```dart
Future<void> _loadSubjects() async {
  setState(() {
    _isLoading = true;
    _errorMessage = null;
  });

  try {
    debugPrint('📚 [COURSES] Loading subjects...');

    // Load subjects dan progress secara parallel
    final results = await Future.wait([
      ExamService.getSubjects(),
      ExamService.getSubjectProgressSummary(),
    ]);

    final subjects = results[0] as List<Map<String, dynamic>>;
    final progressList = results[1] as List<Map<String, dynamic>>;

    // Convert progress list ke Map untuk easy lookup
    final progressMap = <String, Map<String, dynamic>>{};
    for (var progress in progressList) {
      progressMap[progress['subject_id']] = progress;
    }

    debugPrint('✅ [COURSES] Loaded ${subjects.length} subjects');
    debugPrint('✅ [COURSES] Loaded ${progressList.length} progress data');

    if (mounted) {
      setState(() {
        _subjects = subjects;
        _subjectProgress = progressMap;
        _isLoading = false;
      });
    }
  } catch (e) {
    debugPrint('❌ [COURSES] Error: $e');
    if (mounted) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }
}
```

3. Update `_buildSubjectCard()` - ganti arrow icon dengan score badge:
```dart
// GANTI bagian akhir Row children:
//        ],
//      ),
//      // Arrow icon - HAPUS
//      Icon(
//        Icons.arrow_forward_ios,
//        size: 16,
//        color: Theme.of(context).colorScheme.onSurfaceVariant,
//      ),
//    ],

// MENJADI:
        ],
      ),
      // Score badge - TAMBAH
      _ScoreBadge(
        score: progress?['average_score']?.toString(),
        status: progress?['status'] ?? 'not_started',
      ),
    ],
```

## Scenarios & Behavior

### Skenario 1: Belum Ada Ujian Tersedia
- **Kondisi**: Guru belum membuat satupun ujian untuk mata pelajaran
- **Tampilan**: Badge abu-abu dengan teks "-"
- **Warna**: Background abu-abu, text hitam

### Skenario 2: Ujian Tersedia, Belum Dikerjakan
- **Kondisi**: Ada ujian, tapi siswa belum mengerjakan SATU PUN
- **Sub-skenario 2a**: Deadline belum lewat
  - **Tampilan**: Badge abu-abu dengan teks "-"
- **Sub-skenario 2b**: Deadline sudah lewat (melewatkan semua)
  - **Tampilan**: Badge merah dengan teks "0"

### Skenario 3: Sudah Mengerjakan Minimal 1 Ujian
- **Kondisi**: Siswa sudah mengerjakan minimal 1 ujian
- **Perhitungan**: Rata-rata dihitung DARI YANG DIKERJAKAN saja (abaikan yang dilewatkan)
- **Tampilan**:
  - Nilai ≥ 80: Badge hijau dengan angka
  - Nilai 75-79: Badge kuning dengan angka
  - Nilai < 75: Badge merah dengan angka

## Data Flow

```
User buka StudentCourseScreen
        ↓
_loadSubjects() dipanggil
        ↓
Future.wait([
  ExamService.getSubjects(),           → Ambil daftar mata pelajaran
  ExamService.getSubjectProgressSummary() → Ambil progress per subject
])
        ↓
_subjectProgress map populated (subject_id → progress data)
        ↓
_buildSubjectCard() untuk setiap subject
        ↓
Score badge ditampilkan dengan:
- Nilai rata-rata (jika ada)
- Warna sesuai nilai
- Fallback untuk edge cases
```

## Error Handling

### Database Errors
- Function gagal di Supabase → Tampilkan error state di UI
- Timeout → Tampilkan pesan error dengan opsi retry

### Null Safety
- `progress` bisa null → Gunakan default status 'not_started'
- `score` bisa null → Tampilkan "-"
- Parsing score gagal → Tampilkan "-"

### Edge Cases
- Student tidak punya mata pelajaran sama sekali → Tampilkan empty state
- Progress data tidak tersinkron dengan subjects → Gunakan safe navigation (`??.`)

## Testing

### Unit Tests
- [ ] Test `_ScoreBadge` untuk semua status
- [ ] Test `_ScoreBadge` untuk semua range nilai
- [ ] Test null safety untuk score dan progress

### Integration Tests
- [ ] Test `get_subject_progress_summary()` dengan berbagai student
- [ ] Test dengan student yang punya nilai
- [ ] Test dengan student yang belum punya nilai
- [ ] Test dengan student yang melewatkan ujian

### Manual Testing
- [ ] Login sebagai student
- [ ] Buka halaman Mata Pelajaran
- [ ] Verifikasi badge muncul
- [ ] Verifikasi warna sesuai
- [ ] Verifikasi angka sesuai

## Deployment Steps

1. **Database Layer**
   - Buka Supabase SQL Editor
   - Jalankan query untuk membuat function `get_subject_progress_summary()`
   - Test function dengan student_id yang sudah ada

2. **Service Layer**
   - Update `lib/services/exam_service.dart`
   - Tambah method `getSubjectProgressSummary()`
   - Verify tidak ada compile errors

3. **UI Layer**
   - Update `lib/screens/student/student_course_screen.dart`
   - Tambah widget `_ScoreBadge`
   - Modifikasi `_loadSubjects()` dan `_buildSubjectCard()`
   - Test di development environment

4. **Testing**
   - Jalankan Flutter app
   - Login sebagai student dengan berbagai skenario nilai
   - Verifikasi tampilan badge

5. **Production Deployment**
   - Build untuk release
   - Deploy ke store/play store
   - Monitor untuk error

## Rollback Plan

Jika ada masalah setelah deployment:

1. Hapus widget `_ScoreBadge`
2. Kembalikan `_loadSubjects()` ke original (tanpa Future.wait)
3. Kembalikan `_buildSubjectCard()` ke original (pakai arrow icon)
4. Drop function `get_subject_progress_summary()` di Supabase

## Success Criteria

- [ ] Badge nilai muncul di sebelah kanan setiap kartu mata pelajaran
- [ ] Warna badge sesuai dengan nilai (hijau/kuning/merah/abu-abu)
- [ ] Siswa tanpa nilai menampilkan "-" abu-abu
- [ ] Siswa yang melewatkan semua ujian menampilkan "0" merah
- [ ] Siswa dengan nilai ≥80 menampilkan badge hijau
- [ ] Siswa dengan nilai 75-79 menampilkan badge kuning
- [ ] Siswa dengan nilai <75 menampilkan badge merah
- [ ] Performance tidak berkurang (<1 detik loading time)
- [ ] Tidak ada error saat loading data

## Related Files

- `lib/screens/student/student_course_screen.dart` - UI yang akan dimodifikasi
- `lib/services/exam_service.dart` - Service layer, tambah method baru
- `docs/supabase_setup.sql` - Database schema reference
- Existing view `student_progress` - Reference untuk struktur data yang mirip

## Notes

- Logic perhitungan rata-rata ada di database (lebih efisien)
- Flutter hanya bertugas menampilkan data
- Menggunakan `Future.wait()` untuk parallel load (lebih cepat)
- Memisahkan logic menjadi 3 status memudahkan debugging
- Warna menggunakan material design colors (consisten dengan theme)

## Future Enhancements

- [ ] Tambah tap pada badge untuk melihat detail nilai
- [ ] Tambah chart progress per subject
- [ ] Tambah peringkat/ranking di kelas untuk setiap subject
- [ ] Export nilai per subject ke PDF
- [ ] Tambah animasi saat badge muncul
