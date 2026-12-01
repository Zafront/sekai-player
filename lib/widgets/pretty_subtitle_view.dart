import 'package:flutter/material.dart';
import '../models/pjsk_data.dart';

class PrettySubtitleView extends StatelessWidget {
  final SubtitleCue? primaryCue;
  final SubtitleCue? secondaryCue;
  final bool pretty;
  final OutlineMode outlineMode;
  final String songDefaultOutline;
  final double fontSize;

  const PrettySubtitleView({
    super.key,
    required this.primaryCue,
    this.secondaryCue,
    required this.pretty,
    required this.outlineMode,
    required this.songDefaultOutline,
    required this.fontSize,
  });

  Color _resolveBaseOutlineColor() {
    switch (outlineMode) {
      case OutlineMode.black:
        return Colors.black;
      case OutlineMode.white:
        return Colors.white;
      case OutlineMode.auto:
        return songDefaultOutline.toLowerCase() == 'white' ? Colors.white : Colors.black;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (primaryCue == null && secondaryCue == null) {
      return const SizedBox.shrink();
    }

    final baseOutline = _resolveBaseOutlineColor();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (primaryCue != null)
            _CueLine(
              cue: primaryCue!,
              pretty: pretty,
              baseOutline: baseOutline,
              fontSize: fontSize,
            ),
          if (primaryCue != null && secondaryCue != null) const SizedBox(height: 6),
          if (secondaryCue != null)
            _CueLine(
              cue: secondaryCue!,
              pretty: pretty,
              baseOutline: baseOutline,
              fontSize: (fontSize * 0.80).clamp(13.0, 28.0),
            ),
        ],
      ),
    );
  }
}

class _CueLine extends StatelessWidget {
  final SubtitleCue cue;
  final bool pretty;
  final Color baseOutline;
  final double fontSize;

  const _CueLine({
    required this.cue,
    required this.pretty,
    required this.baseOutline,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final List<List<SubtitleSegment>> lines = [[]];
    for (final seg in cue.segments) {
      final parts = seg.text.split('\n');
      for (int i = 0; i < parts.length; i++) {
        if (i > 0) lines.add([]);
        if (parts[i].isNotEmpty) {
          lines.last.add(SubtitleSegment(text: parts[i], singers: seg.singers));
        }
      }
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final lineSegs in lines)
          if (lineSegs.isNotEmpty)
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final seg in lineSegs)
                  _SegmentText(
                    segment: seg,
                    pretty: pretty,
                    baseOutline: baseOutline,
                    fontSize: fontSize,
                  ),
              ],
            ),
      ],
    );
  }
}

class _SegmentText extends StatelessWidget {
  final SubtitleSegment segment;
  final bool pretty;
  final Color baseOutline;
  final double fontSize;

  const _SegmentText({
    required this.segment,
    required this.pretty,
    required this.baseOutline,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final singers = segment.singers;
    final isMultiSinger = pretty && singers.length >= 2;
    final isSinglePretty = pretty && singers.length == 1;

    final Color fillColor;
    if (!pretty) {
      fillColor = Colors.white;
    } else if (isSinglePretty) {
      fillColor = CharacterColors.colorFor(singers.first);
    } else if (isMultiSinger) {
      fillColor = baseOutline == Colors.white ? const Color(0xFF10121C) : Colors.white;
    } else {
      fillColor = Colors.white;
    }

    final baseStyle = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1.25,
      letterSpacing: 0.2,
    );

    if (isMultiSinger) {
      final colors = singers.map(CharacterColors.colorFor).toList();
      final double strokeWidth = fontSize * 0.28;
      final pad = EdgeInsets.symmetric(
        horizontal: strokeWidth * 0.75,
        vertical: strokeWidth * 0.55,
      );

      final strokeWidget = Padding(
        padding: pad,
        child: Text(
          segment.text,
          textAlign: TextAlign.center,
          style: baseStyle.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..strokeJoin = StrokeJoin.round
              ..strokeCap = StrokeCap.round
              ..isAntiAlias = true
              ..color = Colors.white,
          ),
        ),
      );

      return Stack(
        alignment: Alignment.center,
        children: [
          // Soft blurred dark halo behind the gradient outline for crisp contrast
          Padding(
            padding: pad,
            child: Text(
              segment.text,
              textAlign: TextAlign.center,
              style: baseStyle.copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = strokeWidth + 2.2
                  ..strokeJoin = StrokeJoin.round
                  ..strokeCap = StrokeCap.round
                  ..isAntiAlias = true
                  ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5)
                  ..color = Colors.black.withValues(alpha: 0.65),
              ),
            ),
          ),
          // Gradient outline with padding inside ShaderMask so edges never clip
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: colors,
            ).createShader(bounds),
            child: strokeWidget,
          ),
          // Solid inner fill aligned identically with the padded stroke
          Padding(
            padding: pad,
            child: Text(
              segment.text,
              textAlign: TextAlign.center,
              style: baseStyle.copyWith(color: fillColor),
            ),
          ),
        ],
      );
    }

    final double strokeWidth = fontSize * 0.20;
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          segment.text,
          textAlign: TextAlign.center,
          style: baseStyle.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..strokeJoin = StrokeJoin.round
              ..strokeCap = StrokeCap.round
              ..color = pretty ? baseOutline : Colors.black,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: 0.65),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        Text(
          segment.text,
          textAlign: TextAlign.center,
          style: baseStyle.copyWith(color: fillColor),
        ),
      ],
    );
  }
}
