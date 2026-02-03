# Subject Icon Feature Design

**Date:** 2025-01-31
**Status:** Implemented
**Author:** Claude Code

## Overview

Add visual icons to subjects in the CBT system to improve visual identification and user experience. Icons are displayed as semi-transparent backgrounds in subject cards on the student course screen.

## Requirements

### Functional Requirements

1. Add `icon` column to the `subjects` table in Supabase
2. Store icon names as strings (Material Icons names)
3. Display icons as background elements in subject cards
4. Provide default icon fallback for missing/invalid icon names

### Non-Functional Requirements

- Icons must be visually appealing but not interfere with text readability
- Performance must remain optimal with GridView rendering
- Icons must work across all platforms (mobile, web, desktop)

## Design Decisions

### 1. Storage Approach

**Decision:** Store icon names as strings in database (TEXT, nullable)

**Rationale:**
- Material Icons provides 1000+ built-in icons
- No need to manage image assets
- Consistent appearance across all platforms
- Small storage footprint
- Easy to update

**Icon Name Examples:**
- `'calculate'` → Icons.calculate (Matematika)
- `'menu_book'` → Icons.menu_book (Bahasa)
- `'science'` → Icons.science (Sains)
- `'computer'` → Icons.computer (Komputer)

### 2. Display Location

**Decision:** Only in student course screen grid (`student_course_screen.dart`)

**Rationale:**
- Primary place for subject browsing
- Provides visual differentiation when scanning subjects
- Not needed in detail pages (subject name already visible)

### 3. Visual Design

**Decision:** Icon as background with 0.15 opacity, 80px size

**Rationale:**
- Subtle visual interest without overwhelming content
- Large enough to be recognizable
- Low opacity ensures text remains readable
- Stack layout keeps text centered and prominent

**Visual Layout:**
```
┌─────────────────────┐
│                     │
│    🔬 (opacity 0.15)│  ← Icon background
│                     │
│     FISIKA          │  ← Subject name
│                     │
└─────────────────────┘
```

### 4. Null Handling

**Decision:** Nullable column with default fallback icon

**Rationale:**
- Flexible - can add subjects without icons initially
- Backward compatible with existing subjects
- Fallback to `Icons.subject` for missing/invalid icons

## Database Schema

### Migration

```sql
-- Add icon column to subjects table
ALTER TABLE subjects ADD COLUMN icon TEXT;

-- Add comment for documentation
COMMENT ON COLUMN subjects.icon IS 'Nama icon dari Material Icons untuk representasi visual mata pelajaran (opsional)';
```

### Sample Data Updates

```sql
UPDATE subjects SET icon = 'menu_book' WHERE name = 'Bahasa Indonesia';
UPDATE subjects SET icon = 'translate' WHERE name = 'Bahasa Inggris';
UPDATE subjects SET icon = 'biotech' WHERE name = 'Biologi';
UPDATE subjects SET icon = 'science' WHERE name = 'Fisika';
UPDATE subjects SET icon = 'science' WHERE name = 'Kimia';
UPDATE subjects SET icon = 'computer' WHERE name = 'Komputer';
UPDATE subjects SET icon = 'calculate' WHERE name = 'Matematika';
UPDATE subjects SET icon = 'history_edu' WHERE name = 'Sejarah';
```

## Implementation

### 1. Icon Mapper Utility

**File:** `lib/utils/icon_mapper.dart`

**Purpose:** Convert icon name strings to IconData objects

**Key Features:**
- Static method `getIconFromName(String?)` for easy access
- Static map of common subject icons
- Null safety with fallback to `Icons.subject`
- Debug logging for invalid icon names

**Code Structure:**
```dart
class SubjectIconMapper {
  static IconData getIconFromName(String? iconName) {
    // Returns Icons.subject for null/empty/invalid names
    // Looks up name in _iconMap
    // Returns mapped IconData or fallback
  }

  static const Map<String, IconData> _iconMap = {
    // 60+ common subject icons mapped
  };
}
```

### 2. Service Layer Update

**File:** `lib/services/exam_service.dart`

**Change:** Update `getSubjects()` method to include icon column

```dart
static Future<List<Map<String, dynamic>>> getSubjects() async {
  final response = await _supabase
      .from('subjects')
      .select('id, name, icon')  // Added 'icon'
      .order('name');
  // ...
}
```

### 3. UI Implementation

**File:** `lib/screens/student/student_course_screen.dart`

**Changes:**
1. Import `icon_mapper.dart`
2. Modify `_buildSubjectCard()` to display icon background

**Implementation Details:**
- Extract icon name from subject data
- Use `SubjectIconMapper.getIconFromName()` to get IconData
- Wrap icon in `Opacity(opacity: 0.15)` widget
- Use `Stack` with `Alignment.center` to center icon and text
- Icon size: 80px
- Icon color: `AppTheme.primaryBlue`

**Code:**
```dart
Widget _buildSubjectCard(Map<String, dynamic> subject) {
  final iconName = subject['icon'] as String?;
  final IconData subjectIcon = SubjectIconMapper.getIconFromName(iconName);

  return Card(
    child: Container(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: 0.15,
            child: Icon(subjectIcon, size: 80, color: AppTheme.primaryBlue),
          ),
          Text(subject['name']),
        ],
      ),
    ),
  );
}
```

## Error Handling

### Edge Cases Covered

1. **Null icon value** → Returns `Icons.subject`
2. **Empty string icon** → Returns `Icons.subject`
3. **Invalid icon name** → Returns `Icons.subject`
4. **Typo in icon name** → Returns `Icons.subject`
5. **No subjects** → Existing empty state handler

### Performance Considerations

- Icon mapping is O(1) lookup in static map
- GridView rendering remains efficient
- No additional network calls
- Icon rendering is native Flutter operation

## Icon Mapping Reference

### Academic Subjects

| Category | Icon Names | Material Icon |
|----------|-----------|---------------|
| Mathematics | `calculate`, `functions` | Icons.calculate |
| Sciences | `science`, `biotech`, `psychology` | Icons.science |
| Languages | `menu_book`, `translate`, `import_contacts` | Icons.menu_book |
| Technology | `computer`, `code`, `developer_mode` | Icons.computer |
| Arts | `palette`, `brush`, `music_note` | Icons.palette |
| Sports | `sports_soccer`, `directions_run`, `pool` | Icons.sports_soccer |
| Humanities | `history_edu`, `school`, `account_balance` | Icons.history_edu |
| Religion | `church`, `temple_buddhist`, `mosque` | Icons.church |
| Business | `attach_money`, `trending_up`, `store` | Icons.attach_money |
| Health | `medical_services`, `health_and_safety` | Icons.medical_services |

## Testing Checklist

- [x] Database migration executed successfully
- [x] Sample data updated with icons
- [x] Icon mapper utility created
- [x] Service layer updated to fetch icon column
- [x] UI displays icon background correctly
- [x] Null handling works (default icon shown)
- [x] Invalid icon names handled gracefully
- [x] No new analysis errors introduced
- [ ] Visual testing on mobile device
- [ ] Visual testing on web browser
- [ ] Visual testing on different screen sizes

## Future Enhancements

### Potential Improvements

1. **Icon Picker UI** - Admin interface to visually select icons
2. **Custom Icons** - Support for custom image assets
3. **Color Customization** - Per-subject icon colors
4. **Icon Animations** - Subtle animations on hover/tap
5. **Subject Categories** - Group subjects with similar icon styles
6. **Icon Library Expansion** - Add more subject-specific icons

### Backward Compatibility

- Existing subjects without icons continue to work
- Default icon ensures consistent appearance
- No breaking changes to API or database structure

## Deployment Notes

### Database Migration Required

Run this SQL in Supabase SQL Editor before deploying app update:

```sql
ALTER TABLE subjects ADD COLUMN icon TEXT;
COMMENT ON COLUMN subjects.icon IS 'Nama icon dari Material Icons untuk representasi visual mata pelajaran (opsional)';
```

### Rollback Plan

If issues occur:
1. Icons will simply not display (null values)
2. UI falls back to text-only subject cards
3. No data loss - icon column can be safely dropped

## Success Metrics

- ✅ Icons display correctly for all 8 subjects
- ✅ Null/invalid icons handled gracefully
- ✅ Text remains readable with icon background
- ✅ No performance degradation
- ✅ Code passes static analysis
- ⏳ User acceptance testing pending

## References

- [Flutter Material Icons](https://api.flutter.dev/flutter/material/Icons-class.html)
- [Supabase Schema](../supabase_setup.sql)
- [App Theme](../../lib/theme/app_theme.dart)
