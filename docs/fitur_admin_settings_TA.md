# FITUR PENGATURAN ADMIN CBT SYSTEM
**File**: `fitur_admin_settings_TA.md`
**Created**: 2025-11-19
**Project**: CBT System (Computer-Based Test System)

## 🎯 **OVERVIEW**

Halaman Pengaturan Admin adalah comprehensive control panel yang memungkinkan administrator mengkonfigurasi berbagai aspek sistem CBT sesuai kebutuhan institusi dan keamanan ujian.

## 📋 **DAFTAR FITUR YANG DIUSULKAN**

### **1. ⏰ Waktu & Zona Waktu (High Priority)**
- **Default Timezone** - Set zona waktu WIB (UTC+7)
- **Time Format** - 12/24 hour format preference
- **Date Format** - Format tanggal sistem (dd/MM/yyyy vs MM/dd/yyyy)
- **Auto Time Sync** - Sinkronisasi waktu dengan server

### **2. 🎨 Theme & Tampilan (Medium Priority)**
- **Primary Color** - Kustomisasi warna tema biru
- **Accent Color** - Warna aksen untuk tombol CTA
- **Dark Mode Toggle** - Mode gelap/terang
- **Font Size** - Pengaturan ukuran font aplikasi
- **Compact/Detailed View** - Tampilan ringkas vs detail

### **3. 🔐 Keamanan & Akses (High Priority)**
- **Session Timeout** - Durasi timeout user login (menit)
- **Password Policy** - Minimal panjang, karakter requirement
- **Two-Factor Authentication** - Enable/disable 2FA
- **Login Attempt Limit** - Maksimal percobaan login
- **IP Whitelist** - Batasan akses berdasarkan IP address

### **4. 📊 Default Nilai & Akademik (High Priority)**
- **Default Passing Score** - Nilai minimal kelulusan (default 70%)
- **Default Exam Duration** - Durasi ujian default (menit)
- **Max Exam Attempts** - Maksimal percobaan ujian
- **Grading Scale** - Konversi nilai (A: 90-100, B: 80-89, dll)
- **Auto-submit on Timeout** - Otomatis submit saat waktu habis

### **5. 📧 Notifikasi & Komunikasi (Medium Priority)**
- **Email Notifications** - Enable/disable email notifikasi
- **Exam Reminder** - Pengingat ujian (24 jam, 1 jam sebelum)
- **Result Notification** - Notifikasi hasil ujian
- **System Maintenance** - Notifikasi maintenance system
- **Admin Activity Log** - Log aktivitas admin

### **6. 💾 Data & Backup (Medium Priority)**
- **Auto Backup** - Jadwal backup otomatis (harian/mingguan)
- **Data Retention** - Lama penyimpanan data ujian
- **Export Settings** - Export/import konfigurasi
- **Database Cleanup** - Hapus data lama
- **Audit Log Retention** - Lama simpan log aktivitas

### **7. 🚀 Kinerja & Sistem (Low Priority)**
- **Cache Duration** - Durasi cache data
- **Max Concurrent Users** - Batas user bersamaan
- **File Upload Limit** - Maksimal ukuran file upload
- **API Rate Limiting** - Batasan request per menit
- **Maintenance Mode** - Mode maintenance sistem

### **8. 📱 Integrasi & API (Low Priority)**
- **Email Server Settings** - Konfigurasi SMTP
- **Third-party Analytics** - Integrasi analytics (jika ada)
- **Webhook URLs** - Konfigurasi webhook notifikasi
- **API Keys** - Manajemen API key external

### **9. 📋 Default Text & Pesan (Low Priority)**
- **Welcome Message** - Pesan selamat datang
- **Exam Instructions** - Template instruksi ujian
- **Error Messages** - Pesan error custom
- **Email Templates** - Template email notifikasi
- **System Announcements** - Pengumuman sistem

### **10. 🏫 Konfigurasi Institusi (Low Priority)**
- **School Name** - Nama institusi
- **School Address** - Alamat institusi
- **Academic Year** - Tahun ajaran aktif
- **Semester** - Semester aktif
- **Working Hours** - Jam operasional sistem

## 🎯 **PRIORITAS IMPLEMENTASI**

### **🔴 HIGH PRIORITY (Harus Ada di Versi 1.0)**
1. **⏰ Waktu & Zona Waktu** - Kritikal untuk CBT accuracy
2. **🔐 Keamanan & Akses** - Security adalah prioritas utama
3. **📊 Default Nilai & Akademik** - Core functionality CBT

**Alasan:** Ketiga fitur ini fundamental untuk operasional CBT System dan keamanan ujian.

### **🟡 MEDIUM PRIORITY (Versi 1.1)**
4. **🎨 Theme & Tampilan** - User experience improvement
5. **💾 Data & Backup** - Data safety and recovery
6. **📧 Notifikasi & Komunikasi** - User communication

**Alasan:** Fitur penting untuk user experience dan data safety, tapi tidak blocking basic functionality.

### **🟢 LOW PRIORITY (Versi 1.2+)**
7. **🚀 Kinerja & Sistem** - Performance optimization
8. **📱 Integrasi & API** - Advanced features
9. **📋 Default Text & Pesan** - Customization
10. **🏫 Konfigurasi Institusi** - Branding dan identity

**Alasan:** Nice-to-have features yang bisa ditambahkan setelah core functionality stabil.

## 🛠️ **TECHNICAL CONSIDERATIONS**

### **Database Schema Requirements**
```sql
-- Tambahkan tabel settings jika belum ada
CREATE TABLE IF NOT EXISTS settings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  category TEXT NOT NULL, -- 'time', 'security', 'academic', dll
  key TEXT NOT NULL,
  value TEXT,
  data_type TEXT DEFAULT 'string', -- 'string', 'number', 'boolean', 'json'
  description TEXT,
  is_editable BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(category, key)
);
```

### **Service Layer Pattern**
```dart
class AdminSettingsService {
  static Future<Map<String, dynamic>> getSettingsByCategory(String category) async {}
  static Future<bool> updateSetting(String category, String key, dynamic value) async {}
  static Future<bool> resetToDefaults(String category) async {}
  static Future<void> exportSettings() async {}
  static Future<void> importSettings(Map<String, dynamic> settings) async {}
}
```

### **UI Component Pattern**
- **Section Cards** - Grouped settings by category
- **Toggle Switches** - For boolean settings
- **Dropdown Selection** - For predefined options
- **Text Input Fields** - For custom values
- **Color Pickers** - For theme customization
- **Save/Cancel Actions** - Form management

## 📝 **IMPLEMENTATION NOTES**

### **Configuration File Structure**
```dart
// lib/config/app_settings.dart
class AppSettings {
  // Default values
  static const Map<String, dynamic> defaultSettings = {
    'time': {
      'timezone': 'Asia/Jakarta',
      'time_format': '24h',
      'date_format': 'dd/MM/yyyy',
    },
    'security': {
      'session_timeout': 120, // minutes
      'login_attempts': 3,
      'password_min_length': 8,
    },
    'academic': {
      'passing_score': 70,
      'default_duration': 60, // minutes
      'max_attempts': 1,
    },
  };
}
```

### **Form Validation Rules**
- **Session Timeout**: Must be between 5-480 minutes
- **Passing Score**: Must be between 0-100
- **File Upload Limit**: Max 50MB
- **Login Attempts**: Must be between 1-10

### **Real-time Updates**
- Use Supabase Realtime untuk update settings
- Cache settings locally untuk performance
- Force refresh jika critical settings diubah

## 🎯 **SUCCESS METRICS**

### **User Experience**
- Settings dapat diubah dengan < 3 clicks
- Real-time validation feedback
- Clear error messages dan success notifications
- Settings dapat di-reset ke default values

### **Performance**
- Settings loading time < 2 detik
- Real-time updates tanpa page refresh
- Backup/restore operations < 30 detik

### **Security**
- Sensitive settings hanya accessible oleh Super Admin
- Audit trail untuk semua perubahan settings
- Automatic backup sebelum major changes

---

**File ini akan menjadi referensi untuk implementasi fitur Pengaturan Admin pada CBT System.**
**Last Updated**: 2025-11-19
**Author**: Claude Code Assistant