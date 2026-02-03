# Subject Detail Icon Background Design

**Date:** 2025-01-31
**Status:** Implemented
**Author:** Claude Code

## Overview

Add icon background to subject detail screen (`student_subject_detail_screen.dart`) to improve visual identity and branding. Icon displays as a fixed watermark behind the scrollable exam list.

## Requirements

### Functional Requirements

1. Display subject icon as background on detail screen
2. Icon must remain fixed (sticky) when user scrolls exam list
3. Icon size must be responsive to screen width
4. Icon must be subtle (very low opacity) to not interfere with readability

### Non-Functional Requirements

- Icon must not affect scroll performance
- Icon must work across all platforms (mobile, web, desktop)
- Graceful fallback for missing/invalid icons
- Consistent with existing subject icon system

## Design Decisions

### 1. Position & Behavior

**Decision:** Fixed/sticky background at center of screen

**Rationale:**
- Provides consistent visual anchor
- Doesn't compete with scrollable content
- Creates subtle watermark effect
- Most elegant and unobtrusive placement

### 2. Icon Size

**Decision:** Responsive (12% of screen width, clamped 200-400px)

**Rationale:**
- Large enough to be visible as background element
- Proportional to screen size
- Minimum 200px ensures visibility on mobile
- Maximum 400px prevents overwhelming on large screens

**Size Calculation:**
```dart
double calculatedSize = screenWidth * 0.12;
return calculatedSize.clamp(200.0, 400.0);
```

| Screen Width | Calculated (12%) | Final Size |
|--------------|------------------|------------|
| 360px (Mobile) | 43.2px | 200px (min) |
| 600px (Mobile) | 72px | 200px (min) |
| 900px (Tablet) | 108px | 200px (min) |
| 1200px (Desktop) | 144px | 200px (min) |
| 1600px (Desktop) | 192px | 200px (min) |
| 2000px+ (Large) | 240px+ | 240-400px |

### 3. Opacity

**Decision:** 0.07 (7% opacity)

**Rationale:**
- Very subtle to not interfere with exam cards
- More visible than 3-5% for clear subject identity
- Less than 15% (used in grid cards) because this is full-page background
- Ensures white exam cards remain readable

### 4. Positioning

**Decision:** Center-Center (horizontal and vertical)

**Rationale:**
- Most elegant and symmetrical
- Creates clear focal point
- Exam cards scroll evenly around it
- Consistent with minimalist design principles

## Implementation

### State Management

**Add state variable:**
```dart
class _StudentSubjectDetailScreenState extends ConsumerState<StudentSubjectDetailScreen> {
  List<Map<String, dynamic>> _exams = [];
  String _subjectName = 'Mata Pelajaran';
  String _subjectIcon = 'subject'; // ← NEW
  bool _isLoading = true;
  String? _errorMessage;
```

### Data Loading

**Update `_loadExams()` to capture icon:**
```dart
if (exams.isNotEmpty) {
  final subject = exams[0]['subjects'];
  if (subject != null) {
    if (mounted) {
      setState(() {
        _subjectName = subject['name'] ?? 'Mata Pelajaran';
        _subjectIcon = subject['icon'] as String? ?? 'subject'; // ← NEW
      });
    }
  }
}
```

### Helper Method

**Add responsive size calculator:**
```dart
double _getBackgroundIconSize(BuildContext context) {
  final double screenWidth = MediaQuery.of(context).size.width;
  final double calculatedSize = screenWidth * 0.12;
  return calculatedSize.clamp(200.0, 400.0);
}
```

### UI Structure

**Wrap body with Stack:**
```dart
body: Stack(
  children: [
    // Layer 1: Icon Background (Fixed)
    Positioned.fill(
      child: Center(
        child: Opacity(
          opacity: 0.07,
          child: Icon(
            SubjectIconMapper.getIconFromName(_subjectIcon),
            size: _getBackgroundIconSize(context),
            color: AppTheme.primaryBlue,
          ),
        ),
      ),
    ),
    // Layer 2: Content (Scrollable)
    RefreshIndicator(
      onRefresh: _loadExams,
      child: _buildBody(),
    ),
  ],
),
```

### Visual Layers

```
┌─────────────────────────────────┐
│  AppBar (subject name)          │
├─────────────────────────────────┤
│ ┌─────────────────────────────┐ │
│ │                             │ │
│ │         🔬 (7% opacity)     │ │ ← Fixed background
│ │         (center)            │ │
│ │                             │ │
│ │  ┌──────────────────────┐  │ │
│ │  │ Exam Card 1          │  │ │ ← Scrolls OVER
│ │  └──────────────────────┘  │ │    the icon
│ │  ┌──────────────────────┐  │ │
│ │  │ Exam Card 2          │  │ │
│ │  └──────────────────────┘  │ │
│ │         ...                │ │
│ └─────────────────────────────┘ │
└─────────────────────────────────┘
```

## Error Handling

### Edge Cases Covered

1. **Icon is null** → `SubjectIconMapper` returns `Icons.subject`
2. **Empty exam list** → Icon still displays (from subject data)
3. **Loading error** → Icon still displays (set before load)
4. **Invalid icon name** → Fallback to `Icons.subject`

### Graceful Degradation

- Icon never causes crash
- Default icon always available
- Icon presence doesn't affect functionality
- Exam cards remain fully readable

## Performance Considerations

### Rendering

- Icon is single static widget
- No rebuilds during scroll
- `Positioned.fill` is efficient
- Opacity operation is GPU-accelerated

### Scroll Performance

- Icon is in separate Stack layer
- Doesn't participate in scroll layout
- No impact on ListView performance
- `RefreshIndicator` works normally

### Memory

- Single icon instance
- No additional assets loaded
- Uses existing `SubjectIconMapper`
- Minimal memory footprint

## Files Modified

### `lib/screens/student/student_subject_detail_screen.dart`

**Changes:**
1. Import `icon_mapper.dart`
2. Add `_subjectIcon` state variable
3. Update `_loadExams()` to capture icon
4. Add `_getBackgroundIconSize()` helper method
5. Wrap `body` with Stack for background layer

**Lines affected:** ~20 lines changed/added

## Testing Checklist

- [x] Design documented
- [x] Implementation planned
- [ ] Icon displays correctly on mobile (360px+)
- [ ] Icon displays correctly on tablet
- [ ] Icon displays correctly on desktop
- [ ] Icon remains fixed during scroll
- [ ] Icon doesn't interfere with card readability
- [ ] Null icon handled gracefully
- [ ] Invalid icon name handled gracefully
- [ ] Scroll performance not affected
- [ ] Works on all three platforms (iOS, Android, Web)

## Future Enhancements

### Potential Improvements

1. **Parallax Effect** - Icon moves at different speed than content
2. **Animation** - Subtle fade-in when screen loads
3. **Multiple Icons** - Pattern/tiled background instead of single icon
4. **Color Themes** - Icon color based on subject category
5. **Interactive** - Icon responds to scroll position

### Backward Compatibility

- No breaking changes
- Works with existing data
- Graceful fallback for missing icons
- No migration needed

## Design Consistency

This feature maintains consistency with the existing CBT system design:

### Consistent With:
- Subject grid icon system (same `SubjectIconMapper`)
- Minimalist blue theme
- Responsive design patterns
- Graceful error handling

### Follows Principles:
- YAGNI (You Aren't Gonna Need It) - Simple implementation
- DRY (Don't Repeat Yourself) - Reuses existing mapper
- Progressive Enhancement - Works without icon, better with icon

## References

- [Subject Icon Feature Design](./2025-01-31-subject-icon-feature-design.md)
- [Subject Icon Implementation](../../lib/utils/icon_mapper.dart)
- [App Theme](../../lib/theme/app_theme.dart)
