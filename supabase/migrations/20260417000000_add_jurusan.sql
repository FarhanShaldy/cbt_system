-- Migration: Add jurusan, jurusan_subjects tables and classes.jurusan_id FK
-- Created: 2026-04-17
-- Purpose: Mendukung fitur jurusan (program studi) yang bisa diassign ke kelas

-- Tabel jurusan
CREATE TABLE IF NOT EXISTS jurusan (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name        TEXT UNIQUE NOT NULL,
  description TEXT,
  created_at  TIMESTAMPTZ DEFAULT NOW(),
  updated_at  TIMESTAMPTZ DEFAULT NOW()
);

-- Junction many-to-many jurusan ↔ subjects
CREATE TABLE IF NOT EXISTS jurusan_subjects (
  jurusan_id UUID REFERENCES jurusan(id) ON DELETE CASCADE,
  subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
  PRIMARY KEY (jurusan_id, subject_id)
);

-- Tambah FK nullable jurusan_id ke classes
ALTER TABLE classes
  ADD COLUMN IF NOT EXISTS jurusan_id UUID REFERENCES jurusan(id) ON DELETE SET NULL;

-- Indexes untuk FK columns
CREATE INDEX IF NOT EXISTS idx_jurusan_subjects_subject_id ON jurusan_subjects(subject_id);
CREATE INDEX IF NOT EXISTS idx_classes_jurusan_id ON classes(jurusan_id);

-- RLS: jurusan — read semua authenticated, write hanya Admin
ALTER TABLE jurusan ENABLE ROW LEVEL SECURITY;

CREATE POLICY "jurusan_read_authenticated" ON jurusan
  FOR SELECT USING (auth.role() IS NOT NULL);

CREATE POLICY "jurusan_write_admin" ON jurusan
  FOR ALL
  USING (is_current_user_admin())
  WITH CHECK (is_current_user_admin());

-- RLS: jurusan_subjects — sama dengan jurusan
ALTER TABLE jurusan_subjects ENABLE ROW LEVEL SECURITY;

CREATE POLICY "jurusan_subjects_read_authenticated" ON jurusan_subjects
  FOR SELECT USING (auth.role() IS NOT NULL);

CREATE POLICY "jurusan_subjects_write_admin" ON jurusan_subjects
  FOR ALL
  USING (is_current_user_admin())
  WITH CHECK (is_current_user_admin());
