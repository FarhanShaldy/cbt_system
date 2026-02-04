# Task 15 Integration Flow Diagram

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────┐
│                     StudentCourseScreen                            │
│                     (Mata Pelajaran View)                          │
└─────────────────────────────────────────────────────────────────────┘
                                    │
                                    │ initState()
                                    ▼
┌─────────────────────────────────────────────────────────────────────┐
│                      _loadSubjects()                                │
│  ┌────────────────────────────────────────────────────────────┐    │
│  │ 1. Future.wait([                                          │    │
│  │      ExamService.getSubjects(),                            │    │
│  │      ExamService.getSubjectProgressSummary()               │    │
│  │    ])                                                      │    │
│  │                                                           │    │
│  │ 2. Convert progressList to Map:                           │    │
│  │    progressMap[subject_id] = progress_data                │    │
│  │                                                           │    │
│  │ 3. setState(() {                                          │    │
│  │      _subjects = subjects                                 │    │
│  │      _subjectProgress = progressMap  ◄── STORED HERE      │    │
│  │    })                                                     │    │
│  └────────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────┘
                                    │
                                    │ ListView.builder
                                    ▼
┌─────────────────────────────────────────────────────────────────────┐
│                     _buildSubjectCard(subject)                       │
│  ┌────────────────────────────────────────────────────────────┐    │
│  │ 1. Extract subject data:                                   │    │
│  │    - iconName = subject['icon']                            │    │
│  │    - subjectId = subject['id']                             │    │
│  │                                                            │    │
│  │ 2. Lookup progress data:                                   │    │
│  │    progress = _subjectProgress[subjectId] ◄── LOOKUP       │    │
│  │                                                            │    │
│  │ 3. Debug print:                                            │    │
│  │    📊 Subject: {id}, Progress: {status}, Score: {score}    │    │
│  │                                                            │    │
│  │ 4. Build widget tree:                                      │    │
│  │    - Subject icon (left)                                   │    │
│  │    - Subject info (center)                                 │    │
│  │    - _ScoreBadge (right) ◄── REPLACES ARROW ICON          │    │
│  └────────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────┘
                                    │
                                    │ Widget tree
                                    ▼
┌─────────────────────────────────────────────────────────────────────┐
│                        _ScoreBadge Widget                           │
│  ┌────────────────────────────────────────────────────────────┐    │
│  │ INPUT:                                                     │    │
│  │   - score: progress?['average_score']?.toString()          │    │
│  │   - status: progress?['status'] ?? 'not_started'           │    │
│  │                                                            │    │
│  │ LOGIC:                                                     │    │
│  │   if (status == 'not_started')                             │    │
│  │     → Gray badge, display "-"                              │    │
│  │   else if (status == 'all_missed')                         │    │
│  │     → Red badge, display "0"                               │    │
│  │   else if (status == 'has_score' && score != null)         │    │
│  │     if (score >= 80)  → Green badge                       │    │
│  │     if (score >= 75)  → Yellow badge                      │    │
│  │     if (score < 75)   → Red badge                         │    │
│  │                                                            │    │
│  │ OUTPUT:                                                    │    │
│  │   Container with rounded corners                          │    │
│  │   - backgroundColor: based on score/status                 │    │
│  │   - Text: score value or "-" or "0"                        │    │
│  └────────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────┘
```

## Visual Card Layout

```
┌─────────────────────────────────────────────────────────────────────┐
│  [Icon Box]  Subject Name                       [Score Badge]       │
│   (56x56)    "Mata Pelajaran"               (Green 85.5)           │
│              Description text                or                    │
│                                             (Yellow 76.2)          │
│                                             or                    │
│                                             (Red 42.0)             │
│                                             or                    │
│                                             (Gray -)               │
└─────────────────────────────────────────────────────────────────────┘
```

## Example Scenarios

### Scenario 1: High Performing Student
```
Subject: Mathematics
Status: has_score
Average Score: 87.5
┌────────────────────────────────────────────────────┐
│ [📐]  Mathematics                    [Green 87.5] │
│       Mata Pelajaran                             │
└────────────────────────────────────────────────────┘
```

### Scenario 2: Average Performing Student
```
Subject: English
Status: has_score
Average Score: 76.0
┌────────────────────────────────────────────────────┐
│ [📖]  English                      [Yellow 76.0] │
│       Mata Pelajaran                             │
└────────────────────────────────────────────────────┘
```

### Scenario 3: Student Who Needs Improvement
```
Subject: Physics
Status: has_score
Average Score: 62.5
┌────────────────────────────────────────────────────┐
│ [⚛️]  Physics                      [Red 62.5]    │
│       Mata Pelajaran                             │
└────────────────────────────────────────────────────┘
```

### Scenario 4: Student Who Missed All Exams
```
Subject: Chemistry
Status: all_missed
Average Score: null
┌────────────────────────────────────────────────────┐
│ [🧪]  Chemistry                    [Red 0]       │
│       Mata Pelajaran                             │
└────────────────────────────────────────────────────┘
```

### Scenario 5: Student Who Hasn't Taken Exams
```
Subject: Biology
Status: not_started
Average Score: null
┌────────────────────────────────────────────────────┐
│ [🧬]  Biology                      [Gray -]      │
│       Mata Pelajaran                             │
└────────────────────────────────────────────────────┘
```

## Key Implementation Points

### 1. Data Transformation
```dart
// FROM (Array format):
[
  {subject_id: "uuid-1", average_score: 85.5, status: "has_score"},
  {subject_id: "uuid-2", average_score: 76.0, status: "has_score"},
]

// TO (Map format for O(1) lookup):
{
  "uuid-1": {average_score: 85.5, status: "has_score"},
  "uuid-2": {average_score: 76.0, status: "has_score"},
}
```

### 2. Null Safety Chain
```dart
progress?['average_score']?.toString()
│       │                │
│       │                └─> Convert to string if exists
│       └─> Null-safe map access
└─> Null-safe progress object access
```

### 3. Status Fallback
```dart
progress?['status'] ?? 'not_started'
│                  │
│                  └─> Default to 'not_started' if null
└─> Get status if progress exists
```

## Performance Considerations

### Before (Arrow Icon)
- Static widget
- No data lookup
- O(1) rendering

### After (Score Badge)
- One Map lookup: O(1)
- Conditional logic: O(1)
- Dynamic widget: O(1)
- **Total: Still O(1) per card**

### With N Subjects
- Time complexity: O(N)
- Space complexity: O(N) for progress map
- No performance degradation

## Debug Output Example

```
flutter: 📚 [COURSES] Loading subjects...
flutter: ✅ [COURSES] Loaded 5 subjects
flutter: ✅ [COURSES] Loaded 5 progress data
flutter: 📊 [COURSES] Subject: uuid-math, Progress: has_score, Score: 87.5
flutter: 📊 [COURSES] Subject: uuid-english, Progress: has_score, Score: 76.0
flutter: 📊 [COURSES] Subject: uuid-physics, Progress: has_score, Score: 62.5
flutter: 📊 [COURSES] Subject: uuid-chemistry, Progress: all_missed, Score: null
flutter: 📊 [COURSES] Subject: uuid-biology, Progress: not_started, Score: null
```

## Integration Checklist

- ✅ Database RPC function returns correct data structure
- ✅ ExamService method properly invokes RPC
- ✅ _loadSubjects() builds progress map correctly
- ✅ _buildSubjectCard() performs safe lookup
- ✅ _ScoreBadge widget handles all status cases
- ✅ Null safety maintained throughout chain
- ✅ Debug logging provides visibility
- ✅ Widget tree renders without errors
- ✅ Theme colors applied correctly
- ✅ Navigation functionality preserved

## Conclusion

The integration is complete and follows a clean architecture:
1. **Data Layer**: Database RPC function (Task 11)
2. **Service Layer**: ExamService method (Task 12)
3. **State Layer**: _loadSubjects() method (Task 14)
4. **View Layer**: _buildSubjectCard() method (Task 15)
5. **Widget Layer**: _ScoreBadge component (Task 13)

All layers are properly connected and the feature is ready for testing.
