import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sekai_player/models/pjsk_data.dart';
import 'package:sekai_player/widgets/pretty_subtitle_view.dart';

void main() {
  testWidgets('PrettySubtitleView renders single and multi-singer gradient cues without error',
      (WidgetTester tester) async {
    const cue = SubtitleCue(
      start: Duration(seconds: 1),
      end: Duration(seconds: 5),
      segments: [
        SubtitleSegment(text: 'Solo ', singers: ['Mizuki']),
        SubtitleSegment(text: 'Duet/Trio', singers: ['Mafuyu', 'Ena', 'Miku']),
      ],
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: PrettySubtitleView(
              primaryCue: cue,
              secondaryCue: cue,
              pretty: true,
              outlineMode: OutlineMode.auto,
              songDefaultOutline: 'black',
              fontSize: 22,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Solo '), findsNWidgets(4)); // stroke + fill for primary and secondary
    expect(find.text('Duet/Trio'), findsNWidgets(6)); // shadow + gradient stroke + fill for primary and secondary
  });
}
