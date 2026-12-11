import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sekai_player/models/pjsk_data.dart';
import 'package:sekai_player/services/ass_parser.dart';
import 'package:sekai_player/widgets/pretty_subtitle_view.dart';

void main() {
  test('ParsedSubtitle.activeAt binary search handles boundaries cleanly', () {
    const sub = ParsedSubtitle(
      cues: [
        SubtitleCue(
          start: Duration(seconds: 2),
          end: Duration(seconds: 5),
          segments: [SubtitleSegment(text: 'A', singers: ['Mizuki'])],
        ),
        SubtitleCue(
          start: Duration(seconds: 5),
          end: Duration(seconds: 9),
          segments: [SubtitleSegment(text: 'B', singers: ['Kanade'])],
        ),
      ],
    );

    expect(const ParsedSubtitle(cues: []).activeAt(const Duration(seconds: 1)), isNull);
    expect(sub.activeAt(const Duration(seconds: 1)), isNull);
    expect(sub.activeAt(const Duration(seconds: 2))?.segments.first.text, 'A');
    expect(sub.activeAt(const Duration(milliseconds: 4999))?.segments.first.text, 'A');
    expect(sub.activeAt(const Duration(seconds: 5))?.segments.first.text, 'B');
    expect(sub.activeAt(const Duration(seconds: 9)), isNull);
    expect(sub.activeAt(const Duration(seconds: 20)), isNull);
  });

  test('AssParser handles empty and malformed input without throwing', () {
    expect(AssParser.parse('').cues, isEmpty);
    expect(AssParser.parse('Dialogue: broken,line\n[Events]\nDialogue: 0,bad,bad,Miku,,0,0,0,,hi').cues, isEmpty);
  });

  test('CharacterColors and SongItem version/quality selection work as expected', () {
    expect(CharacterColors.colorFor('Kanade'), const Color(0xFF8FA8C8));
    expect(CharacterColors.colorFor('Mizuki'), const Color(0xFFE699CC));
    expect(CharacterColors.colorFor('Mafuyu'), const Color(0xFF8888CC));
    expect(CharacterColors.colorFor('Emu'), const Color(0xFFFF66BB));

    const v3d1080 = VideoVariant(
      version: SongVersion.mv3d,
      itemId: '3d-1080',
      mediaSourceId: '3d-1080',
      name: 'Confession (3DMV)',
      qualityLabel: '1080p',
      height: 1080,
      streamUrl: 'http://example/3d1080',
      subtitles: [],
    );
    const v3d720 = VideoVariant(
      version: SongVersion.mv3d,
      itemId: '3d-720',
      mediaSourceId: '3d-720',
      name: 'Confession (3DMV) [720p]',
      qualityLabel: '720p',
      height: 720,
      streamUrl: 'http://example/3d720',
      subtitles: [],
    );
    const v2d1080 = VideoVariant(
      version: SongVersion.mv2d,
      itemId: '2d-1080',
      mediaSourceId: '2d-1080',
      name: 'Confession (2DMV)',
      qualityLabel: '1080p',
      height: 1080,
      streamUrl: 'http://example/2d1080',
      subtitles: [],
    );

    const vAlt = VideoVariant(
      version: SongVersion.alt,
      itemId: 'alt-1',
      mediaSourceId: 'alt-1',
      name: 'Lavie (Connect Live - Mizuki & Airi)',
      qualityLabel: '1080p',
      height: 1080,
      streamUrl: 'http://example/alt1',
      subtitles: [],
      extraLabel: 'Connect Live - Mizuki & Airi',
    );
    const vAlt720 = VideoVariant(
      version: SongVersion.alt,
      itemId: 'alt-2',
      mediaSourceId: 'alt-2',
      name: 'Lavie (Connect Live - Mizuki & Airi) [720p]',
      qualityLabel: '720p',
      height: 720,
      streamUrl: 'http://example/alt2',
      subtitles: [],
      extraLabel: 'Connect Live - Mizuki & Airi',
    );

    final song = SongItem(
      folderId: 'f1',
      title: 'Confession',
      group: PjskGroup.all.last,
      coverUrl: 'http://example/cover.jpg',
      variants: {
        SongVersion.mv3d: [v3d1080, v3d720],
        SongVersion.mv2d: [v2d1080],
        SongVersion.alt: [vAlt, vAlt720],
      },
    );

    expect(song.variantFor(SongVersion.none)?.itemId, '2d-1080');
    expect(song.variantFor(SongVersion.mv3d)?.qualityLabel, '1080p');
    expect(song.variantFor(SongVersion.mv3d, qualityLabel: '720p')?.itemId, '3d-720');
    expect(song.distinctExtraVariants.length, 1);
    expect(song.distinctExtraVariants.first.extraLabel, 'Connect Live - Mizuki & Airi');
    expect(
      song.qualitiesFor(SongVersion.alt, extraLabel: 'Connect Live - Mizuki & Airi').length,
      2,
    );
    expect(song.variantFor(SongVersion.alt, itemId: 'alt-2')?.qualityLabel, '720p');
  });

  testWidgets('PrettySubtitleView renders normal mode cleanly', (WidgetTester tester) async {
    const cue = SubtitleCue(
      start: Duration.zero,
      end: Duration(seconds: 5),
      segments: [SubtitleSegment(text: 'Normal line', singers: ['Kanade', 'Mizuki'])],
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PrettySubtitleView(
            primaryCue: cue,
            pretty: false,
            outlineMode: OutlineMode.auto,
            songDefaultOutline: 'black',
            fontSize: 20,
          ),
        ),
      ),
    );

    expect(find.text('Normal line'), findsNWidgets(2));
  });
}
