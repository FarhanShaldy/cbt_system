# CBT SYSTEM — Ringkasan Konteks untuk Pembuatan Laporan

## 1. IDENTITAS PROYEK

| Atribut | Keterangan |
|---|---|
| **Nama Proyek** | Computer-Based Test (CBT) System |
| **Jenis** | Skripsi (Tugas Akhir) |
| **Bahasa Antarmuka** | Bahasa Indonesia |
| **Status Repository** | Private |
| **Data** | Dummy/test data untuk demonstrasi |
| **Versi** | 2.0 (dengan Firebase FCM) |
| **Status Penyelesaian** | ~99% — Production Ready (Konteks Akademik) |
| **Update Terakhir** | Februari 2026 |

---

## 2. DESKRIPSI SINGKAT

Sistem CBT berbasis Flutter dan Supabase untuk institusi pendidikan. Mendukung tiga peran pengguna — **Siswa**, **Guru**, dan **Admin** — dengan antarmuka dan hak akses masing-masing untuk membuat, mengelola, dan mengerjakan ujian secara digital.

**Filosofi Desain**: Minimalis, bersih, warna biru dominan, legibilitas tinggi.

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
| table_calendar | 3.0.9 | Komponen kalender |
| data_table_2 | 2.5.8 | Tabel data yang ditingkatkan |

### Backend
| Teknologi | Keterangan |
|---|---|
| Supabase | Backend-as-a-Service (PostgreSQL 14+) |
| Supabase Auth | Autentikasi + kontrol akses berbasis peran |
| Supabase Realtime | Monitoring ujian secara langsung (live) |
| Supabase Edge Functions | Serverless function berbasis Deno |
| Firebase Cloud Messaging (FCM) | Push notification ke perangkat Android |
| HTTP v1 API | Protokol pengiriman notifikasi FCM terbaru |

### Warna Tema
| Peran | Hex | Keterangan |
|---|---|---|
| Primary Blue | #0077B6 | Header, tombol, state aktif |
| Accent Yellow | #FFB703 | CTA, peringatan, timer |
| Background | #F8F9FA / #FFFFFF | Latar belakang utama |
| Text/Icon | #023047 | Teks body, navigasi |

---

## 4. FITUR PER PERAN PENGGUNA

### 4.1 Siswa (Platform: Android)
- Dashboard dengan daftar mata pelajaran dan ujian tersedia
- Tampilan grid mata pelajaran (courses)
- Daftar ujian berdasarkan kelas yang diikuti
- **Halaman Ujian (ExamScreen)** dengan fitur:
  - Timer real-time dengan kode warna (biru → oranye → merah)
  - Grid navigasi soal
  - Auto-save jawaban berkala
  - Monitoring keamanan CBT (deteksi app ke background)
  - Dialog navigasi soal, konfirmasi submit, keyboard shortcuts
- Lihat hasil dan analitik nilai
- Manajemen profil
- Push notification saat ujian baru dibuat guru

**Keamanan CBT Siswa**:
- Deteksi ketika app diminimize/di-background saat ujian berlangsung
- Logging aktivitas mencurigakan dengan counter
- Auto-submit otomatis jika batas pelanggaran tercapai
- Sesi ujian terisolasi per siswa

### 4.2 Guru (Platform: Web)
- Dashboard statistik ujian (total, aktif, akan datang, tingkat penyelesaian)
- **Pembuatan Ujian** (fitur folder + Riverpod):
  - Form multi-section: Info Dasar, Konfigurasi, Jadwal, Pengaturan
  - Manajemen pertanyaan: pilihan ganda & esai
  - Dialog per tipe soal (mc_question_dialog, essay_question_dialog)
  - Trigger push notification ke siswa saat ujian dibuat
- **Edit Ujian** dengan struktur yang sama dengan pembuatan
- Real-time monitoring sesi ujian aktif
- Lihat dan analisis hasil nilai siswa
- Manajemen bank soal
- Manajemen profil

### 4.3 Admin (Platform: Web)
- Dashboard sistem: total pengguna, ujian, sesi
- Manajemen pengguna (CRUD): siswa, guru, admin — termasuk penugasan peran
- Manajemen kelas: buat/edit/hapus, tambah siswa, tugaskan guru
- Manajemen mata pelajaran dan tipe ujian
- Konfigurasi pengaturan sistem
- Audit log aktivitas sistem
- Laporan performa

---

## 5. ARSITEKTUR DATABASE (Supabase — 14 Tabel)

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
| `options` | Pilihan jawaban MC (id, question_id, option_text, is_correct) |

### Tabel Data Siswa
| Tabel | Keterangan |
|---|---|
| `student_exam_sessions` | Sesi ujian siswa (status, is_flagged, flag_count) |
| `student_answers` | Jawaban siswa (unique per student+exam+question) |
| `student_results` | Hasil ujian terhitung (score, percentage, completion_time) |

### Tabel Penugasan
| Tabel | Keterangan |
|---|---|
| `teacher_courses` | Penugasan guru ke kelas+mata pelajaran |
| `students` | Pendaftaran siswa ke kelas |
| `audit_log` | Log aksi keamanan (user_id, action, old_values, new_values, ip) |

### Row Level Security (RLS)
- Semua tabel mengaktifkan RLS
- Siswa hanya bisa akses ujian kelas mereka sendiri
- Guru hanya bisa kelola ujian untuk kelas yang ditugaskan
- Admin memiliki akses penuh via service role

---

## 6. SISTEM PUSH NOTIFICATION (FCM)

### Alur Kerja
```
Guru buat ujian → Flutter app
    → Exam tersimpan ke PostgreSQL
    → exam_service.dart panggil EdgeFunctionService
    → Edge Function (Deno) query siswa by class_id
    → Ambil FCM tokens dari user_fcm_tokens
    → Generate OAuth2 JWT dari Firebase service account
    → Kirim request ke FCM HTTP v1 API
    → Siswa terima notifikasi di Android
```

### Komponen Utama
- **`fcm_service.dart`**: Inisialisasi Firebase, request permission, upload token ke DB, handle refresh, tampilkan foreground notification
- **`edge_function_service.dart`**: HTTP client untuk memanggil Supabase Edge Functions
- **`on-exam-created/index.ts`**: Edge Function Deno — query siswa, generate JWT, kirim FCM

### Isi Notifikasi
```json
{
  "notification": { "title": "Ujian Baru Dibuat", "body": "Matematika dijadwalkan. Mulai: 1/2/2026, 08:00:00" },
  "data": { "type": "exam_created", "exam_id": "uuid", "class_id": "uuid" },
  "android": { "priority": "high", "notification": { "channel_id": "cbt_exam_channel" } }
}
```

---

## 7. ARSITEKTUR KODE (lib/)

```
lib/
├── main.dart                    # Entry point: init Firebase + Supabase
├── app_router.dart              # Routing berbasis peran (Go Router)
├── providers/
│   └── auth_provider.dart       # State autentikasi (Riverpod)
├── services/
│   ├── auth_service.dart        # Autentikasi Supabase
│   ├── exam_service.dart        # CRUD ujian + trigger notifikasi
│   ├── admin_service.dart       # Operasi admin
│   ├── fcm_service.dart         # Push notification
│   └── edge_function_service.dart # HTTP client Edge Functions
├── screens/
│   ├── auth/                    # Login, Register
│   ├── student/                 # Dashboard, Course, ExamScreen, Results
│   ├── teacher/
│   │   ├── exam_creation/       # Feature folder: screen + notifier + sections
│   │   └── exam_edit/           # Feature folder: screen + notifier + sections
│   ├── admin/                   # Dashboard, User Mgmt, Class Mgmt, Settings
│   └── profile/                 # Edit profil (shared)
├── theme/
│   └── app_theme.dart           # Tema biru minimalis
└── widgets/                     # Komponen UI reusable
```

---

## 8. POLA IMPLEMENTASI UTAMA

### Service Layer
- Semua operasi bisnis dan akses database dipisahkan ke `lib/services/`
- Method `static` untuk kemudahan pemanggilan
- Error handling dengan pesan dalam Bahasa Indonesia
- Graceful degradation: kegagalan notifikasi tidak mengganggu pembuatan ujian

### State Management (Riverpod)
- `auth_provider.dart` untuk state autentikasi global
- `exam_creation_notifier.dart` dan `exam_edit_notifier.dart` untuk form state
- `ConsumerStatefulWidget` digunakan pada ExamScreen (layar ujian)

### Keamanan & Enkripsi
- JWT access token: validitas 1 jam, refresh token: 30 hari
- Auto-refresh mekanisme Supabase
- Penyimpanan lokal: flutter_secure_storage (AES-256)
- Password: Bcrypt hashing
- Koneksi: TLS 1.3 (Supabase & Firebase)
- Input: validasi regex, sanitasi, parameterized query

---

## 9. STATUS FITUR

| Fitur | Status |
|---|---|
| Sistem Autentikasi (Supabase Auth + RBAC) | Selesai |
| Navigasi Role-Based (Go Router) | Selesai |
| Dashboard Siswa | Selesai |
| Halaman Ujian (ExamScreen) dengan CBT Security | Selesai |
| Lihat Hasil Ujian | Selesai |
| Dashboard Guru | Selesai |
| Pembuatan Ujian (multi-section + Riverpod) | Selesai |
| Edit Ujian (multi-section + Riverpod) | Selesai |
| Real-time Monitoring Ujian | Selesai |
| Dashboard & Manajemen Admin | Selesai |
| Tema Minimalis Biru | Selesai |
| Skema Database + RLS (14 tabel) | Selesai |
| Push Notification Firebase FCM | Selesai (Feb 2026) |
| Supabase Edge Functions (Deno) | Selesai (Feb 2026) |
| Unit/Integration Testing | Belum (struktur tersedia) |

---

## 10. KONTEKS AKADEMIK & BATASAN

- Proyek ini adalah **Skripsi** — bukan produk komersial
- Semua data dalam database adalah **data dummy** untuk demonstrasi
- **Credential** (Supabase URL, API keys) di-hardcode di source code — acceptable untuk konteks akademik dengan repo privat
- Tidak suitable untuk produksi tanpa: environment variables, key rotation, security audit
- Tidak mendukung iOS (memerlukan biaya Apple Developer)
- Bahasa antarmuka: **Bahasa Indonesia** sepenuhnya

---

## 11. REFERENSI FILE PENTING

| File | Keterangan |
|---|---|
| `lib/main.dart` | Entry point, inisialisasi Firebase + Supabase |
| `lib/app_router.dart` | Konfigurasi routing lengkap |
| `lib/services/auth_service.dart` | Logika autentikasi |
| `lib/services/fcm_service.dart` | Push notification handler |
| `lib/screens/student/exam/exam_screen.dart` | Halaman ujian utama siswa |
| `lib/screens/teacher/exam_creation/` | Fitur pembuatan ujian (refactored) |
| `lib/screens/teacher/exam_edit/` | Fitur edit ujian (refactored) |
| `supabase/functions/on-exam-created/index.ts` | Edge Function trigger notifikasi |
| `supabase/migrations/` | Script migrasi database |
| `docs/AI Related/AI_CONTEXT.md` | Konteks lengkap proyek |
| `docs/AI Related/CLAUDE.md` | Panduan pengembangan |
