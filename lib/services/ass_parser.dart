import '../models/pjsk_data.dart';

class AssParser {
  static final RegExp _pjskTagRegex = RegExp(r'\{pjsk:([^}]+)\}');
  static final RegExp _anyTagRegex = RegExp(r'\{[^}]*\}');

  static ParsedSubtitle parse(String raw) {
    final lines = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n');
    final List<String> headerSingers = [];
    String defaultOutline = 'black';
    String? producer;

    final Map<String, List<String>> styleSingers = {};
    List<String>? eventsFormat;
    final List<SubtitleCue> cues = [];

    String section = '';

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      if (line.startsWith(';')) {
        final comment = line.substring(1).trim();
        if (comment.startsWith('PJSK-Singers:')) {
          final val = comment.substring('PJSK-Singers:'.length).trim();
          headerSingers.addAll(_splitSingers(val));
        } else if (comment.startsWith('PJSK-Outline:')) {
          final val = comment.substring('PJSK-Outline:'.length).trim().toLowerCase();
          if (val == 'white' || val == 'black') {
            defaultOutline = val;
          }
        } else if (comment.startsWith('PJSK-Producer:')) {
          producer = comment.substring('PJSK-Producer:'.length).trim();
        }
        continue;
      }

      if (line.startsWith('[') && line.endsWith(']')) {
        section = line.toLowerCase();
        continue;
      }

      if (section == '[v4+ styles]' && line.startsWith('Style:')) {
        final parts = line.substring('Style:'.length).split(',');
        if (parts.length >= 6) {
          final styleName = parts[0].trim();
          styleSingers[styleName] = _splitSingers(styleName);
          final outlineHex = parts[5].trim().toUpperCase();
          if (outlineHex.endsWith('FFFFFF') && defaultOutline == 'black') {
            // Only use style fallback if no explicit PJSK-Outline header set
            defaultOutline = 'white';
          }
        }
      } else if (section == '[events]') {
        if (line.startsWith('Format:')) {
          eventsFormat = line
              .substring('Format:'.length)
              .split(',')
              .map((e) => e.trim().toLowerCase())
              .toList();
        } else if (line.startsWith('Dialogue:')) {
          final payload = line.substring('Dialogue:'.length).trimLeft();
          final fieldCount = eventsFormat?.length ?? 10;
          final fields = _splitWithMaxFields(payload, fieldCount);
          if (fields.length < 4) continue;

          final startIdx = eventsFormat?.indexOf('start') ?? 1;
          final endIdx = eventsFormat?.indexOf('end') ?? 2;
          final styleIdx = eventsFormat?.indexOf('style') ?? 3;
          final nameIdx = eventsFormat?.indexOf('name') ?? 4;
          final textIdx = eventsFormat?.indexOf('text') ?? (fields.length - 1);

          final start = _parseTime(fields[startIdx].trim());
          final end = _parseTime(fields[endIdx].trim());
          if (start == null || end == null) continue;

          final actorRaw = nameIdx < fields.length ? fields[nameIdx].trim() : '';
          final styleRaw = styleIdx < fields.length ? fields[styleIdx].trim() : '';
          final baseSingers = actorRaw.isNotEmpty
              ? _splitSingers(actorRaw)
              : (styleSingers[styleRaw] ?? _splitSingers(styleRaw));

          final rawText = textIdx < fields.length ? fields[textIdx] : '';
          final segments = _parseSegments(rawText, baseSingers);
          if (segments.isEmpty) continue;

          cues.add(SubtitleCue(start: start, end: end, segments: segments));
        }
      }
    }

    cues.sort((a, b) => a.start.compareTo(b.start));

    return ParsedSubtitle(
      cues: cues,
      singers: headerSingers,
      defaultOutline: defaultOutline,
      producer: producer,
    );
  }

  static List<SubtitleSegment> _parseSegments(String rawText, List<String> initialSingers) {
    final normalized = rawText.replaceAll(r'\N', '\n').replaceAll(r'\n', '\n');
    final matches = _pjskTagRegex.allMatches(normalized).toList();
    if (matches.isEmpty) {
      final clean = normalized.replaceAll(_anyTagRegex, '');
      if (clean.trim().isEmpty) return const [];
      return [SubtitleSegment(text: clean, singers: initialSingers)];
    }

    final List<SubtitleSegment> result = [];
    int cursor = 0;
    List<String> currentSingers = initialSingers;

    for (final m in matches) {
      if (m.start > cursor) {
        final chunk = normalized.substring(cursor, m.start).replaceAll(_anyTagRegex, '');
        if (chunk.isNotEmpty) {
          result.add(SubtitleSegment(text: chunk, singers: currentSingers));
        }
      }
      currentSingers = _splitSingers(m.group(1) ?? '');
      if (currentSingers.isEmpty) currentSingers = initialSingers;
      cursor = m.end;
    }

    if (cursor < normalized.length) {
      final tail = normalized.substring(cursor).replaceAll(_anyTagRegex, '');
      if (tail.isNotEmpty) {
        result.add(SubtitleSegment(text: tail, singers: currentSingers));
      }
    }

    return result;
  }

  static List<String> _splitSingers(String raw) {
    if (raw.trim().isEmpty) return const [];
    final out = <String>[];
    for (final part in raw.split(RegExp(r'[,+]'))) {
      final s = part.trim();
      if (s.isEmpty) continue;
      if (s.toLowerCase() == '25ji') {
        for (final member in ['Kanade', 'Mafuyu', 'Ena', 'Mizuki']) {
          if (!out.contains(member)) out.add(member);
        }
      } else if (!out.contains(s)) {
        out.add(s);
      }
    }
    return out;
  }

  static List<String> _splitWithMaxFields(String input, int maxFields) {
    final fields = <String>[];
    int start = 0;
    for (int i = 0; i < input.length && fields.length < maxFields - 1; i++) {
      if (input[i] == ',') {
        fields.add(input.substring(start, i));
        start = i + 1;
      }
    }
    fields.add(input.substring(start));
    return fields;
  }

  static Duration? _parseTime(String t) {
    // Format: H:MM:SS.CC
    final parts = t.split(':');
    if (parts.length != 3) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final secParts = parts[2].split('.');
    if (h == null || m == null || secParts.isEmpty) return null;
    final s = int.tryParse(secParts[0]);
    final csStr = secParts.length > 1 ? secParts[1].padRight(2, '0').substring(0, 2) : '00';
    final cs = int.tryParse(csStr);
    if (s == null || cs == null) return null;
    return Duration(hours: h, minutes: m, seconds: s, milliseconds: cs * 10);
  }
}
