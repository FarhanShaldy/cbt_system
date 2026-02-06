# Backup & Bulk Delete Users Guide

## Sebelum Melakukan Delete - BACKUP DULU!

### 1. Backup Auth Users
Login ke Supabase Dashboard → SQL Editor → Jalankan:

```sql
-- Backup semua auth users ke file
COPY (
  SELECT
    id,
    email,
    created_at,
    updated_at,
    raw_user_meta_data->>'full_name' as full_name,
    raw_user_meta_data->>'role' as role
  FROM auth.users
  ORDER BY created_at DESC
) TO 'auth_users_backup.csv' WITH (FORMAT CSV, HEADER);
```

### 2. Backup Public Users Table
```sql
-- Backup semua data dari public.users
COPY (
  SELECT * FROM users
  ORDER BY created_at DESC
) TO 'public_users_backup.csv' WITH (FORMAT CSV, HEADER);
```

---

## Bulk Delete Operation

### Step 1: Delete dari Auth Users
**⚠️ HATI-HATI: Operasi ini TIDAK BISA DI-UNDO!**

Pastikan UID yang dilindungi sudah benar:
- `221a0eaa-8973-4002-9736-78dc1db87228`
- `a4ec2dc5-b353-40db-8884-059d11a16691`
- `a9bd2800-dce0-4fe3-8c74-d544969b0da9`
- `0d08d78f-db33-49ae-b3fb-9ea5aba733ee`

```sql
-- Cek dulu berapa banyak user yang akan dihapus
SELECT COUNT(*) as users_to_delete
FROM auth.users
WHERE id NOT IN (
  '221a0eaa-8973-4002-9736-78dc1db87228',
  'a4ec2dc5-b353-40db-8884-059d11a16691',
  'a9bd2800-dce0-4fe3-8c74-d544969b0da9',
  '0d08d78f-db33-49ae-b3fb-9ea5aba733ee'
);

-- Lihat siapa saja yang akan dihapus (untuk verifikasi)
SELECT
  id,
  email,
  created_at,
  raw_user_meta_data->>'full_name' as full_name,
  raw_user_meta_data->>'role' as role
FROM auth.users
WHERE id NOT IN (
  '221a0eaa-8973-4002-9736-78dc1db87228',
  'a4ec2dc5-b353-40db-8884-059d11a16691',
  'a9bd2800-dce0-4fe3-8c74-d544969b0da9',
  '0d08d78f-db33-49ae-b3fb-9ea5aba733ee'
)
ORDER BY created_at DESC;

-- Jika sudah yakin, jalankan delete
DELETE FROM auth.users
WHERE id NOT IN (
  '221a0eaa-8973-4002-9736-78dc1db87228',
  'a4ec2dc5-b353-40db-8884-059d11a16691',
  'a9bd2800-dce0-4fe3-8c74-d544969b0da9',
  '0d08d78f-db33-49ae-b3fb-9ea5aba733ee'
);
```

### Step 2: Delete dari Public Users Table
```sql
-- Cek dulu berapa banyak user di public.users
SELECT COUNT(*) as users_to_delete
FROM users
WHERE id NOT IN (
  '221a0eaa-8973-4002-9736-78dc1db87228',
  'a4ec2dc5-b353-40db-8884-059d11a16691',
  'a9bd2800-dce0-4fe3-8c74-d544969b0da9',
  '0d08d78f-db33-49ae-b3fb-9ea5aba733ee'
);

-- Lihat siapa saja yang akan dihapus
SELECT
  id,
  email,
  full_name,
  role,
  created_at
FROM users
WHERE id NOT IN (
  '221a0eaa-8973-4002-9736-78dc1db87228',
  'a4ec2dc5-b353-40db-8884-059d11a16691',
  'a9bd2800-dce0-4fe3-8c74-d544969b0da9',
  '0d08d78f-db33-49ae-b3fb-9ea5aba733ee'
)
ORDER BY created_at DESC;

-- Hapus dari public.users (hati-hari dengan foreign key constraints!)
-- Perlu handle cascade delete untuk related data
DO $$
DECLARE
    user_record RECORD;
BEGIN
    FOR user_record IN
        SELECT id FROM users
        WHERE id NOT IN (
          '221a0eaa-8973-4002-9736-78dc1db87228',
          'a4ec2dc5-b353-40db-8884-059d11a16691',
          'a9bd2800-dce0-4fe3-8c74-d544969b0da9',
          '0d08d78f-db33-49ae-b3fb-9ea5aba733ee'
        )
    LOOP
        -- Delete related data first (sesuaikan dengan tabel Anda)
        DELETE FROM student_results WHERE user_id = user_record.id;
        DELETE FROM student_exam_sessions WHERE user_id = user_record.id;
        DELETE FROM students WHERE user_id = user_record.id;
        DELETE FROM teachers WHERE user_id = user_record.id;

        -- Finally delete from users table
        DELETE FROM users WHERE id = user_record.id;
    END LOOP;
END $$;
```

---

## Setelah Delete - Verifikasi

### Cek Sisa User
```sql
-- Cek auth.users yang tersisa
SELECT id, email, created_at FROM auth.users ORDER BY created_at;

-- Cek public.users yang tersisa
SELECT id, email, full_name, role FROM users ORDER BY created_at;

-- Pastikan jumlahnya sama
SELECT
  (SELECT COUNT(*) FROM auth.users) as auth_users_count,
  (SELECT COUNT(*) FROM users) as public_users_count;
```

---

## Error Prevention untuk Masa Depan

### Fix Kode Delete User di Flutter
Agar error "User not found" tidak muncul lagi, modifikasi `admin_service.dart`:

```dart
static Future<Map<String, dynamic>> deleteUser(String userId) async {
  try {
    debugPrint('Admin: Deleting user - ID: $userId');

    // Delete from users table first
    await _adminClient.from('users').delete().eq('id', userId);

    // Delete from auth - handle jika user tidak ada di auth
    try {
      await _adminClient.auth.admin.deleteUser(userId);
      debugPrint('Admin: Auth user deleted');
    } catch (authError) {
      // User mungkin tidak ada di auth.users, log error tapi lanjutkan
      debugPrint('Admin: Auth user not found (might be already deleted): $authError');
    }

    debugPrint('Admin: User deleted successfully');

    return {
      'success': true,
      'message': 'User deleted successfully',
    };

  } catch (e) {
    debugPrint('Admin: Error deleting user - $e');
    return {
      'success': false,
      'error': 'Failed to delete user: $e',
    };
  }
}
```

---

## Checklist Sebelum Eksekusi

- [ ] Backup data sudah dilakukan
- [ ] UID yang dilindungi sudah dicek ulang
- [ ] Query SELECT sudah dijalankan untuk verifikasi
- [ ] Berapa banyak user yang akan dihapus sudah diketahui
- [ ] Related data (exam results, sessions) sudah dipertimbangkan
- [ ] Akses ke Supabase Dashboard sudah siap

---

## Rollback (Jika Terjadi Kesalahan)

Jika Anda perlu restore dari backup:

```sql
-- Restore auth.users dari backup (perlu file CSV)
-- Ini harus dilakukan via psql command line atau Supabase CLI

-- Contoh via psql:
\copy auth.users(id, email, encrypted_password, email_confirmed_at, created_at, updated_at, raw_user_meta_data) FROM 'auth_users_backup.csv' CSV HEADER
```

**CATATAN:** Restore auth.users lebih rumit karena ada encrypted_password dan trigger. Lebih baik preventif dengan backup yang baik!
