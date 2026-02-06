# Teachers Table & Trigger Design

## Overview
Membuat table `teachers` dengan trigger otomatis untuk sinkronisasi dengan table `users` berdasarkan role.

## Table Structure

### teachers
```sql
CREATE TABLE teachers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID UNIQUE NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  full_name TEXT NOT NULL,
  teacher_number TEXT UNIQUE NOT NULL,
  enrolled_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**Kolom:**
- `id`: Primary key UUID auto-generated
- `user_id`: Foreign key ke users.id (unique, satu teacher record per user)
- `full_name`: Copy dari users.full_name untuk query performance
- `teacher_number`: Unique identifier format `TCH` + 7 digit random (contoh: `TCH3847261`)
- `enrolled_at`: Timestamp otomatis saat record dibuat

## Trigger Function

### handle_teacher_sync()
Function yang menangani INSERT, UPDATE, dan DELETE pada table users.

**Logic Flow:**

1. **INSERT (User baru dibuat)**
   - Jika role = 'Teacher' atau 'teacher'
   - Insert record ke teachers dengan teacher_number auto-generated
   - Format: `TCH` + 7 digit random

2. **UPDATE (Role user berubah)**
   - Role berubah **KE** Teacher → Insert ke teachers
   - Role berubah **DARI** Teacher → Delete dari teachers
   - Full name berubah (masih Teacher) → Update full_name di teachers

3. **DELETE (User dihapus)**
   - Teacher record terhapus otomatis via ON DELETE CASCADE

**Error Handling:**
- Auto-regenerate teacher_number jika collision (max 10 attempts)
- Cek eksistensi record sebelum insert (avoid duplicate)
- Handle case-insensitive role ('Teacher', 'teacher')

## Trigger Definition

```sql
CREATE TRIGGER sync_teacher_trigger
AFTER INSERT OR UPDATE ON users
FOR EACH ROW
EXECUTE FUNCTION handle_teacher_sync();

CREATE TRIGGER sync_teacher_delete_trigger
AFTER DELETE ON users
FOR EACH ROW
EXECUTE FUNCTION handle_teacher_sync();
```

## Implementation Date
2025-02-05

## Status
Design approved, ready for implementation
