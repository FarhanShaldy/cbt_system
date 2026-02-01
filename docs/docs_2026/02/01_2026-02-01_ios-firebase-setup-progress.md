# iOS Firebase Setup Progress & Challenges

**Date**: February 1, 2026
**Status**: ⏸️ On Hold (Platform Limitations)
**Version**: 1.0

---

## 📋 Executive Summary

Dokumentasi ini mencatat progress dan kendala dalam setup Firebase untuk platform iOS pada aplikasi CBT System. Setup iOS dihadapkan keterbatasan hardware dan software development environment yang membuat implementasi iOS menjadi sangat menantang di Windows.

---

## ✅ Progress Saat Ini

### **Sudah Berhasil:**
- ✅ Firebase project created di Firebase Console
- ✅ iOS app added di Firebase project
- ✅ `GoogleService-Info.plist` didownload
- ✅ `GoogleService-Info.plist` copied ke `ios/Runner/`
- ✅ `firebase_core` plugin terinstall (via pubspec.yaml)
- ✅ `firebase_messaging` plugin terinstall
- ✅ `flutter_local_notifications` plugin terinstall
- ✅ Ruby 4.0.1 terinstall di Windows
- ✅ CocoaPods 1.16.2 terinstall
- ✅ Firebase Android sudah berfungsi 100%

### **Belum Berhasil:**
- ❌ `pod install` error: `libcurl.dll` not found
- ❌ iOS native build tidak bisa di Windows
- ❌ Firebase SDK iOS belum terinstall

---

## ⚠️ Kendala Yang Dihadapi

### **Kendala 1: Libcurl.dll Not Found**

**Error Message:**
```
Could not open library 'libcurl.dll': Failed with error 126
The specified module could not be found.
```

**Root Cause:**
- CocoaPods membutuh library `libcurl.dll` untuk download dependencies
- MSYS2 sudah menginstall curl, tapi PowerShell tidak bisa menemukan file `.dll`
- Environment variables belum terkonfigurasi dengan benar
- Ruby 4.0.1 mungkin belum fully compatible dengan CocoaPods di Windows

**Usaha Yang Sudah Dilakukan:**
1. ✅ Install Ruby 4.0.1 (via Ruby Installer)
2. ✅ Install MSYS2 development toolchain
3. ✅ Install curl via MSYS2 (`pacman -S mingw-w64-x86_64-curl`)
4. ✅ Reinstall CocoaPods (`gem install cocoapods`)
5. ✅ Restart PowerShell
6. ❌ Masih error `libcurl.dll`

---

### **Kendala 2: Windows Tidak Bisa Build iOS Native App**

**Fakta:**
- Xcode hanya tersedia di macOS
- Xcode tidak bisa diinstall di Windows
- iOS native build membutuh:
  - Mac hardware (MacBook, iMac, Mac Mini)
  - Xcode (8GB+ storage)
  - Apple Developer Certificate

**Dampak:**
- Tidak bisa build `.ipa` atau `.app` untuk iOS di Windows
- Tidak bisa test di iPhone/iPad secara langsung dari Windows
- Tidak bisa upload ke TestFlight/App Store dari Windows

---

### **Kendala 3: Symlink Plugins Error**

**Error Message:**
```
No such file or directory @ rb_file_s_symlink -
(...app_links-6.4.1\, ios/.symlinks/plugins/app_links)
```

**Root Cause:**
- Flutter membuat symlink untuk plugins
- Windows symlink berbeda dengan Unix/Linux
- Plugin `app_links` problematic di Windows

**Solusi Sementara:**
- Comment out problematic plugins di Podfile
- Menggunakan Podfile yang lebih simple

---

### **Kendala 4: Ruby 4.0 Compatibility**

**Masalah:**
- Ruby 4.0.1 masih baru (dirilis Januari 2026)
- CocoaPods mungkin belum fully compatible
- Beberapa gems masih problematic di Ruby 4.x

**Solusi Alternatif:**
- Downgrade ke Ruby 3.3.0 (lebih stabil)
- Atau tunggu update kompatibilitas dari CocoaPods

---

## 🔧 Solusi Yang Tersedia

### **Opsi 1: Flutter Web (Rekomendasi Terdekat)** ⭐

**Kelebihan:**
- ✅ Bisa diakses dari browser iPhone
- ✅ Gratis hosting (Vercel/Netlify)
- ✅ Setup mudah (satu command)
- ✅ Tidak perlu Mac
- ✅ Tidak perlu CocoaPods

**Kekurangan:**
- Tidak native app
- Tidak bisa akses semua native features
- Performance lebih lambat dari native

**Setup:**
```bash
flutter build web
npx vercel
```

---

### **Opsi 2: Cloud Build Services** (Rekomendasi untuk Native iOS)

#### **A. Codemagic** ⭐
- Gratis untuk open source projects
- Otomatis build iOS dan Android
- Tidak perlu Mac
- Hasil build IPA siap untuk TestFlight/App Store

**Setup:**
1. Sign up di https://codemagic.com
2. Connect GitHub repository
3. Setup project Flutter
4. Build iOS via web dashboard atau CLI

**Kekurangan:**
- Perlu setup konfigurasi
- Build time 15-30 menit
- Ada limit bulanan (tergung usage)

#### **B. Bitrise**
- Support Flutter
- Gratis untuk open source
- Mirip Codemagic

---

### **Opsi 3: Virtual Machine macOS**

**Tersedia Untuk:**
- VMware Workstation
- Parallels Desktop

**Persyaratan:**
- RAM: 16GB+ (rekomendasi 32GB)
- Storage: 100GB+ free
- Processor: dengan VT-x support
- File ISO macOS: 12-15 GB

**Kekurangan:**
- ❌ **Berbayak** ($100-200+)
- ❌ **Melanggar EULA Apple** (kecuali punya Mac hardware)
- ❌ Setup sangat rumit
- ❌ Build sangat lambat di VM
- ❌ Butuh serial number macOS

**Tidak Direkomendasikan untuk skripsi karena kompleksitas.**

---

### **Opsi 4: Pinjam Sewa Mac**

**Kalau ada akses:**
- Pinjam Mac teman/kampus/kantor
- Sewa Mac dari rental service
- Gunakan lab komputer kampus

**Kelebihan:**
- ✅ Legal (tidak melanggar EULA)
- ✅ Performance terbaik
- ✅ Xcode full version

**Kekurangan:**
- Tidak selalu tersedia
- Butuh biaya sewa/pinjam

---

## 📊 Perbandingan Solusi

| Solusi          | Kelebihan                | Kekurangan           | Biaya      | Waktu Setup | Difficulty      |
|-----------------|--------------------------|----------------------|------------|-------------|-----------------|
| **Flutter Web** | Mudah, gratis, bebas Mac | Tidak native         | Gratis     | 15 menit    | ⭐ Very Easy    |
| **Codemagic**   | Otomatis, gratis         | Limit bulanan        | Gratis     | 1-2 jam     | ⭐⭐ Easy      |
| **Bitrise**     | Mirip Codemagic          | Limit bulanan        | Gratis     | 1-2 jam     | ⭐⭐ Easy      |
| **VM macOS**    | Full kontrol             | Mahal, rumit, ilegal | $100-200+  | 4-8 jam     | ⭐⭐⭐⭐ Hard |
| **Sewa Mac**    | Legal, performa          | Tidak selalu ada     | Rental fee | -           | ⭐⭐ Medium    |

---

## 🎯 Rekomendasi Langkah Selanjutnya

### **Fase Sekarang (Untuk Skripsi):**

#### **1. Fokus ke Platform Android (Sudah Siap)** ⭐
```bash
# Build APK Android
flutter build apk --release

# Share ke teman-teman untuk QA
# Kumpulkan feedback
# Perbaiki bug
```

#### **2. Flutter Web untuk Akses iPhone**
```bash
# Build web version
flutter build web

# Deploy ke Vercel
npx vercel

# Share link ke teman yang pakai iPhone
```

**Keuntungan:**
- ✅ Cepat (15 menit)
- ✅ Gratis
- ✅ Dapat diakses dari iPhone browser
- ✅ Tidak perlu setup rumit

---

### **Fase Pengembangan (Future Work):**

#### **Saat ada akses ke Mac:**
1. Setup Xcode
2. Setup certificates & provisioning profiles
3. Build IPA untuk TestFlight/App Store
4. Atau gunakan Codemagic untuk otomatisasi

#### **Saat ada budget:**
- Sewa Mac untuk development (kalau rutin butuh iOS)
- Atau beli Mac Mini (~$699) untuk development

---

## 📝 Dokumentasi Teknis

### **File Konfigurasi Yang Sudah Ada:**
- ✅ `ios/Runner/GoogleService-Info.plist` - Firebase iOS config
- ✅ `ios/Podfile` - Dependencies config
- ✅ `pubspec.yaml` - Firebase Flutter plugins

### **Command Yang Sudah Dijalankan:**
```bash
# Ruby
ruby --version  # Ruby 4.0.1

# CocoaPods
pod --version   # 1.16.2

# Flutter
flutter pub get  # Dependencies installed
```

### **Command Yang Error:**
```bash
pod install  # Error: libcurl.dll not found
```

---

## 🔍 Troubleshooting Guide

### **Error: "libcurl.dll not found"**

**Solusi yang sudah dicoba:**
1. ✅ Install MSYS2
2. ✅ Install curl via MSYS2
3. ✅ Reinstall CocoaPods
4. ❌ Masih error

**Solusi yang belum dicoba:**
1. Tambahkan MSYS2 bin ke Windows PATH manual
2. Downgrade ke Ruby 3.3.0
3. Install MSYS2 dengan full toolchain

**Solusi Praktis:** Tunda iOS, gunakan Flutter Web atau Codemagic

---

### **Error: "No such file or directory @ rb_file_s_symlink"**

**Solusi:**
1. Buat folder `.symlinks/plugins` manual
2. Atau comment out problematic plugins di Podfile

---

## 📚 Referensi

### **Dokumentasi Resmi:**
- [Flutter iOS Build](https://docs.flutter.dev/deployment/ios)
- [Firebase iOS Setup](https://firebase.google.com/docs/flutter/setup)
- [CocoaPods Troubleshooting](https://guides.cocoapods.org/using/troubleshooting)

### **Alternative Build Tools:**
- [Codemagic](https://codemagic.io/)
- [Bitrise](https://www.bitrise.io/)
- [Vercel](https://vercel.com/)

### **Flutter Web:**
- [Flutter Web Deployment](https://docs.flutter.dev/deployment/web)
- [Hosting on Vercel](https://vercel.com/docs/frameworks/flutter)

---

## 📊 Statistik

- **Waktu yang dihabiskan:** ±3 jam
- **Ruby versions tested:** 4.0.1
- **CocoaPods versions tested:** 1.16.2
- **Tools yang dicoba:** Ruby Installer, MSYS2, CocoaPods, Firebase CLI
- **Total error yang dihadapi:** 4 major errors
- **Solusi yang berhasil:** 0 (di Windows)
- **Solusi alternatif:** 4 (Web, Codemagic, Bitrise, Mac)

---

## 🎯 Kesimpulan

Setup Firebase iOS di Windows menghadapi **hambatan fundamental**:
1. **Platform limitation:** Windows tidak bisa build iOS native
2. **Tool compatibility:** Ruby + CocoaPods error di Windows
3. **Hardware requirement:** Butuh Mac untuk native iOS development

**Untuk skripsi dan QA saat ini:**
✅ **Fokus ke platform Android (sudah 95% complete)**
✅ **Gunakan Flutter Web sebagai alternatif iOS**
✅ **Defer native iOS development sebagai "Future Work"**

**Untuk pengembangan profesional:**
📦 **Pertimbangkan Codemagic untuk CI/CD**
💻 **Atau investasi dalam Mac hardware untuk development**

---

**Last Updated**: February 1, 2026
**Next Review**: Setelah skripsi selesai atau saat ada akses ke Mac
