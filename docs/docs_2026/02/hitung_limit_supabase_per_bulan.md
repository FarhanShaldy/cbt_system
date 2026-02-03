# Perhitungan Limit Supabase Per Bulan

**Tanggal Dokumentasi:** 3 Februari 2026
**Project:** cbt system
**Plan:** Free Tier
**Region:** ap-southeast-1

---

## Informasi Project

| Property | Value |
|----------|-------|
| **Organization** | cbt system |
| **Project ID** | ajwibhjevezggszfmbyj |
| **Database Version** | PostgreSQL 17.6.1.031 |
| **Status** | ACTIVE_HEALTHY |
| **Project Created** | 29 Oktober 2025 |
| **Umur Project** | > 2 minggu (aktif digunakan) |

---

## Limit Free Tier Supabase

| Resource | Limit Free |
|----------|------------|
| **Database Storage** | 0.5 GB (500 MB) |
| **File Storage** | 1 GB |
| **Bandwidth (Egress)** | 2 GB/bulan |
| **Edge Function Invocations** | 500,000/bulan |
| **Monthly Active Users (MAU)** | 500 |

---

## Data Penggunaan Aktual (3 Februari 2026)

**Kondisi:** Hari sibuk/testing (ada aktivitas testing, seeding data, atau migrasi)

| Resource | Penggunaan | % dari Limit |
|----------|-----------|-------------|
| **Database** | 0.031 GB | 6.2% |
| **Egress** | 0.023 GB | 1.15% |
| **Edge Function Invocations** | 106 | 0.02% |
| **MAU** | 6 | 1.2% |

**Sisa Limit:**

| Resource | Limit | Terpakai | Sisa |
|----------|-------|----------|------|
| **Database** | 0.5 GB | 0.031 GB | ~0.469 GB |
| **File Storage** | 1 GB | 0 GB | 1 GB |
| **Bandwidth (Egress)** | 2 GB | 0.023 GB | ~1.977 GB |
| **Edge Function Invocations** | 500k | 106 | ~499,894 |
| **MAU** | 500 | 6 | 494 |

---

## Proyeksi Penggunaan

### Scenario 1: Worst Case (Hari Testing Berlanjut)

_Asumsi: Setiap hari growth sama dengan hari testing (0.031 GB/hari)_

| Resource | Per Hari | 28 Hari | Limit | Status |
|----------|----------|---------|-------|--------|
| **Database** | 0.031 GB | ~0.868 GB | 0.5 GB | ⚠️ **OVER LIMIT!** |
| **Egress** | 0.023 GB | ~0.644 GB | 2 GB | ✅ Aman |
| **Edge Functions** | 106 | ~2,968 | 500k | ✅ Aman |

**Kesimpulan:** Jika setiap hari adalah hari testing, database akan over limit ±0.368 GB

### Scenario 2: Realistis (Hari Normal)

_Asumsi: Hari normal growth database jauh lebih kecil dari hari testing (~0.003 GB/hari)_

| Resource | Per Hari (Normal) | 25 Hari Sisa | Total Akhir Bulan | Status |
|----------|-------------------|--------------|-------------------|--------|
| **Database** | 0.003 GB | 0.075 GB | ~0.106 GB | ✅ Aman |
| **Egress** | 0.023 GB | 0.575 GB | ~0.598 GB | ✅ Aman |
| **Edge Functions** | 100 | 2,500 | ~2,600 | ✅ Aman |

**Kesimpilan:** Dengan asumsi hari normal, penggunaan jauh dari limit dan sangat aman.

---

## Analisis & Kesimpulan

### Status Saat Ini (3 Februari 2026)

✅ **Penggunaan masih SANGAT AMAN** - jauh dari limit free tier:
- Database baru terpakai **~6%** dari limit
- Bandwidth baru terpakai **~1%** dari limit
- MAU baru **1.2%** dari limit
- Edge Function invocations masih **0.02%** dari limit

### Prediksi Sampai Akhir Bulan

✅ **KEMUNGKINAN AMAN** untuk mencapai akhir bulan Februari 2026, karena:

1. **Hari ini bukan hari biasa** - ada aktivitas testing/seeding data yang menyebabkan database growth lebih besar
2. **Project sudah berjalan > 2 minggu** - database growth biasanya melambat setelah periode awal
3. **Trafic masih rendah** - hanya 6 MAU (Monthly Active Users)

⚠️ **Perlu Monitoring** untuk 2-3 hari ke depan (5-6 Februari):
- Jika database growth konsisten **0.005-0.01 GB/hari** → masih aman
- Perlu khawatir jika growth **> 0.015 GB/hari** secara konsisten

### Rekomendasi

1. **Monitor rutin** setiap 2-3 hari untuk melihat pola penggunaan normal
2. **Optimasi database** jika growth mulai mendekati 0.01 GB/hari:
   - Hapus data testing/unused data
   - Implement data retention policy untuk log lama
   - Index optimization untuk query yang sering digunakan
3. **Siapkan upgrade plan** jika MAU mulai mendekati 100-200 user
4. **Implement caching** untuk mengurangi beban database dan Edge Function calls

---

## Cara Cek Limit di Supabase Dashboard

1. Buka **Supabase Dashboard**: https://supabase.com/dashboard
2. Pilih organisasi "cbt system"
3. Pilih project "cbt system"
4. Masuk ke menu **Settings** → **Billing** atau **Usage**

---

## Referensi

- Supabase Pricing: https://supabase.com/pricing
- Supabase Docs - Limits: https://supabase.com/docs/guides/platform/limits

---

**Dokumentasi dibuat pada:** 3 Februari 2026
**Terakhir diperbarui:** 3 Februari 2026
