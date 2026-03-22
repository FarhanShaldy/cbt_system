// ══════════════════════════════════════════════════════════════
// FILE   : exam_card.dart
// SECTION: Exam Card
// Fungsi : Card widget per ujian dengan layout responsif
// State  : ExamsState via examsProvider (tidak langsung — data via constructor)
// Methods: 3 navigasi (detail, monitor, edit)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../exams_notifier.dart';

class ExamCard extends StatelessWidget {
  final Map<String, dynamic> exam;
  final bool isSmallScreen;

  const ExamCard({
    super.key,
    required this.exam,
    required this.isSmallScreen,
  });

  @override
  Widget build(BuildContext context) {
    final examId = exam['id'];
    final subject = exam['subjects']?['name'] ?? 'N/A';
    final className = exam['classes']?['name'] ?? 'N/A';
    final gradeLevel = exam['classes']?['grade_level'] ?? '';
    final examType = exam['exam_types']?['name'] ?? 'N/A';
    final questionCount = exam['question_count'] ?? 0;
    final statusDb = exam['status'] ?? 'Draft';
    final statusLabel = ExamsNotifier.getExamStatusLabel(statusDb);
    final statusColor = ExamsNotifier.getStatusColor(statusDb);
    final startTime = ExamsNotifier.formatDateTime(
        exam['start_time']?.toString(), isSmallScreen);

    return Card(
      margin: EdgeInsets.only(bottom: isSmallScreen ? 8.0 : AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () => context.go('/teacher/exams/$examId'),
        child: Padding(
          padding:
              EdgeInsets.all(isSmallScreen ? 10.0 : AppTheme.spacingMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Judul + Status Badge
              Row(
                children: [
                  Expanded(
                    child: Text(
                      exam['title'] ?? 'Tanpa Judul',
                      style:
                          Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: isSmallScreen ? 14 : 16,
                              ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: isSmallScreen ? 6 : 8),
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: isSmallScreen ? 6 : 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: statusColor.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: isSmallScreen ? 10 : 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: isSmallScreen ? 6 : AppTheme.spacingSm),

              // Deskripsi (opsional)
              if (exam['description'] != null &&
                  exam['description'].toString().isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(
                      bottom: isSmallScreen ? 6 : AppTheme.spacingSm),
                  child: Text(
                    exam['description'],
                    style:
                        Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontSize: isSmallScreen ? 12 : 14,
                            ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

              // Row 2: Subject + Class
              Row(
                children: [
                  Icon(Icons.book_outlined,
                      size: isSmallScreen ? 14 : 16,
                      color:
                          Theme.of(context).colorScheme.onSurfaceVariant),
                  SizedBox(width: isSmallScreen ? 3 : 4),
                  Flexible(
                    child: Text(
                      subject,
                      style:
                          Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                                fontSize: isSmallScreen ? 10 : 12,
                              ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: isSmallScreen ? 8 : AppTheme.spacingMd),
                  Icon(Icons.people_outline,
                      size: isSmallScreen ? 14 : 16,
                      color:
                          Theme.of(context).colorScheme.onSurfaceVariant),
                  SizedBox(width: isSmallScreen ? 3 : 4),
                  Flexible(
                    child: Text(
                      '$className (Kelas $gradeLevel)',
                      style:
                          Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                                fontSize: isSmallScreen ? 10 : 12,
                              ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: isSmallScreen ? 6 : AppTheme.spacingSm),

              // Row 3: ExamType + QuestionCount + Schedule (RESPONSIF)
              isSmallScreen
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.category_outlined,
                                size: 14,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                examType,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                        fontSize: 10),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Icon(Icons.help_outline,
                                size: 14,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant),
                            const SizedBox(width: 4),
                            Text(
                              '$questionCount soal',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                      fontSize: 10),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.schedule_outlined,
                                size: 14,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                startTime,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                        fontSize: 10),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Icon(Icons.category_outlined,
                            size: 16,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            examType,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingMd),
                        Icon(Icons.help_outline,
                            size: 16,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(
                          '$questionCount soal',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                  fontSize: 12),
                        ),
                        const Spacer(),
                        Icon(Icons.schedule_outlined,
                            size: 16,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            startTime,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
              SizedBox(height: isSmallScreen ? 6 : AppTheme.spacingSm),

              // Row 4: Tombol Monitor + Edit
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          context.go('/teacher/exams/$examId/monitor'),
                      icon: Icon(Icons.visibility,
                          size: isSmallScreen ? 14 : 16),
                      label: Text('Monitor',
                          style:
                              TextStyle(fontSize: isSmallScreen ? 11 : 14)),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(
                            vertical: isSmallScreen ? 6 : 8),
                      ),
                    ),
                  ),
                  SizedBox(width: isSmallScreen ? 6 : AppTheme.spacingSm),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          context.push('/teacher/exams/$examId/edit'),
                      icon:
                          Icon(Icons.edit, size: isSmallScreen ? 14 : 16),
                      label: Text('Edit',
                          style:
                              TextStyle(fontSize: isSmallScreen ? 11 : 14)),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(
                            vertical: isSmallScreen ? 6 : 8),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
