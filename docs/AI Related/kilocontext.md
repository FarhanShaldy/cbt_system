# CBT System - Konteks Project

## Project Overview

**CBT System** adalah aplikasi Computer-Based Test (CBT) berbasis Flutter untuk institusi pendidikan. Project ini dikembangkan untuk tujuan akademis (skripsi).

### Technology Stack
- **Frontend**: Flutter (Dart) - Cross-platform mobile dan web
- **Backend**: Supabase (PostgreSQL, Authentication, Realtime)
- **Push Notifications**: Firebase Cloud Messaging (FCM)
- **State Management**: Riverpod / Provider
- **Navigation**: Go Router
- **Design**: Minimalist blue theme dengan dark mode support

### User Roles
1. **Student** - Mengikuti ujian, melihat hasil, menjelajahi mata pelajaran
2. **Teacher** - Membuat/memantau ujian, mengelola soal, melihat hasil
3. **Admin** - Pengelolaan sistem penuh (users, classes, exams, settings)

---

## Key Features

### Student Features
- Interface ujian dengan timer dan navigasi soal
- Support untuk soal MultipleChoice dan Essay
- Score badge dengan color coding (green >=80, amber >=75, red <75)
- Browsing mata pelajaran dengan progress tracking
- Review jawaban setelah submit
- Real-time CBT security monitoring

### Teacher Features
- Pembuatan dan editing ujian dengan tipe: MultipleChoice, Essay, atau Campuran (mixed)
- Real-time exam monitoring
- Question bank management
- Student results analytics
- Separate question management untuk MC dan Essay

### Admin Features
- User management (students, teachers, admins)
- Class management
- System settings (TA/Tahun Ajaran configuration)
- Full exam oversight

---

## Recent Progress (2026-02-20)

### Bug Fixes

1. **Duplicate weight input in edit screen**
   - Location: `lib/screens/teacher/exam_edit_screen.dart` dan `lib/screens/admin/admin_exam_edit_screen.dart`
   - Issue: Ada 2 tempat input bobot - di section soal dan di Pengaturan
   - Fix: Hapus input bobot duplikat di Pengaturan (bawah "Tampilkan Hasil Langsung")

2. **mc_weight not loaded from database**
   - Location: Query di exam edit screens
   - Issue: Kolom `mc_weight` tidak ada dalam SELECT query
   - Fix: Tambah `mc_weight` ke dalam SELECT query

### Features

1. **Exam Weight Feature** - Pembobotan ujian untuk soal Campuran (MC + Essay)
   - Bobot MC dan Essay dapat diatur saat buat/edit ujian
   - Auto-calculated: MC saja = 100%, Essay saja = 0%
   - Formula: `(correct_mc/total_mc * mc_weight) + (correct_essay/total_essay * (100 - mc_weight))`

### Expected Scores (Bobot MC 62%, Essay 38%)

| Benar MC | Benar Essay | Nilai |
|----------|-------------|-------|
| 4 | 3 | 100% |
| 4 | 2 | 87.33% |
| 4 | 1 | 74.67% |
| 4 | 0 | 62% |
| 3 | 3 | 76% |
| 3 | 2 | 63.33% |
| 3 | 1 | 50.67% |
| 3 | 0 | 38% |

---

## Recent Progress (2026-02-19)

### Bug Fixes

1. **Edit Essay Question loads wrong data**
   - Location: `lib/screens/teacher/exam_edit_screen.dart`
   - Issue: Using `_questions[index]` getter which combines MC + Essay lists
   - Fix: Changed to `_mcQuestions[index]` and `_essayQuestions[index]` directly

2. **question_number conflict when adding new MC question**
   - Location: `lib/screens/teacher/exam_edit_screen.dart`
   - Issue: MC questions started from 1, conflicting with existing Essay question_numbers
   - Fix: Calculate `existingMaxNumber` from database before assigning new question_numbers

3. **New question not showing in UI after adding**
   - Location: `lib/screens/teacher/exam_edit_screen.dart`
   - Issue: Using `setState()` from StatefulBuilder instead of `this.setState()`
   - Fix: Changed to `this.setState()` to update parent widget state

4. **Edit question changes not saved to DB**
   - Location: `lib/screens/teacher/exam_edit_screen.dart`
   - Issue: Options/keywords not updated when editing existing questions
   - Fix: Delete old options and re-insert updated ones during UPDATE

5. **JSON parsing error when finishing exam**
   - Location: Database function `calculate_keyword_match`
   - Issue: `option_text::jsonb` fails when option_text is plain text (not JSON)
   - Fix: Created `docs/sql/fix_json_parsing_error.sql` with safe JSON validation using `jsonb_valid()`

### UI Enhancements

1. **Separate MC and Essay sections in exam_detail_screen.dart**
   - Added separate lists: `_mcQuestions` and `_essayQuestions`
   - Questions separated by type on load
   - Two container sections: "Soal Pilihan Ganda" and "Soal Essay"

2. **Expandable/Collapsible sections**
   - Added `_mcSectionExpanded` and `_essaySectionExpanded` state variables
   - Implemented AnimatedCrossFade for smooth expand/collapse animation
   - Users can click section headers to show/hide questions

---

## Project Structure

```
lib/
├── app_router.dart         # Role-based routing dengan GoRouter
├── main.dart               # Entry point app dengan Firebase/Supabase init
├── providers/              # Riverpod/Provider state management
│   ├── auth_provider.dart
│   ├── admin_provider.dart
│   └── notification_provider.dart                # UI screens
├── screens/ berdasarkan role
│   ├── auth/              # Login, Register
│   ├── student/           # Student dashboard, exams, courses, results
│   ├── teacher/           # Teacher dashboard, exam management
│   ├── admin/             # Admin dashboard, user/class management
│   └── profile/           # Profile screen
├── services/              # Business logic
│   ├── auth_service.dart  # Supabase auth
│   ├── exam_service.dart  # Exam operations
│   ├── admin_service.dart # Admin operations
│   └── fcm_service.dart   # Firebase messaging
├── theme/                 # App theming (light/dark)
├── widgets/               # Reusable components
└── utils/                 # Utilities (icon mapping)
```

---

## Database Tables

- `users` - Authentication dan user profiles
- `students` - Student-class mappings
- `teachers` - Teacher records
- `subjects` - Subjects/courses
- `classes` - Class definitions
- `exams` - Exam definitions (supports multiple_choice, essay, campuran)
- `questions` - Exam questions (question_type: 'MultipleChoice' or 'Essay')
- `options` - Answer options (for MC) / Keywords (for Essay)
- `student_exam_sessions` - Active exam sessions
- `student_answers` - Student responses (selected_option_id for MC, answer_text for Essay)
- `student_results` - Final scores

### Key Database Functions

- `calculate_exam_score(p_student_id, p_exam_id)` - Calculates score including MC and Essay
- `calculate_keyword_match(p_question_id, p_student_id, p_student_answer)` - Keyword matching for Essay
- `auto_store_exam_results(p_student_id, p_exam_id)` - Stores exam results

---

## Keamanan

Project ini menggunakan Row Level Security (RLS) untuk database-level access control dan mencakup Firebase App Distribution untuk kemudahan testing deployment.

### Catatan Keamanan (Dari README)
- Repository adalah private untuk evaluasi akademis
- Data di database adalah dummy/test data
- Credentials di-hardcode dalam source code (hanya untuk tujuan akademis)
- Untuk production deployment, perlu implementasi environment variables

---

## File Penting

- `lib/services/auth_service.dart` - Supabase initialization dan authentication
- `lib/app_router.dart` - Routing dengan role-based access control
- `lib/providers/auth_provider.dart` - State management untuk authentication
- `lib/services/exam_service.dart` - Operasi terkait ujian
- `lib/theme/app_theme.dart` - Definisi tema (light/dark mode)
- `docs/sql/fix_json_parsing_error.sql` - SQL fix for JSON parsing error
- `docs/sql/essay_feature_migration.sql` - Essay feature implementation
- `docs\supabase_setup.sql` - Database schema

- `docs\AI Related\AI_CONTEXT.md` - AI_CONTEXT

---

## Versi
- Flutter SDK: ^3.9.2
- App Version: 1.11.0+alpha
- Supabase Flutter: ^2.3.4
- Firebase: ^3.0.0 (core), ^15.0.0 (messaging)
