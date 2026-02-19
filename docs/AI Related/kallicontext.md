# CBT System - Konteks Project

## Project Overview

**CBT System** adalah aplikasi Computer-Based Test (CBT) berbasis Flutter untuk institusi pendidikan. Project ini dikembangkan untuk tujuan akademis (skripsi).

### Technology Stack
- **Frontend**: Flutter (Dart) - Cross-platform mobile dan web
- **Backend**: Supabase (PostgreSQL, Authentication, Realtime)
- **Push Notifications**: Firebase Cloud Messaging (FCM)
- **State Management**: Riverpod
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
- Score badge dengan color coding (green >=80, amber >=75, red <75)
- Browsing mata pelajaran dengan progress tracking
- Review jawaban setelah submit
- Real-time CBT security monitoring

### Teacher Features
- Pembuatan dan editing ujian
- Real-time exam monitoring
- Question bank management
- Student results analytics

### Admin Features
- User management (students, teachers, admins)
- Class management
- System settings (TA/Tahun Ajaran configuration)
- Full exam oversight

---

## Project Structure

```
lib/
├── app_router.dart         # Role-based routing dengan GoRouter
├── main.dart               # Entry point app dengan Firebase/Supabase init
├── providers/              # Riverpod state management
│   ├── auth_provider.dart
│   ├── admin_provider.dart
│   └── notification_provider.dart
├── screens/                # UI screens berdasarkan role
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
- `exams` - Exam definitions
- `questions` - Exam questions
- `options` - Answer options
- `student_exam_sessions` - Active exam sessions
- `student_answers` - Student responses
- `student_results` - Final scores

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

---

## Versi
- Flutter SDK: ^3.9.2
- App Version: 1.11.0+alpha
- Supabase Flutter: ^2.3.4
- Firebase: ^3.0.0 (core), ^15.0.0 (messaging)
