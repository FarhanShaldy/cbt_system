# 💡 BRAINSTORM: Grafik Statistik Progress Siswa

## 🎯 Konsep

Mengganti card "Rata-rata Nilai" dengan card yang berisi **grafik garis (line chart)** yang menunjukkan progres nilai siswa dari ujian ke ujian berdasarkan `end_time`.

---

## 📊 Visualisasi yang Diinginkan

### **Tampilan Card:**

```
┌─────────────────────────────────────┐
│  📈 Progress Nilai                  │
│                                     │
│     100% ─────────────────────      │
│      80%    ╱──╲                    │
│      60%   ╱    ╲   ╱─╮             │
│      40%  ╱      ╲ ╱   ╲            │
│      20% ╱        ╲      ╲           │
│       0% └────────────────────      │
│          Q1   Q2   Q3   Q4          │
│                                     │
│  Tren: 📈 Meningkat                  │
└─────────────────────────────────────┘
```

---

## 📈 Data yang Ditampilkan

### **Sumbu X (Waktu):**
- Ujian diurutkan berdasarkan `end_time` (terlama → terbaru)
- Label: Quiz 1, Quiz 2, UTS, UAS (atau tanggal singkat)

### **Sumbu Y (Nilai):**
- Persentase nilai (0-100%)
- Grid lines untuk 0%, 50%, 100%

### **Elemen Grafik:**
- **Line** - Menunjukkan tren nilai
- **Points** - Setiap ujian
- **Area fill** - Di bawah garis (opsional, gradient)
- **Trend indicator** - Panah naik/turun + teks

---

## 🎨 Design Options

### **Option 1: Simple Line Chart**
```dart
Card(
  child: Column(
    children: [
      Text('Progress Nilai'),
      SizedBox(height: 100),
      LineChart(
        data: examScores,
        xAxis: examNames,
        yAxis: [0, 50, 100],
      ),
    ],
  ),
)
```
**Kelebihan:**
- ✅ Clean dan simple
- ✅ Mudah dibaca
- ✅ Ringan

**Kekurangan:**
- ⚠️ Kurang detail

### **Option 2: Interactive Line Chart (RECOMMENDED)**
```dart
Card(
  child: Column(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Progress Nilai'),
          _buildTrendIndicator(), // "📈 Meningkat"
        ],
      ),
      SizedBox(height: 120),
      LineChart(
        data: examScores,
        showPoints: true,
        showGrid: true,
        fillColor: gradient,
        onTap: (index) => showExamDetail(exams[index]),
      ),
      Text('Quiz 1 → Quiz 2 → UTS → UAS', style: caption),
    ],
  ),
)
```
**Kelebihan:**
- ✅ Lebih informatif
- ✅ Ada trend indicator
- ✅ Interaktif (tap untuk detail)
- ✅ Label jelas

**Kekurangan:**
- ⚠️ Lebih kompleks

### **Option 3: Mini Sparkline**
```dart
Card(
  child: Row(
    children: [
      Icon(Icons.show_chart),
      SizedBox(width: 16),
      Expanded(
        child: SparklineChart(
          data: examScores,
          height: 40,
          lineColor: primaryColor,
        ),
      ),
      Text('+15%', style: bold), // Tren
    ],
  ),
)
```
**Kelebihan:**
- ✅ Sangat compact
- ✅ Cepat dibaca

**Kekurangan:**
- ⚠️ Kurang detail
- ⚠️ Tidak ada label

---

## 🔧 Implementasi Proposal

### **Step 1: Siapkan Data**

Buat helper method untuk menyiapkan data grafik:

```dart
List<Map<String, dynamic>> _getExamProgressData() {
  if (_recentResults.isEmpty) return [];

  // Sort by completion_time (ascending)
  final sortedResults = List<Map<String, dynamic>>.from(_recentResults);
  sortedResults.sort((a, b) {
    final aTime = DateTime.parse(a['completion_time']);
    final bTime = DateTime.parse(b['completion_time']);
    return aTime.compareTo(bTime);
  });

  // Return simplified data
  return sortedResults.map((result) {
    return {
      'exam_title': _getShortExamTitle(result['exam_title']),
      'percentage': (result['percentage'] ?? 0).toDouble(),
      'date': _formatShortDate(result['completion_time']),
    };
  }).toList();
}

String _getShortExamTitle(String title) {
  // Potong title jika terlalu panjang
  if (title.length > 10) {
    return '${title.substring(0, 8)}...';
  }
  return title;
}

String _formatShortDate(String dateStr) {
  final date = DateTime.parse(dateStr);
  return '${date.day}/${date.month}';
}

Map<String, dynamic> _calculateTrend() {
  if (_recentResults.length < 2) {
    return {'trend': 'stable', 'change': 0};
  }

  // Sort dan ambil first & last
  final sortedResults = List<Map<String, dynamic>>.from(_recentResults);
  sortedResults.sort((a, b) {
    final aTime = DateTime.parse(a['completion_time']);
    final bTime = DateTime.parse(b['completion_time']);
    return aTime.compareTo(bTime);
  });

  final first = (sortedResults.first['percentage'] ?? 0).toDouble();
  final last = (sortedResults.last['percentage'] ?? 0).toDouble();
  final change = last - first;

  if (change > 5) {
    return {'trend': 'up', 'change': change};
  } else if (change < -5) {
    return {'trend': 'down', 'change': change};
  } else {
    return {'trend': 'stable', 'change': change};
  }
}

Widget _buildTrendIndicator() {
  final trendData = _calculateTrend();

  IconData icon;
  Color color;
  String text;

  switch (trendData['trend']) {
    case 'up':
      icon = Icons.trending_up;
      color = AppTheme.materialGreen;
      text = '+${trendData['change'].toStringAsFixed(1)}%';
      break;
    case 'down':
      icon = Icons.trending_down;
      color = AppTheme.materialRed;
      text = '${trendData['change'].toStringAsFixed(1)}%';
      break;
    default:
      icon = Icons.trending_flat;
      color = AppTheme.grey600;
      text = 'Stabil';
  }

  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: color),
      SizedBox(width: 4),
      Text(text, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
    ],
  );
}
```

### **Step 2: Pilih Package Chart**

**Option A: fl_chart (RECOMMENDED)**
```yaml
dependencies:
  fl_chart: ^0.66.0  # Populer, flexible, banyak fitur
```

**Kelebihan:**
- ✅ Paling populer di Flutter
- ✅ Banyak customisation
- ✅ Interaktif (tap, tooltip)
- ✅ Support multiple chart types
- ✅ Good documentation

**Option B: charts_painter**
```yaml
dependencies:
  charts_painter: ^0.3.0  # Lightweight
```

**Kelebihan:**
- ✅ Sangat ringan
- ✅ Simple API

**Option C: Custom Canvas (NO PACKAGE)**
```dart
// Pakai CustomPaint widget
CustomPaint(
  painter: LineChartPainter(data: examScores),
  size: Size(double.infinity, 120),
)
```

**Kelebihan:**
- ✅ No external dependency
- ✅ Full control

**Kekurangan:**
- ⚠️ Harus tulis manual semua logic

---

## 📐 Layout Proposal

### **Layout 1: 2 Rows (2x2 Grid)**

```
Row 1: [Ujian Aktif] [Akan Datang]
Row 2: [Dikerjakan] [📈 Progress Nilai (Full Width)]
```

**Kelebihan:**
- ✅ Chart dapat lebar (lebih mudah dibaca)
- ✅ 4 statistik penting tetap terlihat

### **Layout 2: Tetap 2x2**

```
Row 1: [Ujian Aktif] [Akan Datang]
Row 2: [Dikerjakan] [📈 Progress Mini]
```

**Kelebihan:**
- ✅ Konsisten dengan layout sekarang
- ✅ Compact

**Kekurangan:**
- ⚠️ Chart kecil (kurang detail)

### **Layout 3: Single Row Full Width (RECOMMENDED)**

```
Row 1: [Ujian Aktif] [Akan Datang] [Dikerjakan]
Row 2: [📈 Progress Nilai (Full Width)]
```

**Kelebihan:**
- ✅ Chart LEBAR → Lebih jelas
- ✅ Semua 3 statistik penting di atas
- ✅ Chart jadi fokus utama

---

## 🎨 Mockup Design

### **Full Width Chart (Recommended):**

```
┌─────────────────────────────────────────────────────────────────┐
│  Statistik Cepat                                              │
├─────────────────────────────────────────────────────────────────┤
│  ┌──────────┐  ┌──────────┐  ┌──────────┐                    │
│  │ Ujian    │  │ Akan     │  │ Dikerjakan│                    │
│  │ Aktif: 1 │  │ Datang: 2│  │ 2/4      │                    │
│  └──────────┘  └──────────┘  └──────────┘                    │
├─────────────────────────────────────────────────────────────────┤
│  ┌───────────────────────────────────────────────────────────┐  │
│  │ 📈 Progress Nilai                    📈 +15.3% (Meningkat)│  │
│  │                                                            │  │
│  │  100% ─────────────────────────────────────────           │  │
│  │   80%        ╱──╲                                        │  │
│  │   60%       ╱    ╲   ╱─╮                                  │  │
│  │   40%      ╱      ╲ ╱   ╲                                │  │
│  │   20%     ╱        ╲      ╲                               │  │
│  │    0% ─────────────────────────────                       │  │
│  │       Quiz Kimia → Quiz B.inggris → UTS → UAS            │  │
│  │                                                            │  │
│  └───────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

---

## 🚀 Quick Win Implementation (Tanpa Package)

Jika ingin **TANPA package eksternal**, bisa pakai `CustomPaint`:

```dart
Widget _buildProgressChart() {
  final data = _getExamProgressData();

  if (data.length < 2) {
    return _buildEmptyChart();
  }

  return Card(
    elevation: AppTheme.elevationSm,
    child: Padding(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header dengan trend
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '📈 Progress Nilai',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              _buildTrendIndicator(),
            ],
          ),
          const SizedBox(height: AppTheme.spacingMd),

          // Chart
          SizedBox(
            height: 120,
            child: CustomPaint(
              painter: LineChartPainter(
                data: data,
                color: Theme.of(context).colorScheme.primary,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return _buildXAxisLabels(data, constraints.maxWidth);
                },
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
```

---

## 📊 Decision Matrix

| Aspect | Option 1: fl_chart | Option 2: CustomPaint | Option 3: Mini |
|--------|-------------------|---------------------|---------------|
| **Complexity** | Medium | High | Low |
| **File Size** | +200KB | 0KB | 0KB |
| **Flexibility** | ⭐⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐ |
| **Development Time** | 1-2 hours | 3-4 hours | 30 min |
| **Performance** | Good | Best | Best |
| **Features** | Tooltip, zoom, animation | Basic | Very basic |

---

## 🎯 Rekomendasi

### **Untuk MVP/Quick Start:**
→ **Option 3: Mini Sparkline** (30 min)
- Simple, cepat, minimal code

### **Untuk Production (RECOMMENDED):**
→ **Option 1: fl_chart** (1-2 hours)
- Professional, banyak fitur, populer
- Worth untuk UX yang baik

### **Untuk Custom/Learning:**
→ **Option 2: CustomPaint** (3-4 hours)
- Full control, no dependency, good learning

---

## ❓ Questions untuk User

1. **Mau yang simple atau yang lengkap?**
   - Simple: Mini sparkline
   - Lengkap: fl_chart dengan tooltip, interaktif

2. **Layout yang diinginkan?**
   - Chart full width (recommended)
   - Chart kecil di 2x2 grid

3. **Warna chart?**
   - Ikut theme (primary color)
   - Custom (gradient, warna spesifik)

4. **Fitur tambahan?**
   - Tap untuk lihat detail ujian
   - Show tooltip saat hover/tap
   - Animasi saat load

---

**Created:** 4 Februari 2026
**Status:** Brainstorming, awaiting decision
**Next Step:** Implementasi setelah user pilih option
