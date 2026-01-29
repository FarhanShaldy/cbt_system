# Responsive UI Design for CBT System

**Date:** 2025-01-30
**Author:** Claude Code
**Status:** Design Approved

## Overview

Menambahkan responsive UI capability untuk CBT System agar dapat menyesuaikan tampilan secara otomatis berdasarkan ukuran layar (mobile vs web/desktop), mempertahankan pengalaman pengguna yang baik di kedua platform.

## Requirements

Dari pengembang:
- Sistem CBT perlu UI responsif untuk mobile dan web
- UI yang sudah ada sekarang tetap digunakan untuk mode mobile
- Student dan teacher perlu mobile-friendly dan juga web-friendly
- Admin tetap fokus web tapi responsive untuk berbagai ukuran layar desktop

## Target Platforms

### Mobile (< 768px)
- **Primary:** Smartphone (Portrait & Landscape)
- Devices: Phones, small tablets
- Navigation: Bottom navigation bar
- Layout: Single column, full-width components

### Web/Desktop (≥768px)
- **Primary:** Desktop computers, laptops, tablets
- Navigation: Sidebar navigation (left, fixed 240px)
- Layout: Multi-column grids, data tables, max-width containers
- All roles: Student, Teacher, Admin use sidebar

## Responsive Strategy

### Approach: **Hybrid Layout with Breakpoint**

**Breakpoint:** 768px (standard tablet boundary)

```
Mobile (< 768px)          Web/Desktop (≥768px)
┌─────────────┐          ┌──────────────────────┐
│ Bottom Nav  │          │ Sidebar (240px)      │
│ 5 tabs      │          │ Main Content          │
│ Single col  │          │ Multi-col grids       │
│ Touch       │          │ Data tables           │
└─────────────┘          └──────────────────────┘
```

### Key Design Principles

1. **Progressive Enhancement**: Mobile-first, enhanced for web
2. **Content Priority**: Focus on content availability, not visual perfection
3. **Touch-Friendly Mobile**: Min 48px tap targets, bottom navigation
4. **Professional Web**: Sidebar navigation, data density, readability
5. **Consistent Theming**: AppTheme minimalis blue across all platforms

## Architecture

### Files to Create

1. `lib/widgets/responsive_layout_wrapper.dart` - Layout builder wrapper
2. `lib/widgets/app_sidebar.dart` - Sidebar navigation component

### Files to Modify

1. `lib/screens/student/*` - Wrap all with ResponsiveLayoutWrapper
2. `lib/screens/teacher/*` - Wrap all with ResponsiveLayoutWrapper
3. `lib/screens/admin/*` - Wrap all with ResponsiveLayoutWrapper

### Component Structure

```
ResponsiveLayoutWrapper
├── LayoutBuilder (checks max width)
├── Mobile Child (< 768px)
│   └── Original screen with bottom navigation
└── Web Child (≥ 768px)
    ├── AppSidebar (left, 240px, role-based menus)
    └── Main Content
        └── MaxWidthContainer (1200px, centered)
```

## UI/UX Design by Platform

### Student Screens

**Mobile (< 768px):**
```
┌─────────────────────────────┐
│ [🏠][📝][📚][📊][👤]    │ Bottom Nav
├─────────────────────────────┤
│                             │
│  ┌──────────┐ ┌──────────┐  │
│  │ Kimia   │ │ Fisika   │  │ 2 cols
│  └──────────┘ └──────────┘  │
│  ┌──────────┐ ┌──────────┐  │
│  │ Bio     │ │ Sejarah  │  │
│  └──────────┘ └──────────┘  │
└─────────────────────────────┘
```

**Web (≥768px):**
```
┌──────────┬────────────────────────────────────────┐
│ SIDEBAR   │ Main Content (max-width 1200px)     │
│  240px    │                                    │
│ [🏠] Das  │ ┌─────┐┌─────┐┌─────┐┌─────┐┌─────┐│
│ [📝] Uj   │ │Kim  │Fis  │Bio  │Sej  │Mat  ││ 4 cols
│ [📚] Mat  │ │ ia  │ika  │logi │arah |emat ││
│ Pel     │ └─────┘└─────┘└─────┘└─────┘└─────┘│
│ [📊] Has  │                                    │
│ [👤] Prof│ ┌────────────────────────────────┐│
│          │ │ Recent Results / Statistics     ││
│          │ └────────────────────────────────┘│
└──────────┴────────────────────────────────────┘
```

### Teacher Screens

**Mobile (< 768px):**
- Bottom navigation dengan 3 tabs
- Dashboard cards ringkas
- Exam list simplified
- Monitoring mode available

**Web (≥768px):**
- Sidebar with menu: Dashboard, Ujian, Bank Soal, Hasil, Profile
- Data tables with more columns
- Detailed dashboard with charts/statistics
- Full exam management capabilities

### Admin Screens

**Mobile (< 768px):**
- **NOT RECOMMENDED** - Admin should use desktop/tablet
- Fallback: Bottom nav with limited functionality
- Warning message: "Untuk pengalaman terbaik, gunakan desktop"

**Web (≥768px):**
- Sidebar with menu: Dashboard, Users, Classes, Ujian, Questions, Settings
- Data tables with pagination
- Management interfaces
- System configuration

## Component Specifications

### 1. ResponsiveLayoutWrapper

**Purpose:** Wrapper widget yang memilih layout berdasarkan breakpoint

**Code:**
```dart
class ResponsiveLayoutWrapper extends ConsumerWidget {
  final UserRole role;
  final Widget mobileChild;
  final Widget webChild;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return mobileChild;  // Mobile: Bottom navigation
        } else {
          return webChild;    // Web: Sidebar layout
        }
      },
    );
  }
}
```

**Usage:**
```dart
ResponsiveLayoutWrapper(
  role: UserRole.teacher,
  mobileChild: TeacherDashboardMobile(),
  webChild: TeacherDashboardWeb(),
)
```

### 2. AppSidebar

**Purpose:** Sidebar navigation untuk web mode

**Specs:**
- Width: 240px (fixed)
- Background: `AppTheme.navyDarkGray`
- Logo at top
- Menu items based on role
- User info at bottom
- Selected item highlighted

**Student Menu:**
- Dashboard (icon: `Icons.dashboard`)
- Ujian (icon: `Icons.quiz`)
- Mata Pelajaran (icon: `Icons.menu_book`)
- Hasil (icon: `Icons.assessment`)
- Profile (icon: `Icons.person`)

**Teacher Menu:**
- Dashboard (icon: `Icons.dashboard`)
- Ujian (icon: `Icons.quiz`)
- Bank Soal (icon: `Icons.edit_note`)
- Hasil (icon: `Icons.assessment`)
- Profile (icon: `Icons.person`)

**Admin Menu:**
- Dashboard (icon: `Icons.dashboard`)
- Users (icon: `Icons.people`)
- Classes (icon: `Icons.school`)
- Ujian (icon: `Icons.quiz`)
- Questions (icon: Icons.quiz)
- Settings (icon: `Icons.settings`)
- Profile (icon: `Icons.person`)

**Click Behavior:**
- Tap item → `context.go(route)`
- Highlight item aktif
- Menu item: Hover effect

### 3. MaxWidthContainer

**Purpose:** Container yang membatasi lebar konten di web agar rapi

**Specs:**
- Max-width: 1200px
- Alignment: `Alignment.topCenter`
- Padding: 24px
- Background: `AppTheme.lightGray` atau `AppTheme.surface`
- Full height: Content takes available height

### 4. Responsive Grid

**Student Course Grid:**
```dart
// Mobile: 2 columns, Web: 3-4 columns
GridView.builder(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: _getCrossAxisCount(context),
    childAspectRatio: 1.0,
  ),
)

int _getCrossAxisCount(BuildContext context) {
  double width = MediaQuery.of(context).size.width;
  if (width < 600) return 2;
  if (width < 900) return 3;
  return 4;
}
```

**Cards:**
- Mobile: Full width, no max-width
- Web: Max-width 400px per card, centered

## Navigation Structure

### Mobile Navigation (All Roles)

**Student:**
- Dashboard (0), Ujian (1), Mata Pelajaran (2), Hasil (3), Profile (4)

**Teacher:**
- Dashboard (0), Ujian (1), Hasil (2)

**Admin:**
- Dashboard (0), Users (1), Classes (2), Ujian (3), Questions (4), Settings (5)

### Web Navigation (All Roles)

**Sidebar Menu:**
- Role-specific menu items (see AppSidebar above)
- Click → Navigate with `context.go(route)`
- Active menu item highlighted

**Navigation Calls:**
- Same routes used for mobile and web
- Route logic: `/student/dashboard`, `/teacher/dashboard`, etc.
- Only layout changes, routes remain consistent

## Implementation

### Phase 1: Foundation Components

**Task 1.1:** Create `lib/widgets/responsive_layout_wrapper.dart`
- LayoutBuilder with 768px breakpoint
- Accept role, mobileChild, webChild
- Return appropriate child based on width

**Task 1.2:** Create `lib/widgets/app_sidebar.dart`
- Container 240px wide, navy dark gray background
- Logo at top (CBT System text)
- Role-based menu items builder
- User info at bottom
- Highlight active menu item
- Click handlers using GoRouter

### Phase 2: Student Screens

**Task 2.1:** Update student screens with ResponsiveLayoutWrapper
- `student_dashboard_screen.dart` → Wrap with wrapper
- `student_course_screen.dart` → Wrap with wrapper
- `student_subject_detail_screen.dart` → Wrap with wrapper
- `exam_list_screen.dart` → Wrap with wrapper
- `student_results_screen.dart` → Wrap with wrapper
- `exam_result_screen.dart` → Wrap with wrapper (keep full screen for taking exam)
- `student_result_detail_screen.dart` → Wrap with wrapper

**Task 2.2:** Create web variants for student screens
- Adjust grid: 2 → 3-4 columns with `MediaQuery`
- Add MaxWidthContainer for content
- Cards with max-width 400px
- Center content horizontally

**Task 2.3:** Bottom navigation logic
- Keep existing bottom navigation for mobile
- Hide bottom navigation when in web mode (handled by wrapper)

### Phase 3: Teacher Screens

**Task 3.1:** Update teacher screens with ResponsiveLayoutWrapper
- `dashboard_screen.dart` → Wrap with wrapper
- `exams_screen.dart` → Create web variant
- `exam_creation_screen.dart` → Create web variant
- `exam_monitor_screen.dart` → Create web variant
- `results_screen.dart` → Create web variant

**Task 3.2:** Create web variants for teacher screens
- Sidebar navigation
- Data tables with more columns
- Dashboard with detailed stats/charts
- Full exam management interface

**Task 3.3:** Remove bottom nav on web
- Bottom nav hidden automatically by wrapper
- Sidebar replaces bottom navigation

### Phase 4: Admin Screens

**Task 4.1:** Update admin screens with ResponsiveLayoutWrapper
- All admin screens wrapped
- Only web-optimized variants (mobile fallback with warning)

**Task 4.2:** Create web variants for admin screens
- Sidebar navigation
- Data tables with pagination
- Management interfaces
- System settings

### Phase 5: Testing

**Task 5.1:** Unit Tests
- ResponsiveLayoutWrapper tests
- AppSidebar menu tests per role
- Grid breakpoint tests

**Task 5.2:** Widget Tests
- Mobile layout rendering
- Web layout rendering
- Transition between layouts

**Task 5.3:** Manual Tests
- Test on actual devices (mobile phone, tablet, desktop)
- Browser resize testing (chrome device emulator)
- Navigation testing for all roles
- Performance testing

## Data Flow

### Responsive Detection Flow

```
1. Screen → ResponsiveLayoutWrapper
2. LayoutBuilder checks constraints.maxWidth
3. If < 768px → Return mobileChild
4. If ≥ 768px → Return webChild
5. WebChild → Scaffold with AppSidebar + Content
```

### Navigation Flow

**Mobile:**
```
User taps bottom nav → setState(index) → context.go(route)
```

**Web:**
```
User taps sidebar menu → context.go(route)
→ AppSidebar rebuild → Update highlight
```

### Role Detection

```
AuthProvider → Role detected
ResponsiveLayoutWrapper receives role
→ Pass to AppSidebar
→ AppSidebar builds menu based on role
```

## Error Handling

### Edge Cases

**1. Window Resize During Use**
- LayoutBuilder automatically rebuilds on resize
- State preserved using Riverpod
- Smooth transition no data loss

**2. Breakpoint Transition**
- At exactly 768px may flicker briefly
- Acceptable tradeoff for simplicity
- Could add hysteresis buffer (e.g., 768px ± 20px) if needed

**3. Admin on Mobile Device**
- Show warning: "Untuk pengalaman terbaik, gunakan desktop"
- Allow access but with limitations
- Bottom nav with admin menu

**4. Role Loading State**
- AppSidebar shows loading skeleton if role unknown
- Fallback to default menu items
- Rebuilds when role determined

**5. Content Overflow**
- MaxWidthContainer prevents content too wide
- Horizontal scroll for very wide tables
- Vertical scroll within main content area

## Theme Compliance

All responsive components use **AppTheme** constants:

- Colors: `primaryBlue`, `navyDarkGray`, `lightGray`, `pureWhite`
- Spacing: `spacingXs` to `spacingXxl`
- Border radius: `radiusSm` to `radiusXl`
- Typography: TextTheme from theme
- Elevation: `elevationSm`, `elevationMd`, etc.

**Sidebar Theme:**
- Background: `AppTheme.navyDarkGray` (dark, professional)
- Text: White/light gray for contrast
- Active menu: `primaryBlue` background or underline
- Hover effects: Subtle color changes

## Testing

### Manual Testing Checklist

**Mobile (< 768px) - All Roles:**
- [ ] Bottom navigation visible with correct tabs per role
- [ ] Tap navigation works correctly
- [ ] Single column layout
- [ ] Touch targets min 48px
- [ ] No sidebar visible

**Web (≥768px) - All Roles:**
- [ ] Sidebar visible on left (240px)
- [ ] Menu items correct for role
- [ ] Click navigation works
- [ ] Main content centered with max-width 1200px
- [ ] No bottom navigation visible
- [ ] Grid adjusts column count (2→3→4)

**Tablet (768px - 1024px):**
- [ ] Sidebar appears (web mode)
- [ ] Grid shows 3 columns
- [ ] Touch still works if touchscreen

**Desktop (>1024px):**
- [ ] Sidebar appears (web mode)
- [ ] Grid shows 4 columns
- - Mouse navigation primary

**Resize Testing:**
- [ ] Shrink browser window → web → mobile transition at 768px
- [ ] Expand browser window → mobile → web transition at 768px
- [ ] No broken layouts during transition

### Browser Testing

- Chrome DevTools Device Mode (Mobile, Tablet, Desktop)
- Firefox Responsive Design Mode
- Safari Technology Preview
- Edge DevTools Device Simulation

## Performance Considerations

**Optimizations:**
- Use `const` widgets where possible
- Avoid rebuilding entire tree unnecessarily
- Use `LayoutBuilder` instead of `MediaQuery` for structural changes
- Cache role-based menus
- Lazy load heavy components

**Critical Rendering Path:**
1. App starts → Auth check → Role detected
2. Route accessed → ResponsiveLayoutWrapper checks width
3. Appropriate child built (mobile/web)
4. User sees appropriate navigation & layout

## Dependencies

**No new dependencies required!**

Uses existing Flutter & Supabase packages:
- `flutter` - LayoutBuilder, MediaQuery
- `flutter_riverpod` - State management
- `go_router` - Navigation
- `app_theme.dart` - Theming (already exists)

## Notes

- **Breakpoint Choice:** 768px is standard tablet boundary
- **Max-width 1200px:** Optimal readability for content
- **Sidebar Width:** 240px is standard Material Design
- **Bottom Nav on Web:** Hidden completely to avoid confusion
- **Transition:** Smooth automatic via LayoutBuilder rebuild
- **State:** No special state needed, layout determined by screen width
- **Accessiblity:** Sidebar and bottom nav both WCAG compliant

## Future Enhancements (NOT in scope)

- Collapsible sidebar for web
- Dark mode toggle for web
- Custom breakpoint settings
- Tablet-specific layouts (768px - 1024px)
- Persist user's layout preference
- Keyboard shortcuts for web navigation
- PWA install prompts for mobile
