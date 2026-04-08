# CBT SYSTEM — Ringkasan Konteks untuk Pembuatan Laporan
*(Diperbarui: 2026-03-31 — mencerminkan kondisi project aktual)*

---

## 1. IDENTITAS PROYEK

| Atribut | Keterangan |
|---|---|
| **Nama Proyek** | Computer-Based Test (CBT) System |
| **Jenis** | Skripsi (Tugas Akhir) |
| **Bahasa Antarmuka** | Bahasa Indonesia |
| **Status Repository** | Private |
| **Data** | Dummy/test data untuk demonstrasi |
| **Versi (pubspec)** | 1.11.0+alpha |
| **Status Penyelesaian** | ~99% — Production Ready (Konteks Akademik) |
| **Update Terakhir** | Maret 2026 (refactor besar semua screen) |

---

## 2. DESKRIPSI SINGKAT

Sistem CBT berbasis **Flutter** dan **Supabase** untuk institusi pendidikan. Mendukung tiga peran pengguna — **Siswa**, **Guru**, dan **Admin** — dengan antarmuka dan hak akses masing-masing untuk membuat, mengelola, dan mengerjakan ujian secara digital.

**Filosofi Desain**: Minimalis, bersih, warna biru dominan (#0077B6), legibilitas tinggi, mendukung Light & Dark mode otomatis mengikuti sistem.

**Platform Target**:
- **Android (Mobile)** — untuk siswa mengerjakan ujian
- **Web (Browser)** — untuk guru dan admin mengelola ujian

---

## 3. TEKNOLOGI YANG DIGUNAKAN

### Frontend
| Teknologi | Versi | Fungsi |
|---|---|---|
| Flutter | 3.x | Framework UI cross-platform |
| Dart | 3.x | Bahasa pemrograman |
| Riverpod | 2.4.9 | State management reaktif |
| Go Router | 12.1.3 | Navigasi deklaratif + role-based routing |
| flutter_secure_storage | 9.0.0 | Penyimpanan token terenkripsi (AES) |
| intl | 0.19.0 | Format tanggal Bahasa Indonesia |
| table_calendar | 3.0.9 | Komponen kalender |
| data_table_2 | 2.5.8 | Tabel data yang ditingkatkan |
| file_picker | 8.0.0+1 | Pilih file untuk import soal |
| archive | 3.4.10 | Penanganan file zip/archive |

### Backend
| Teknologi | Keterangan |
|---|---|
| Supabase | Backend-as-a-Service (PostgreSQL 14+) |
| Supabase Auth | Autentikasi + kontrol akses berbasis peran |
| Supabase Realtime | Monitoring ujian secara langsung (live) |
| Supabase Edge Functions | Serverless function berbasis Deno (2 functions aktif) |
| Firebase Cloud Messaging (FCM) | Push notification ke perangkat Android |
| HTTP v1 API | Protokol pengiriman notifikasi FCM terbaru |

### Tema / Desain
| Elemen | Nilai |
|---|---|
| Primary Blue | #0077B6 |
| Accent Yellow | #FFB703 |
| Background | #F8F9FA / #FFFFFF |
| Text/Icon | #023047 |
| Dark Mode | ThemeMode.system (otomatis) |
| Font | Roboto (Material Design) |
| Border Radius | 8.0px |
| Spacing | Kelipatan 8px |

---

## 4. FITUR PER PERAN PENGGUNA

### 4.1 Siswa (Platform: Android)
- Dashboard: statistik cepat, daftar ujian tersedia, hasil terbaru
- Daftar mata pelajaran (courses) dalam tampilan grid
- Daftar ujian dengan filter (mata pelajaran, tipe ujian)
- **Halaman Ujian (ExamScreen)** — `ConsumerStatefulWidget`:
  - Timer real-time dengan kode warna (biru → oranye → merah)
  - Grid navigasi soal antar pertanyaan
  - Auto-save jawaban berkala
  - Dialog: navigasi soal, konfirmasi submit, keyboard shortcuts
  - Monitoring keamanan CBT (deteksi app ke background)
  - Auto-submit jika batas pelanggaran tercapai
- Halaman hasil ujian: skor, statistik, persentase
- Riwayat semua hasil ujian + review jawaban
- Push notification saat ujian baru dibuat guru
- Profil pengguna

### 4.2 Guru (Platform: Web)
- Dashboard: statistik ujian (total, aktif, akan datang, tingkat penyelesaian), aktivitas terbaru
- Daftar ujian dengan filter (kelas, mata pelajaran, tipe, status)
- **Pembuatan Ujian** (Feature Folder + Riverpod):
  - Form multi-section: Info Dasar, Konfigurasi, Jadwal, Pengaturan
  - Manajemen pertanyaan: pilihan ganda & esai
  - Upload soal dari file (`file_upload_section.dart`)
  - Trigger push notification ke siswa saat ujian dibuat
- **Edit Ujian** dengan struktur identik pembuatan
- **Detail Ujian**: info ujian, daftar soal, daftar sesi
- **Real-time Monitoring Sesi Ujian**:
  - Sesi aktif, selesai, semua sesi
  - Card sesi aktif & selesai
  - Dialog akhiri sesi
- **Import Ujian**: import soal dari file eksternal
- Bank soal
- Analisis hasil nilai siswa
- Profil pengguna

### 4.3 Admin (Platform: Web)
- Dashboard sistem: total pengguna, ujian, sesi aktif
- Manajemen pengguna (CRUD): siswa, guru, admin — detail profil, assign role
- Manajemen kelas: buat/edit/hapus, tambah siswa, tugaskan guru
- Manajemen mata pelajaran dan tipe ujian
- **Manajemen ujian** (admin level): lihat, edit semua ujian di sistem
- **Bank soal** (admin level): akses bank soal seluruh sistem
- Audit log aktivitas sistem
- Konfigurasi pengaturan sistem
- Profil pengguna

---

## 5. ARSITEKTUR KODE

### Pola Utama: Feature Folder + Riverpod Notifier
Semua screen utama menggunakan pola:
```
screens/<role>/<fitur>/
├── <fitur>_screen.dart      ← UI (ConsumerStatefulWidget/ConsumerWidget)
├── <fitur>_notifier.dart    ← State & logic (StateNotifier/Notifier)
└── sections/
    ├── <section_a>.dart
    └── <section_b>/
        ├── <sub_widget>.dart
        └── ...
```

### Struktur Lengkap `lib/`
```
lib/
├── main.dart                       # Entry point: Firebase + Supabase + intl init
├── app_router.dart                 # Routing role-based (Go Router, ~35 routes)
├── providers/
│   ├── auth_provider.dart          # State autentikasi global
│   ├── admin_provider.dart         # State admin
│   └── notification_provider.dart  # State notifikasi
├── services/
│   ├── auth_service.dart           # Autentikasi Supabase
│   ├── exam_service.dart           # CRUD ujian + trigger notifikasi
│   ├── admin_service.dart          # Operasi admin
│   ├── fcm_service.dart            # Push notification FCM
│   └── edge_function_service.dart  # HTTP client Edge Functions
├── screens/
│   ├── splash_screen.dart
│   ├── auth/                       # login, register
│   ├── student/
│   │   ├── student_course_screen.dart
│   │   ├── student_subject_detail_screen.dart
│   │   ├── student_results_screen.dart
│   │   ├── student_result_detail_screen.dart
│   │   ├── student_answer_review.dart
│   │   ├── dashboard/              # Feature folder
│   │   ├── exam/                   # Feature folder (exam_screen + exam_notifier)
│   │   ├── exam_list/              # Feature folder
│   │   └── exam_result/            # Feature folder
│   ├── teacher/
│   │   ├── results_screen.dart
│   │   ├── question_bank_screen.dart
│   │   ├── exam_import_screen.dart # Import soal dari file
│   │   ├── dashboard/              # Feature folder
│   │   ├── exams/                  # Feature folder (daftar ujian guru)
│   │   ├── exam_creation/          # Feature folder (buat ujian)
│   │   ├── exam_edit/              # Feature folder (edit ujian)
│   │   ├── exam_detail/            # Feature folder
│   │   └── exam_monitor/           # Feature folder (real-time monitoring)
│   ├── admin/
│   │   ├── admin_dashboard_screen.dart
│   │   ├── admin_exams_screen.dart
│   │   ├── admin_exam_edit_screen.dart
│   │   ├── admin_question_bank.dart
│   │   ├── exam_detail_screen.dart
│   │   ├── user_management_screen.dart
│   │   ├── user_detail_screen.dart
│   │   ├── class_management_screen.dart
│   │   ├── class_detail_screen.dart
│   │   └── admin_screens.dart      # Barrel export
│   └── profile/
│       └── profile_screen.dart
├── theme/
│   └── app_theme.dart              # Light + Dark theme
└── widgets/
    ├── app_notification.dart
    ├── app_notification_overlay.dart
    ├── app_sidebar.dart
    ├── loading_widget.dart
    ├── responsive_layout_wrapper.dart
    ├── admin_bottom_navigation.dart
    └── error_widget.dart
```

---

## 6. ARSITEKTUR DATABASE (Supabase — 14 Tabel)

### Tabel Inti
| Tabel | Keterangan |
|---|---|
| `users` | Akun pengguna: id, email, full_name, role (Student/Teacher/Admin) |
| `user_fcm_tokens` | Token push notification Firebase per pengguna |
| `subjects` | Mata pelajaran/kursus |
| `classes` | Kelas/kelompok siswa |
| `exam_types` | Tipe ujian (UTS, UAS, kuis, dll.) |
| `settings` | Konfigurasi aplikasi |

### Tabel Manajemen Ujian
| Tabel | Keterangan |
|---|---|
| `exams` | Jadwal & konfigurasi ujian (id, title, subject_id, class_id, start_time, end_time, status) |
| `questions` | Soal ujian (id, exam_id, question_number, question_type, points) |
| `options` | Pilihan jawaban pilihan ganda (id, question_id, option_text, is_correct) |

### Tabel Data Siswa
| Tabel | Keterangan |
|---|---|
| `student_exam_sessions` | Sesi ujian (status, is_flagged, flag_count) |
| `student_answers` | Jawaban siswa (unique per student+exam+question) |
| `student_results` | Hasil ujian (score, percentage, completion_time) |

### Tabel Penugasan & Audit
| Tabel | Keterangan |
|---|---|
| `teacher_courses` | Penugasan guru ke kelas+mata pelajaran |
| `students` | Pendaftaran siswa ke kelas |
| `audit_log` | Log aksi keamanan (user_id, action, old/new values, ip) |

### Row Level Security (RLS)
- Semua tabel mengaktifkan RLS
- Siswa hanya bisa akses ujian kelas mereka sendiri
- Guru hanya bisa kelola ujian untuk kelas yang ditugaskan
- Admin memiliki akses penuh via service role

---

## 7. SISTEM PUSH NOTIFICATION (FCM)

### Edge Functions (Supabase Deno)
| Function | Keterangan |
|---|---|
| `on-exam-created` | Kirim notifikasi ke semua siswa kelas saat guru membuat ujian |
| `send-exam-reminders` | Kirim reminder terjadwal sebelum ujian dimulai |
| `_shared/fcm.ts` | Utility bersama untuk generate JWT & panggil FCM API |

### Alur Kerja (on-exam-created)
```
Guru buat ujian → exam_service.dart simpan ke DB
    → EdgeFunctionService.notifyExamCreated() (non-blocking)
    → Edge Function query siswa by class_id
    → Ambil FCM tokens dari user_fcm_tokens
    → Generate OAuth2 JWT (Firebase service account)
    → Kirim ke FCM HTTP v1 API
    → Siswa terima notifikasi Android
```

### Fitur Notifikasi
- Platform: Android (iOS tidak diimplementasi — biaya Apple Developer)
- Token management: auto-upload saat sign-in, auto-refresh
- Graceful degradation: kegagalan notifikasi tidak mengganggu pembuatan ujian
- Timezone: konversi UTC → WIB (+7 jam) pada body notifikasi

---

## 8. NAVIGASI & ROUTING

**~35 routes** dengan proteksi berbasis role menggunakan Go Router redirect logic.

| Kategori | Contoh Routes |
|---|---|
| Auth | `/auth/login`, `/auth/register` |
| Student | `/student/dashboard`, `/student/exam/:examId`, `/student/exam/:examId/result` |
| Teacher | `/teacher/dashboard`, `/teacher/exams/create`, `/teacher/exams/:id/monitor` |
| Admin | `/admin/dashboard`, `/admin/users`, `/admin/exams`, `/admin/classes` |

- **Auth Guard**: proteksi berdasarkan `isAuthenticated`, `isStudent`, `isTeacher`, `isAdmin`
- **Splash Route**: `/splash` sebagai initial route
- **Error Page**: halaman error custom dengan tombol kembali

---

## 9. KEAMANAN SISTEM CBT

### Monitoring App Lifecycle (ExamScreen)
- Deteksi ketika app diminimize atau di-background saat ujian
- Logging ke tabel `student_exam_sessions` (is_flagged, flag_count)
- Peringatan ke siswa setiap pelanggaran
- Auto-submit otomatis jika batas pelanggaran tercapai (configurable)

### Keamanan Autentikasi
- JWT access token: validitas 1 jam, refresh token: 30 hari
- Penyimpanan lokal: AES-256 (flutter_secure_storage)
- Password: Bcrypt hashing (Supabase)
- Koneksi: TLS 1.3

---

## 10. STATUS FITUR (Aktual per Maret 2026)

| Fitur | Status |
|---|---|
| Autentikasi (Supabase Auth + RBAC) | ✅ Selesai |
| Navigasi Role-Based (Go Router) | ✅ Selesai |
| ExamScreen dengan CBT Security + Dialogs | ✅ Selesai |
| Push Notification FCM | ✅ Selesai |
| Edge Function: on-exam-created | ✅ Selesai |
| Edge Function: send-exam-reminders | ✅ Selesai |
| Dark Mode (ThemeMode.system) | ✅ Selesai |
| Import Soal dari File | ✅ Selesai |
| Screen Refactor ke Feature Folder (Student) | ✅ Selesai |
| Screen Refactor ke Feature Folder (Teacher) | ✅ Selesai |
| Admin: Manajemen Ujian & Bank Soal | ✅ Selesai |
| Skema Database + RLS (14 tabel) | ✅ Selesai |
| Real-time Monitoring Ujian | ✅ Selesai |
| Unit/Integration Testing | ❌ Belum (struktur direncanakan) |

---

## 11. KONTEKS AKADEMIK & BATASAN

- Proyek adalah **Skripsi** — bukan produk komersial
- Semua data adalah **data dummy** untuk demonstrasi
- Credential di-hardcode di source code — acceptable untuk repo privat akademik
- Tidak suitable untuk produksi tanpa: environment variables, key rotation, security audit
- Tidak mendukung iOS (memerlukan biaya Apple Developer Account)
- Bahasa antarmuka: **Bahasa Indonesia** sepenuhnya

---

## 12. FILE PENTING

| File | Keterangan |
|---|---|
| `lib/main.dart` | Entry point |
| `lib/app_router.dart` | Routing lengkap (~35 routes) |
| `lib/services/auth_service.dart` | Logika autentikasi |
| `lib/services/fcm_service.dart` | Push notification |
| `lib/services/exam_service.dart` | CRUD ujian + trigger notifikasi |
| `lib/screens/student/exam/exam_screen.dart` | Halaman ujian siswa (CBT) |
| `lib/screens/teacher/exam_creation/` | Pembuatan ujian (feature folder) |
| `lib/screens/teacher/exam_monitor/` | Real-time monitoring sesi |
| `supabase/functions/on-exam-created/index.ts` | Trigger notifikasi FCM |
| `supabase/functions/send-exam-reminders/index.ts` | Reminder ujian |
| `supabase/functions/_shared/fcm.ts` | Shared FCM utility |
| `docs/AI Related/AI_CONTEXT.md` | Konteks lengkap proyek |
| `docs/AI Related/CLAUDE.md` | Panduan pengembangan |
