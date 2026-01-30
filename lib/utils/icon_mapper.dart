import 'package:flutter/material.dart';

/// Mapper untuk mengubah string nama icon menjadi IconData
/// Digunakan untuk kolom icon pada tabel subjects
class SubjectIconMapper {

  /// Mapping dari string ke IconData
  static IconData getIconFromName(String? iconName) {
    if (iconName == null || iconName.isEmpty) {
      return Icons.subject; // Icon default jika null
    }

    try {
      // Menggunakan static map untuk mendapatkan IconData dari nama
      // Contoh: 'calculate' -> Icons.calculate
      return _iconMap[iconName] ?? Icons.subject;
    } catch (e) {
      debugPrint('⚠️ Icon "$iconName" tidak ditemukan, menggunakan default');
      return Icons.subject;
    }
  }

  /// Static map untuk icon umum
  static const Map<String, IconData> _iconMap = {
    // Matematika & Sains
    'calculate': Icons.calculate,
    'functions': Icons.functions,
    'science': Icons.science,
    'biotech': Icons.biotech,
    'psychology': Icons.psychology,
    'public': Icons.public,

    // Bahasa & Sastra
    'menu_book': Icons.menu_book,
    'book': Icons.book,
    'auto_stories': Icons.auto_stories,
    'import_contacts': Icons.import_contacts,
    'translate': Icons.translate,

    // Seni & Musik
    'palette': Icons.palette,
    'brush': Icons.brush,
    'color_lens': Icons.color_lens,
    'music_note': Icons.music_note,
    'piano': Icons.piano,
    'theater_comedy': Icons.theater_comedy,

    // Olahraga
    'sports_soccer': Icons.sports_soccer,
    'sports_basketball': Icons.sports_basketball,
    'sports_volleyball': Icons.sports_volleyball,
    'sports_tennis': Icons.sports_tennis,
    'directions_run': Icons.directions_run,
    'sports_martial_arts': Icons.sports_martial_arts,
    'pool': Icons.pool,

    // Teknologi & Komputer
    'computer': Icons.computer,
    'laptop': Icons.laptop,
    'smartphone': Icons.smartphone,
    'memory': Icons.memory,
    'code': Icons.code,
    'developer_mode': Icons.developer_mode,

    // Sosial & Humaniora
    'history_edu': Icons.history_edu,
    'school': Icons.school,
    'geography': Icons.public,
    'account_balance': Icons.account_balance,
    'gavel': Icons.gavel,

    // Agama
    'church': Icons.church,
    'temple_buddhist': Icons.temple_buddhist,
    'mosque': Icons.mosque,

    // Kewirausahaan & Ekonomi
    'attach_money': Icons.attach_money,
    'trending_up': Icons.trending_up,
    'store': Icons.store,
    'work': Icons.work,

    // Kesehatan
    'medical_services': Icons.medical_services,
    'health_and_safety': Icons.health_and_safety,
    'favorite': Icons.favorite,

    // Umum
    'class_': Icons.class_,
    'lightbulb': Icons.lightbulb,
    'star': Icons.star,
    'diamond': Icons.diamond,
  };
}
