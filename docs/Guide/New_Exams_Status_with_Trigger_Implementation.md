# 📋 New Exams Status with Trigger Implementation Plan

## 🎯 **Requirement Overview**

### **User Request:**
Saya ingin guru dapat membuat ujian yang mana guru dapat membuat ujian, setelah ujian selesai dibuat guru dapat menentukan status ujian ini:

1. **Status 'Draft':** Hanya guru dan admin yang dapat melihat ujian ini
2. **Status 'Active':** Guru, admin dan siswa dapat melihat ujian ini
3. **Status 'Inactive':** Otomatis terjadi jika `NOW()` melewati `end_time`
4. **Timezone Handling:** Waktu database dalam UTC, client side dalam WIB (UTC+7)

---

## 📊 **Current Database Structure Analysis**

### **Exams Table (Line 57-75):**
```sql
CREATE TABLE IF NOT EXISTS exams (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  description TEXT,
  subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
  class_id UUID REFERENCES classes(id) ON DELETE CASCADE,
  exam_type_id UUID REFERENCES exam_types(id) ON DELETE CASCADE,
  start_time TIMESTAMP WITH TIME ZONE NOT NULL,
  end_time TIMESTAMP WITH TIME ZONE NOT NULL,
  created_by UUID REFERENCES users(id),
  status TEXT DEFAULT 'Active' CHECK (status IN ('Active', 'Inactive', 'Draft')),
  randomize_questions BOOLEAN DEFAULT false,
  show_results_immediately BOOLEAN DEFAULT true,
  max_attempts INTEGER DEFAULT 1,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  CONSTRAINT valid_time_range CHECK (end_time > start_time)
);
```

### **Current Status Values:**
- `('Active', 'Inactive', 'Draft')`
- Default: 'Active'
- Constraint: `CHECK (status IN ('Active', 'Inactive', 'Draft'))`

---

## ❓ **Discussion Q&A**

### **Pertanyaan 1: Status 'Scheduled' Logic**
**Context:** Student dashboard logic menggunakan complex date comparison untuk upcoming exams

**Answer:**
✅ **Tambahkan 'Scheduled' sangat direkomendasikan!**

**Alasan:**
- Student dashboard logic akan lebih clean: `exam.status == 'Scheduled'` daripada complex date comparison
- Memisahkan concerns: Status untuk akses control, date untuk time-based logic
- Lebih scalable jika nanti ada requirement lain

**Impact Analysis:**
- `upcomingExams` logic jadi lebih sederhana: `exam.status == 'Scheduled'`
- Filter lebih intuitive untuk teacher: "Draft", "Scheduled", "Active", "Inactive"
- Tidak akan merusak flow existing, malah memperbaikinya

### **Pertanyaan 2: Automatic Status Change**
**Options:** Database trigger vs Application logic
**Timing:** `NOW() > end_time` vs `NOW() >= end_time`

**Answer:**
✅ **Database Trigger adalah pilihan terbaik!**
✅ **Gunakan `NOW() >= end_time`**

**Alasan:**
- **Reliability:** Independent dari application code
- **Consistency:** Semua aplikasi yang access database dapat benefit yang sama
- **Performance:** Server-side, lebih efisien
- **Atomic:** Terjadi secara real-time saat end_time terlewati

### **Pertanyaan 3: Timezone Strategy**
**Context:** Database UTC, Client WIB conversion needed

**Answer:**
✅ **Pendapat Anda SAMA BENAR!**

**UTC as Single Source of Truth:**
- Database UTC untuk konsistensi
- Client WIB conversion untuk display
- Trigger pakai UTC untuk reliability
- Tidak ada timezone confusion dalam business logic

### **Pertanyaan 4: RLS Policy untuk 'Draft'**
**Question:** Student tidak bisa lihat 'Draft' exams?

**Answer:**
✅ **Benar, student tidak bisa lihat 'Draft'**

**Current RLS Analysis:**
```sql
-- Student RLS sekarang:
WHERE s.user_id = auth.uid() AND s.class_id = exams.class_id
-- Perlu tambahan:
AND exams.status IN ('Active', 'Scheduled')
```

### **Pertanyaan 5: Status 'Scheduled'**
**Answer:**
✅ **Sesuai jawaban #1 - Tambahkan 'Scheduled'**

### **Pertanyaan 6: UI Enhancement**
**Needs:** Tombol Publish/Draft + Extend Time functionality

**Answer:**
✅ **Tombol Publish/Draft + Extend Time direkomendasikan**

**Rekomendasi UI Flow:**
```
Create Exam → Status: Draft → [Publish] → Status: Scheduled → [Start] → Status: Active
                                                    ↓
                                              [Extend Time] jika perlu
```

### **Pertanyaan 7: Redundant Manual Control**
**Needs:** Manual 'Inactive' button untuk safety net

**Answer:**
✅ **Manual 'Inactive' tombol untuk safety net direkomendasikan**

**Logic:**
- Tombol muncul jika `NOW() >= end_time AND status = 'Active'`
- Override capability untuk edge cases
- Safety net jika trigger gagal

---

## 🎯 **Final Implementation Plan**

### **🗄️ Database Changes:**

#### **1. Update Exams Table Constraint:**
```sql
-- Change existing constraint
CHECK (status IN ('Draft', 'Scheduled', 'Active', 'Inactive'))
```

#### **2. Add Auto-Inactive Trigger:**
```sql
-- Function untuk auto-inactive
CREATE OR REPLACE FUNCTION auto_set_inactive_exams()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE exams
  SET status = 'Inactive', updated_at = NOW()
  WHERE status = 'Active' AND NOW() >= end_time;
  RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger yang berjalan setiap menit
CREATE TRIGGER trigger_auto_set_inactive_exams
AFTER INSERT OR UPDATE ON exams
FOR EACH STATEMENT
EXECUTE FUNCTION auto_set_inactive_exams();

-- Atau menggunakan pg_cron untuk scheduled execution
-- SELECT cron.schedule('auto-inactive-exams', '* * * * *', 'SELECT auto_set_inactive_exams();');
```

#### **3. Update RLS Policies:**
```sql
-- Student RLS enhancement
CREATE POLICY "Students can view active and scheduled exams" ON exams
FOR SELECT USING (
  EXISTS (
    SELECT 1 FROM students s
    WHERE s.user_id = auth.uid() AND s.class_id = exams.class_id
  ) AND exams.status IN ('Active', 'Scheduled')
);
```

### **📱 UI/UX Changes:**

#### **1. Teacher Exam Creation:**
- **Default status:** 'Draft'
- **Tombol Actions:**
  - `[Save as Draft]` → Status: 'Draft'
  - `[Publish Now]` → Status: 'Scheduled'
- **Form Fields:**
  - Tambah status dropdown selection
  - Validation untuk start_time dan end_time

#### **2. Teacher Exam Management:**
- **Manual Controls:**
  - `[Set Inactive]` button untuk safety net
  - `[Extend Time]` functionality untuk active exams
  - Status dropdown dengan 4 opsi: 'Draft', 'Scheduled', 'Active', 'Inactive'
- **Conditional Display:**
  - 'Inactive' button muncul jika `NOW() >= end_time AND status = 'Active'`
  - 'Extend Time' button hanya untuk 'Active' exams

#### **3. Student Dashboard:**
- **Simplified Logic:**
  ```dart
  // Sebelumnya (complex):
  final isActive = exam['status']?.toLowerCase() == 'active';
  final isUpcoming = now.isBefore(startTime) && isActive;

  // Setelah (simple):
  final isUpcoming = exam['status'] == 'Scheduled';
  final isActive = exam['status'] == 'Active';
  ```

#### **4. Filter Options:**
- **Teacher Exam List:** Tambah filter 'Scheduled'
- **Status Filter:** Update untuk include 4 status options
- **Student Filters:** Hanya 'Active' dan 'Scheduled' visible

### **🔧 Code Logic Updates:**

#### **1. Filter Implementation:**
```dart
// Update status filter options
_statuses = [
  {'id': 'Semua', 'name': 'Semua'},
  {'id': 'Draft', 'name': 'Draft'},
  {'id': 'Scheduled', 'name': 'Terjadwal'},
  {'id': 'Active', 'name': 'Aktif'},
  {'id': 'Inactive', 'name': 'Tidak Aktif'},
];
```

#### **2. Student Access Control:**
```dart
// Student exam fetching logic
final response = await _supabase
    .from('exams')
    .select('...')
    .in_('status', ['Active', 'Scheduled'])  // Exclude 'Draft'
    .eq('class_id', studentClassId);
```

#### **3. Teacher Exam Creation Flow:**
```dart
// Create exam dengan status selection
Future<void> createExam({
  required Map<String, dynamic> examData,
  String status = 'Draft',  // Default
}) async {
  final examWithStatus = {
    ...examData,
    'status': status,
    'created_by': _supabase.auth.currentUser?.id,
  };

  await _supabase.from('exams').insert(examWithStatus);
}

// Publish exam (Draft → Scheduled)
Future<void> publishExam(String examId) async {
  await _supabase
      .from('exams')
      .update({'status': 'Scheduled'})
      .eq('id', examId);
}

// Start exam (Scheduled → Active)
Future<void> startExam(String examId) async {
  await _supabase
      .from('exams')
      .update({'status': 'Active'})
      .eq('id', examId);
}
```

#### **4. Time Handling:**
```dart
// Tetap gunakan UTC untuk consistency
DateTime utcNow = DateTime.now().toUtc();
DateTime utcEndTime = DateTime.parse(exam['end_time']);

// Convert ke WIB hanya untuk display
DateTime wibEndTime = utcEndTime.add(Duration(hours: 7));

// Check untuk auto-inactive logic
bool shouldBeInactive = utcNow.isAfter(utcEndTime);
```

#### **5. Safety Net Logic:**
```dart
// Check jika exam perlu manual inactive button
bool shouldShowInactiveButton(Map<String, dynamic> exam) {
  final status = exam['status'];
  final endTime = DateTime.parse(exam['end_time']);
  final now = DateTime.now().toUtc();

  return status == 'Active' && now.isAfter(endTime);
}

// Manual inactive override
Future<void> setExamInactive(String examId) async {
  await _supabase
      .from('exams')
      .update({'status': 'Inactive', 'updated_at': DateTime.now().toIso8601String()})
      .eq('id', examId);
}
```

### **⚠️ Migration Strategy:**

#### **1. Existing Data Handling:**
```sql
-- Update existing 'Active' exams based on end_time
UPDATE exams
SET status = CASE
  WHEN NOW() >= end_time THEN 'Inactive'
  WHEN start_time > NOW() THEN 'Scheduled'
  ELSE 'Active'
END
WHERE status = 'Active';
```

#### **2. Rollback Plan:**
```sql
-- Rollback script jika diperlukan
UPDATE exams
SET status = 'Active'
WHERE status IN ('Scheduled', 'Inactive');
```

#### **3. Testing Strategy:**
- **Unit Tests:** Filter logic untuk setiap status
- **Integration Tests:** Complete exam lifecycle
- **UI Tests:** Teacher exam creation flow
- **Timezone Tests:** UTC ↔ WIB conversion accuracy

### **📋 Implementation Checklist:**

#### **Phase 1: Database**
- [ ] Update table constraint
- [ ] Create trigger function
- [ ] Set up trigger/cron job
- [ ] Update RLS policies
- [ ] Migrate existing data

#### **Phase 2: Backend Logic**
- [ ] Update teacher exam service
- [ ] Update student exam service
- [ ] Add status management functions
- [ ] Update filter logic

#### **Phase 3: Frontend UI**
- [ ] Teacher exam creation form
- [ ] Teacher exam management interface
- [ ] Student dashboard updates
- [ ] Filter components updates

#### **Phase 4: Testing & Deployment**
- [ ] Unit testing
- [ ] Integration testing
- [ ] User acceptance testing
- [ ] Production deployment

---

## 🎉 **Expected Benefits**

1. **Better Access Control:** Clear separation of draft vs published exams
2. **Automation:** Reduced manual intervention for exam lifecycle
3. **User Experience:** Intuitive status flow for teachers
4. **Scalability:** Foundation for future exam management features
5. **Timezone Safety:** Consistent UTC-based time handling

---

**Document Created:** ${DateTime.now().toIso8601String()}
**Project:** CBT System - Exams Status Enhancement
**Status:** Planning Complete - Ready for Implementation

---

## 🤖 **AI Assistant Implementation Guide**

### **📋 Quick Reference for Claude Code**

**Context:** This document serves as complete implementation guide for CBT System exams status enhancement with database triggers.

### **🔑 Key Points to Remember:**

1. **Status Flow:** `Draft` → `Scheduled` → `Active` → `Inactive`
2. **Timezone:** UTC in database, WIB for client display
3. **Access Control:** Students only see 'Active' and 'Scheduled'
4. **Auto Logic:** Database trigger handles `Active` → `Inactive` transition
5. **Safety Net:** Manual override available for edge cases

### **🎯 Implementation Order Priority:**
1. **First:** Database changes (triggers, constraints, RLS)
2. **Second:** Backend logic updates (services, filters)
3. **Third:** Frontend UI changes (forms, dashboards)
4. **Last:** Testing and validation

### **⚠️ Critical Considerations:**
- Always backup database before schema changes
- Test trigger timing with actual end_time values
- Verify RLS policies don't break existing functionality
- Maintain UTC consistency throughout the system
- Test timezone conversion thoroughly

### **🔗 Related Files to Update:**
- `lib/services/exam_service.dart` - Status management functions
- `lib/screens/teacher/exam_creation_screen.dart` - Status selection
- `lib/screens/student/student_dashboard_screen.dart` - Simplified logic
- `lib/screens/teacher/exams_screen.dart` - Enhanced filters
- Database migration scripts for existing data

### **🧪 Testing Checklist:**
- [ ] Draft exams not visible to students
- [ ] Scheduled exams visible to all roles
- [ ] Active exams accessible to students
- [ ] Auto-inactive trigger works correctly
- [ ] Manual override functions properly
- [ ] Timezone conversion accurate (UTC ↔ WIB)
- [ ] Filters work with new status values
- [ ] Existing exams migrated correctly

### **🚨 Rollback Triggers:**
If any issues occur during implementation:
1. Check database logs for trigger errors
2. Verify RLS policy permissions
3. Validate timezone conversion logic
4. Test with backup database if needed

### **💡 Pro Tips:**
- Use database functions for status transitions
- Implement proper error handling for edge cases
- Add logging for trigger executions
- Consider adding audit logging for status changes
- Plan for future status extensions if needed

**Use this guide as your primary reference during implementation!** 🎯