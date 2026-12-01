import 'package:flutter_test/flutter_test.dart';
import 'package:sekai_player/services/ass_parser.dart';

void main() {
  test('AssParser extracts headers, single-singer, multi-singer and inline segments', () {
    const sample = '''
[Script Info]
Title: Confession
; PJSK-Singers: Kanade,Mafuyu,Ena,Mizuki,Miku
; PJSK-Outline: black
; PJSK-Producer: Naisho no Pierced Earrings

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Mizuki,Noto Sans,56,&H00CCAADD,&H000000FF,&H00000000,&H64000000,-1,0,0,0,100,100,0,0,1,3.5,1.5,2,40,40,48,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: 0,0:00:00.00,0:00:07.37,Mizuki,Mizuki,0,0,0,,kirei ni nobite to hagukunda no ni
Dialogue: 0,0:00:52.80,0:00:55.55,Mafuyu,Mafuyu+Ena+Miku,0,0,0,,uranda hazu no hana
Dialogue: 0,0:01:42.06,0:01:45.07,Mizuki,Mizuki,0,0,0,,konna ni mo {pjsk:Mafuyu,Mizuki}{\\c&H00CC8888&}shiranakya yokatta
''';

    final parsed = AssParser.parse(sample);

    expect(parsed.defaultOutline, 'black');
    expect(parsed.producer, 'Naisho no Pierced Earrings');
    expect(parsed.singers, ['Kanade', 'Mafuyu', 'Ena', 'Mizuki', 'Miku']);
    expect(parsed.cues.length, 3);

    expect(parsed.cues[0].segments.length, 1);
    expect(parsed.cues[0].segments[0].singers, ['Mizuki']);
    expect(parsed.cues[0].segments[0].text, 'kirei ni nobite to hagukunda no ni');

    expect(parsed.cues[1].segments[0].singers, ['Mafuyu', 'Ena', 'Miku']);
    expect(parsed.cues[1].segments[0].text, 'uranda hazu no hana');

    expect(parsed.cues[2].segments.length, 2);
    expect(parsed.cues[2].segments[0].singers, ['Mizuki']);
    expect(parsed.cues[2].segments[0].text, 'konna ni mo ');
    expect(parsed.cues[2].segments[1].singers, ['Mafuyu', 'Mizuki']);
    expect(parsed.cues[2].segments[1].text, 'shiranakya yokatta');

    final active = parsed.activeAt(const Duration(seconds: 53));
    expect(active, isNotNull);
    expect(active!.segments.first.singers, ['Mafuyu', 'Ena', 'Miku']);
  });
}
