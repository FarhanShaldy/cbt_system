// ══════════════════════════════════════════════════════════════
// FILE   : question_parser.dart
// Fungsi : Shared parsing logic untuk soal dari file .txt / .docx
//          Digunakan oleh exam_creation dan exam_edit
// ══════════════════════════════════════════════════════════════

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:archive/archive.dart';

/// Deteksi apakah [line] adalah header seksi soal.
/// Return: 'mc', 'essay', 'auto', atau null (bukan header).
String? detectSectionHeader(String line) {
  final trimmed = line.trim();
  if (trimmed.isEmpty) return null;
  if (RegExp(r'^\d').hasMatch(trimmed)) return null;

  final lower = trimmed.toLowerCase();

  if (lower.contains('pilihan ganda') ||
      lower.contains('multiple choice') ||
      lower.contains('---mc---') ||
      lower.contains('---multiple choice---')) {
    return 'mc';
  }

  if (lower.contains('uraian') ||
      lower.contains('essay') ||
      lower.contains('---essay---')) {
    return 'essay';
  }

  if (RegExp(r'^[a-z\d\s\.\:\-]{0,5}soal[a-z\d\s\.\:\-]{0,20}$')
      .hasMatch(lower)) {
    return 'auto';
  }

  return null;
}

/// Parse konten soal → map 'mc' dan 'essay'.
Map<String, List<Map<String, dynamic>>> parseQuestionsRaw(String content) {
  final result = <String, List<Map<String, dynamic>>>{
    'mc': [],
    'essay': [],
  };

  try {
    final lines = content.split('\n');
    String currentSection = 'auto';
    int currentQuestionNum = 0;
    Map<String, dynamic>? currentQuestion;
    List<String> currentOptions = [];

    void flushCurrentQuestion() {
      if (currentQuestion == null) return;
      if (currentSection == 'mc') {
        if (currentOptions.isNotEmpty) {
          currentQuestion!['options'] = List<String>.from(currentOptions);
          result['mc']!.add(currentQuestion!);
        } else {
          debugPrint('[QuestionParser] Soal MC nomor '
              '${currentQuestion!['question_number']} tidak memiliki pilihan — dilewati.');
        }
      } else if (currentSection == 'essay') {
        result['essay']!.add(currentQuestion!);
      } else if (currentSection == 'auto') {
        if (currentOptions.isNotEmpty) {
          currentQuestion!['question_type'] = 'MultipleChoice';
          currentQuestion!['options'] = List<String>.from(currentOptions);
          result['mc']!.add(currentQuestion!);
        } else {
          currentQuestion!['question_type'] = 'Essay';
          result['essay']!.add(currentQuestion!);
        }
      }
      currentQuestion = null;
      currentOptions = [];
    }

    for (var line in lines) {
      line = line.trim();

      final detectedSection = detectSectionHeader(line);
      if (detectedSection != null) {
        flushCurrentQuestion();
        currentSection = detectedSection;
        continue;
      }

      if (line.isEmpty) continue;

      if (currentSection == 'mc' || currentSection == 'auto') {
        final questionMatch = RegExp(r'^(\d+)[\.\)]\s*(.+)').firstMatch(line);
        if (questionMatch != null) {
          flushCurrentQuestion();
          currentQuestionNum = int.parse(questionMatch.group(1)!);
          currentQuestion = {
            'question_number': currentQuestionNum,
            'question_type': 'MultipleChoice',
            'question_text': questionMatch.group(2)!.trim(),
            'points': 1,
          };
        } else if (currentQuestion != null) {
          final optionMatch =
              RegExp(r'^([a-dA-D])[\.\)]\s*(.+)').firstMatch(line);
          if (optionMatch != null) {
            currentOptions.add(optionMatch.group(2)!.trim());
          }
        }
      } else if (currentSection == 'essay') {
        final questionMatch = RegExp(r'^(\d+)[\.\)]\s*(.+)').firstMatch(line);
        if (questionMatch != null) {
          flushCurrentQuestion();
          currentQuestionNum = int.parse(questionMatch.group(1)!);
          currentQuestion = {
            'question_number': currentQuestionNum,
            'question_type': 'Essay',
            'question_text': questionMatch.group(2)!.trim(),
            'points': 1,
          };
        }
      }
    }

    flushCurrentQuestion();
  } catch (e) {
    debugPrint('[QuestionParser] Error in parseQuestionsRaw: $e');
  }

  return result;
}

/// Parse konten kunci jawaban → map 'mc' dan 'essay'.
Map<String, Map<int, String>> parseAnswersRaw(String content) {
  final result = <String, Map<int, String>>{
    'mc': {},
    'essay': {},
  };

  try {
    final lines = content.split('\n');
    String currentSection = 'mc';
    bool hasSeenHeader = false;

    for (var line in lines) {
      line = line.trim();

      final detectedSection = detectSectionHeader(line);
      if (detectedSection != null && detectedSection != 'auto') {
        currentSection = detectedSection;
        hasSeenHeader = true;
        continue;
      }

      if (line.isEmpty) continue;

      final answerMatch = RegExp(r'^(\d+)[\.\)]\s*(.+)').firstMatch(line);
      if (answerMatch != null) {
        final questionNum = int.parse(answerMatch.group(1)!);
        final answer = answerMatch.group(2)!.trim();

        if (currentSection == 'mc') {
          result['mc']![questionNum] = answer.toLowerCase();
        } else if (currentSection == 'essay') {
          result['essay']![questionNum] = answer;
        }
      }
    }

    if (!hasSeenHeader && result['mc']!.isNotEmpty) {
      debugPrint('[QuestionParser] Kunci jawaban tanpa header — semua jawaban '
          'diperlakukan sebagai MC (fallback).');
    }
  } catch (e) {
    debugPrint('[QuestionParser] Error in parseAnswersRaw: $e');
  }

  return result;
}

/// Baca konten file sebagai String (support mobile File & web Uint8List).
Future<String> readFileContent(
    File? file, Uint8List? bytes, String fileName) async {
  if (fileName.endsWith('.docx')) {
    final docxBytes = bytes ?? await file!.readAsBytes();
    return extractTextFromDocx(docxBytes);
  }
  if (bytes != null) return String.fromCharCodes(bytes);
  return await file!.readAsString();
}

/// Parse konten soal + jawaban → map 'mc' dan 'essay' siap pakai.
Map<String, List<Map<String, dynamic>>> parseQuestionsContent(
    String questionsContent, String? answersContent) {
  final parsedQuestions = parseQuestionsRaw(questionsContent);
  final parsedAnswers = answersContent != null
      ? parseAnswersRaw(answersContent)
      : <String, Map<int, String>>{'mc': {}, 'essay': {}};

  // Merge jawaban ke soal MC
  final mcQuestionsWithAnswers = <Map<String, dynamic>>[];
  final mcAnswersMap = parsedAnswers['mc'] ?? {};
  for (var q in (parsedQuestions['mc'] ?? [])) {
    final optionsList = q['options'] as List<String>? ?? [];
    final correctAnswerLetter =
        mcAnswersMap[q['question_number'] as int] ?? '';
    final formattedOptions = <Map<String, dynamic>>[];
    for (int i = 0; i < optionsList.length; i++) {
      final optionLetter = String.fromCharCode(97 + i);
      formattedOptions.add({
        'option_text': optionsList[i],
        'is_correct': optionLetter == correctAnswerLetter.toLowerCase(),
      });
    }
    q['options'] = formattedOptions;
    mcQuestionsWithAnswers.add(q);
  }

  // Merge jawaban ke soal Essay
  final essayQuestionsWithAnswers = <Map<String, dynamic>>[];
  final essayAnswersMap = parsedAnswers['essay'] ?? {};
  for (var q in (parsedQuestions['essay'] ?? [])) {
    final qNum = q['question_number'] as int;
    final answer = essayAnswersMap[qNum] ?? '';
    q['keywords'] =
        answer.split(',').map((e) => e.trim()).toList().cast<dynamic>();
    essayQuestionsWithAnswers.add(q);
  }

  return {
    'mc': mcQuestionsWithAnswers,
    'essay': essayQuestionsWithAnswers,
  };
}

/// Baca format numbering dari word/numbering.xml → map "numId:ilvl" → numFmt.
Map<String, String> parseNumberingFormats(Archive archive) {
  final result = <String, String>{};
  final numberingFile = archive.findFile('word/numbering.xml');
  if (numberingFile == null) return result;

  final xml = String.fromCharCodes(numberingFile.content as List<int>);

  final abstractFormats = <String, Map<int, String>>{};
  final absRegex = RegExp(
      r'<w:abstractNum\s+w:abstractNumId="(\d+)".*?</w:abstractNum>',
      dotAll: true);
  for (var absMatch in absRegex.allMatches(xml)) {
    final absId = absMatch.group(1)!;
    final absContent = absMatch.group(0)!;
    final lvlMap = <int, String>{};
    final lvlRegex =
        RegExp(r'<w:lvl\s+w:ilvl="(\d+)".*?</w:lvl>', dotAll: true);
    for (var lvlMatch in lvlRegex.allMatches(absContent)) {
      final ilvl = int.tryParse(lvlMatch.group(1)!) ?? 0;
      final lvlContent = lvlMatch.group(0)!;
      final fmtMatch =
          RegExp(r'<w:numFmt\s+w:val="([^"]+)"').firstMatch(lvlContent);
      if (fmtMatch != null) lvlMap[ilvl] = fmtMatch.group(1)!;
    }
    abstractFormats[absId] = lvlMap;
  }

  final numRegex =
      RegExp(r'<w:num\s+w:numId="(\d+)".*?</w:num>', dotAll: true);
  for (var numMatch in numRegex.allMatches(xml)) {
    final numId = numMatch.group(1)!;
    final numContent = numMatch.group(0)!;
    final absIdMatch =
        RegExp(r'<w:abstractNumId\s+w:val="(\d+)"').firstMatch(numContent);
    if (absIdMatch == null) continue;
    final absId = absIdMatch.group(1)!;
    final fmtMap = abstractFormats[absId] ?? {};
    for (var entry in fmtMap.entries) {
      result['$numId:${entry.key}'] = entry.value;
    }
  }
  return result;
}

/// Format prefix list sesuai numFmt Word.
String formatListPrefix(int count, String numFmt) {
  switch (numFmt) {
    case 'upperLetter':
      return count >= 1 && count <= 26
          ? '${String.fromCharCode(64 + count)}.'
          : '$count.';
    case 'lowerLetter':
      return count >= 1 && count <= 26
          ? '${String.fromCharCode(96 + count)}.'
          : '$count.';
    default:
      return '$count.';
  }
}

/// Ekstrak teks dari file DOCX — support manual numbering & Word auto-numbering.
String extractTextFromDocx(Uint8List bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final wordXml = archive.findFile('word/document.xml');
  if (wordXml == null) return '';
  final content = String.fromCharCodes(wordXml.content as List<int>);

  final numFormats = parseNumberingFormats(archive);

  final StringBuffer textBuffer = StringBuffer();
  final paragraphRegex = RegExp(r'<w:p[ >](.*?)</w:p>', dotAll: true);
  final paragraphs = paragraphRegex.allMatches(content);
  final Map<String, int> numCounters = {};

  for (var paraMatch in paragraphs) {
    final paraContent = paraMatch.group(1) ?? '';
    final textRegex = RegExp(r'<w:t[^>]*>(.*?)</w:t>');
    final paraText = textRegex
        .allMatches(paraContent)
        .map((m) => m.group(1) ?? '')
        .join();

    final hasNumPr = paraContent.contains('<w:numPr>') ||
        paraContent.contains('<w:numPr ');

    if (hasNumPr && paraText.trim().isNotEmpty) {
      final numIdMatch =
          RegExp(r'<w:numId w:val="(\d+)"').firstMatch(paraContent);
      final ilvlMatch =
          RegExp(r'<w:ilvl w:val="(\d+)"').firstMatch(paraContent);

      final numId = numIdMatch?.group(1) ?? '0';
      final ilvlInt = int.tryParse(ilvlMatch?.group(1) ?? '0') ?? 0;
      final counterKey = '$numId:$ilvlInt';

      numCounters[counterKey] = (numCounters[counterKey] ?? 0) + 1;
      for (int deeper = ilvlInt + 1; deeper < 9; deeper++) {
        numCounters.remove('$numId:$deeper');
      }

      final count = numCounters[counterKey]!;
      final numFmt = numFormats['$numId:$ilvlInt'] ?? 'decimal';
      final prefix = formatListPrefix(count, numFmt);
      textBuffer.writeln('$prefix $paraText');
    } else {
      textBuffer.writeln(paraText);
    }
  }
  return textBuffer.toString();
}
