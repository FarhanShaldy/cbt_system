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

-- RLS: jurusan — read semua authenticated, write hanya Admin
ALTER TABLE jurusan ENABLE ROW LEVEL SECURITY;

CREATE POLICY "jurusan_read_authenticated" ON jurusan
  FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "jurusan_write_admin" ON jurusan
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE users.id = auth.uid() AND users.role = 'Admin'
    )
  );

-- RLS: jurusan_subjects — sama dengan jurusan
ALTER TABLE jurusan_subjects ENABLE ROW LEVEL SECURITY;

CREATE POLICY "jurusan_subjects_read_authenticated" ON jurusan_subjects
  FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "jurusan_subjects_write_admin" ON jurusan_subjects
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE users.id = auth.uid() AND users.role = 'Admin'
    )
  );
