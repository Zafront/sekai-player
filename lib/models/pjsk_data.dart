import 'package:flutter/material.dart';

enum PjskGroupId {
  virtualSinger,
  leoneed,
  mmj,
  vbs,
  wxs,
  n25,
}

class PjskGroup {
  final PjskGroupId id;
  final String folderName;
  final String displayName;
  final String shortCode;
  final Color accentColor;
  final Color bgTopColor;
  final Color bgBottomColor;
  final IconData icon;
  final String imageAsset;

  const PjskGroup({
    required this.id,
    required this.folderName,
    required this.displayName,
    required this.shortCode,
    required this.accentColor,
    required this.bgTopColor,
    required this.bgBottomColor,
    required this.icon,
    required this.imageAsset,
  });

  static const List<PjskGroup> all = [
    PjskGroup(
      id: PjskGroupId.virtualSinger,
      folderName: 'Virtual Singer',
      displayName: 'VIRTUAL SINGER',
      shortCode: 'VS',
      accentColor: Color(0xFF33CCBB),
      bgTopColor: Color(0xFF071B1E),
      bgBottomColor: Color(0xFF090D14),
      icon: Icons.graphic_eq_rounded,
      imageAsset: 'assets/groups/virtual_singer.png',
    ),
    PjskGroup(
      id: PjskGroupId.leoneed,
      folderName: 'Leo-need',
      displayName: 'Leo/need',
      shortCode: 'L/n',
      accentColor: Color(0xFF4455DD),
      bgTopColor: Color(0xFF0A1028),
      bgBottomColor: Color(0xFF070914),
      icon: Icons.star_rounded,
      imageAsset: 'assets/groups/leoneed.png',
    ),
    PjskGroup(
      id: PjskGroupId.mmj,
      folderName: 'MORE MORE JUMP!',
      displayName: 'MORE MORE JUMP!',
      shortCode: 'MMJ',
      accentColor: Color(0xFF88DD44),
      bgTopColor: Color(0xFF0E1D12),
      bgBottomColor: Color(0xFF080D12),
      icon: Icons.favorite_rounded,
      imageAsset: 'assets/groups/mmj.png',
    ),
    PjskGroup(
      id: PjskGroupId.vbs,
      folderName: 'Vivid BAD SQUAD',
      displayName: 'Vivid BAD SQUAD',
      shortCode: 'VBS',
      accentColor: Color(0xFFEE1166),
      bgTopColor: Color(0xFF220A18),
      bgBottomColor: Color(0xFF0A0812),
      icon: Icons.bolt_rounded,
      imageAsset: 'assets/groups/vbs.png',
    ),
    PjskGroup(
      id: PjskGroupId.wxs,
      folderName: 'Wonderlands x Showtime',
      displayName: 'Wonderlands×Showtime',
      shortCode: 'WxS',
      accentColor: Color(0xFFFF9900),
      bgTopColor: Color(0xFF221409),
      bgBottomColor: Color(0xFF0B0A14),
      icon: Icons.celebration_rounded,
      imageAsset: 'assets/groups/wxs.png',
    ),
    PjskGroup(
      id: PjskGroupId.n25,
      folderName: '25-ji, Nightcord de.',
      displayName: '25-ji, Nightcord de.',
      shortCode: 'N25',
      accentColor: Color(0xFF884499),
      bgTopColor: Color(0xFF130924),
      bgBottomColor: Color(0xFF05040B),
      icon: Icons.nights_stay_rounded,
      imageAsset: 'assets/groups/n25.png',
    ),
  ];

  static PjskGroup? fromFolderName(String name) {
    final normalized = name.trim().toLowerCase();
    for (final g in all) {
      if (g.folderName.toLowerCase() == normalized || g.displayName.toLowerCase() == normalized) {
        return g;
      }
    }
    return null;
  }
}

class CharacterColors {
  static const Map<String, Color> byName = {
    // 25-ji, Nightcord de.
    'Kanade': Color(0xFF8FA8C8),
    'Mafuyu': Color(0xFF8888CC),
    'Ena': Color(0xFFCCAA88),
    'Mizuki': Color(0xFFE699CC),
    // Virtual Singers
    'Miku': Color(0xFF33CCBB),
    'Rin': Color(0xFFFFCC11),
    'Len': Color(0xFFFFEE11),
    'Luka': Color(0xFFFFBBCC),
    'MEIKO': Color(0xFFDD4444),
    'KAITO': Color(0xFF3366CC),
    // Leo/need
    'Ichika': Color(0xFF33AAEE),
    'Saki': Color(0xFFFFDD44),
    'Honami': Color(0xFFEE6666),
    'Shiho': Color(0xFFBBDD22),
    // MORE MORE JUMP!
    'Minori': Color(0xFFFFCCAA),
    'Haruka': Color(0xFF99CCFF),
    'Airi': Color(0xFFFFAACC),
    'Shizuku': Color(0xFF99EEDD),
    // Vivid BAD SQUAD
    'Kohane': Color(0xFFFF6699),
    'An': Color(0xFF00BBDD),
    'Akito': Color(0xFFFF7722),
    'Toya': Color(0xFF0077DD),
    // Wonderlands x Showtime
    'Tsukasa': Color(0xFFFFBB00),
    'Emu': Color(0xFFFF66BB),
    'Nene': Color(0xFF33DD99),
    'Rui': Color(0xFFBB88EE),
    // Guest / Original Vocaloids
    'KAFU': Color(0xFFA5B4FC),
    '25ji': Color(0xFFB477D4),
  };

  static Color colorFor(String name) {
    final trimmed = name.trim();
    if (byName.containsKey(trimmed)) return byName[trimmed]!;
    for (final entry in byName.entries) {
      if (entry.key.toLowerCase() == trimmed.toLowerCase()) {
        return entry.value;
      }
    }
    return const Color(0xFFE2E8F0);
  }
}

enum SongVersion {
  mv3d,
  mv2d,
  originalMv,
  none,
  alt,
}

enum SubtitleLanguage {
  off,
  es,
  romaji,
  en,
}

enum OutlineMode {
  auto,
  black,
  white,
}

class SubtitleTrackInfo {
  final SubtitleLanguage language;
  final String videoId;
  final String mediaSourceId;
  final int streamIndex;
  final String? path;

  const SubtitleTrackInfo({
    required this.language,
    required this.videoId,
    required this.mediaSourceId,
    required this.streamIndex,
    this.path,
  });
}

class VideoVariant {
  final SongVersion version;
  final String itemId;
  final String mediaSourceId;
  final String name;
  final String qualityLabel;
  final int height;
  final String streamUrl;
  final List<SubtitleTrackInfo> subtitles;
  final String? extraLabel;

  const VideoVariant({
    required this.version,
    required this.itemId,
    required this.mediaSourceId,
    required this.name,
    required this.qualityLabel,
    required this.height,
    required this.streamUrl,
    required this.subtitles,
    this.extraLabel,
  });

  SubtitleTrackInfo? trackFor(SubtitleLanguage lang) {
    for (final s in subtitles) {
      if (s.language == lang) return s;
    }
    return null;
  }
}

class SongItem {
  final String folderId;
  final String title;
  final PjskGroup group;
  final String coverUrl;
  final String? producer;
  final List<String> singers;
  final String defaultOutline;
  final Map<SongVersion, List<VideoVariant>> variants;

  const SongItem({
    required this.folderId,
    required this.title,
    required this.group,
    required this.coverUrl,
    required this.variants,
    this.producer,
    this.singers = const [],
    this.defaultOutline = 'black',
  });

  List<VideoVariant> get extraVariants => variants[SongVersion.alt] ?? const [];

  /// Returns distinct extra/live variants (one representative per extraLabel, highest quality first).
  List<VideoVariant> get distinctExtraVariants {
    final seen = <String>{};
    final out = <VideoVariant>[];
    for (final v in extraVariants) {
      final key = v.extraLabel ?? v.name;
      if (seen.add(key)) out.add(v);
    }
    return out;
  }

  List<VideoVariant> qualitiesFor(SongVersion v, {String? extraLabel}) {
    if (v == SongVersion.none) {
      return variants[SongVersion.mv2d] ??
          variants[SongVersion.originalMv] ??
          variants[SongVersion.mv3d] ??
          variants[SongVersion.alt] ??
          const [];
    }
    final list = variants[v] ?? const [];
    if (v == SongVersion.alt && extraLabel != null) {
      return list.where((item) => (item.extraLabel ?? item.name) == extraLabel).toList();
    }
    return list;
  }

  VideoVariant? variantFor(SongVersion v, {String? qualityLabel, String? itemId, String? extraLabel}) {
    final list = qualitiesFor(v, extraLabel: extraLabel);
    if (list.isEmpty) return null;
    if (itemId != null) {
      for (final item in list) {
        if (item.itemId == itemId) return item;
      }
    }
    if (qualityLabel != null) {
      for (final item in list) {
        if (item.qualityLabel == qualityLabel) return item;
      }
    }
    return list.first;
  }

  bool hasVersion(SongVersion v) {
    if (v == SongVersion.none) return variants.isNotEmpty;
    return (variants[v]?.isNotEmpty ?? false);
  }
}

class SubtitleSegment {
  final String text;
  final List<String> singers;

  const SubtitleSegment({
    required this.text,
    required this.singers,
  });
}

class SubtitleCue {
  final Duration start;
  final Duration end;
  final List<SubtitleSegment> segments;

  const SubtitleCue({
    required this.start,
    required this.end,
    required this.segments,
  });
}

class ParsedSubtitle {
  final List<SubtitleCue> cues;
  final List<String> singers;
  final String defaultOutline;
  final String? producer;

  const ParsedSubtitle({
    required this.cues,
    this.singers = const [],
    this.defaultOutline = 'black',
    this.producer,
  });

  SubtitleCue? activeAt(Duration pos) {
    if (cues.isEmpty) return null;
    int low = 0;
    int high = cues.length - 1;
    int candidate = -1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      if (cues[mid].start <= pos) {
        candidate = mid;
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    if (candidate != -1 && pos < cues[candidate].end) {
      return cues[candidate];
    }
    return null;
  }
}
