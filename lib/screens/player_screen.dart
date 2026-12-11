import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import '../l10n/app_strings.dart';
import '../models/pjsk_data.dart';
import '../services/ass_parser.dart';
import '../state/app_state.dart';
import '../widgets/animated_group_background.dart';
import '../widgets/pretty_subtitle_view.dart';

class PlayerScreen extends StatefulWidget {
  final AppState state;
  final SongItem song;
  final SongVersion initialVersion;
  final VideoVariant? initialVariant;

  const PlayerScreen({
    super.key,
    required this.state,
    required this.song,
    required this.initialVersion,
    this.initialVariant,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  static const MethodChannel _nativeChannel = MethodChannel('sekai_player/native');

  late final Player _player;
  late final VideoController _videoController;

  late SongVersion _currentVersion;
  VideoVariant? _currentVariant;
  bool _isFullscreen = false;
  bool _showControls = true;
  bool _isSwitching = false;
  bool _isSeeking = false;
  bool _isScrubbing = false;
  double _scrubMs = 0.0;
  String? _playbackError;
  Timer? _hideTimer;

  final ValueNotifier<Duration> _positionNotifier = ValueNotifier(Duration.zero);
  Duration get _position => _positionNotifier.value;
  Duration _duration = Duration.zero;
  bool _isPlaying = false;
  bool _isBuffering = true;
  bool _isCompleted = false;
  double _volume = 100.0;

  final Map<String, ParsedSubtitle> _subCache = {};
  ParsedSubtitle? _primarySub;
  ParsedSubtitle? _secondarySub;

  final List<StreamSubscription<dynamic>> _subs = [];

  @override
  void initState() {
    super.initState();
    _currentVersion = widget.initialVersion;
    _player = Player();
    _videoController = VideoController(_player);

    _subs.add(_player.stream.position.listen((p) {
      if (mounted && !_isScrubbing) {
        _positionNotifier.value = p;
      }
    }));
    _subs.add(_player.stream.duration.listen((d) {
      if (mounted) setState(() => _duration = d);
      _syncForegroundAudio(_isPlaying);
    }));
    _subs.add(_player.stream.playing.listen((playing) {
      if (mounted) {
        setState(() {
          _isPlaying = playing;
          if (playing) _isCompleted = false;
        });
      }
      _syncForegroundAudio(playing);
    }));
    _subs.add(_player.stream.completed.listen((completed) {
      if (mounted) {
        setState(() => _isCompleted = completed);
      }
      if (completed) {
        _syncForegroundAudio(false);
      }
    }));
    _subs.add(_player.stream.buffering.listen((b) {
      if (mounted) setState(() => _isBuffering = b);
    }));
    _subs.add(_player.stream.volume.listen((v) {
      if (mounted) setState(() => _volume = v);
    }));
    _subs.add(_player.stream.error.listen((err) {
      if (err.trim().isNotEmpty && mounted) {
        setState(() {
          _playbackError = err;
          _isBuffering = false;
        });
      }
    }));

    if (Platform.isAndroid) {
      _nativeChannel.setMethodCallHandler(_handleNativeCall);
    }

    _loadVersion(_currentVersion, explicitVariant: widget.initialVariant, isInitial: true);
    _scheduleHideControls();
  }

  Future<void> _togglePlayPause() async {
    try {
      final nearEnd = _duration > Duration.zero &&
          _position >= _duration - const Duration(milliseconds: 500);
      if (_isCompleted || nearEnd) {
        setState(() => _isCompleted = false);
        await _player.seek(Duration.zero);
        _positionNotifier.value = Duration.zero;
        await _player.play();
      } else {
        await _player.playOrPause();
      }
    } catch (e) {
      if (mounted) setState(() => _playbackError = '$e');
    }
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    if (call.method != 'mediaAction') return;
    final args = (call.arguments as Map<Object?, Object?>?) ?? const {};
    final action = args['action'] as String?;
    final posMs = (args['positionMs'] as num?)?.toInt();

    switch (action) {
      case 'play':
        final nearEnd = _duration > Duration.zero &&
            _position >= _duration - const Duration(milliseconds: 500);
        if (_isCompleted || nearEnd) {
          await _player.seek(Duration.zero);
          _positionNotifier.value = Duration.zero;
        }
        await _player.play();
        break;
      case 'pause':
        await _player.pause();
        break;
      case 'togglePlayPause':
        await _togglePlayPause();
        break;
      case 'rewind':
        await _safeSeek(_position - const Duration(seconds: 10));
        break;
      case 'forward':
        await _safeSeek(_position + const Duration(seconds: 10));
        break;
      case 'seekTo':
        if (posMs != null) {
          await _safeSeek(Duration(milliseconds: posMs));
        }
        break;
    }
  }

  @override
  void dispose() {
    if (Platform.isAndroid) {
      _nativeChannel.setMethodCallHandler(null);
    }
    _hideTimer?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    if (_isFullscreen) {
      _exitFullscreen();
    }
    _stopForegroundAudio();
    _positionNotifier.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _syncForegroundAudio(bool playing) async {
    if (!Platform.isAndroid) return;
    try {
      await _nativeChannel.invokeMethod('updateMediaNotification', {
        'title': widget.song.title,
        'artist': widget.song.producer != null && widget.song.producer!.isNotEmpty
            ? '${widget.song.group.displayName} • ${widget.song.producer}'
            : widget.song.group.displayName,
        'coverUrl': widget.song.coverUrl,
        'isPlaying': playing,
        'positionMs': _position.inMilliseconds,
        'durationMs': _duration.inMilliseconds,
      });
    } catch (_) {}
  }

  Future<void> _stopForegroundAudio() async {
    if (!Platform.isAndroid) return;
    try {
      await _nativeChannel.invokeMethod('stopForegroundAudio');
    } catch (_) {}
  }

  Future<void> _enterPip() async {
    if (!Platform.isAndroid) return;
    try {
      setState(() => _showControls = false);
      await _nativeChannel.invokeMethod('enterPip');
    } catch (_) {}
  }

  Future<void> _toggleFullscreen() async {
    if (_isFullscreen) {
      await _exitFullscreen();
    } else {
      await _enterFullscreen();
    }
  }

  Future<void> _enterFullscreen() async {
    setState(() => _isFullscreen = true);
    if (Platform.isAndroid) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      await defaultEnterNativeFullscreen();
    }
  }

  Future<void> _exitFullscreen() async {
    if (mounted) setState(() => _isFullscreen = false);
    if (Platform.isAndroid) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      await defaultExitNativeFullscreen();
    }
  }

  void _scheduleHideControls() {
    _hideTimer?.cancel();
    if (_currentVersion == SongVersion.none) return;
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _isPlaying && !_isScrubbing) {
        setState(() => _showControls = false);
      }
    });
  }

  Future<void> _safeSeek(Duration target) async {
    if (_isSwitching || _isSeeking) return;
    if (_duration <= Duration.zero) return;

    final clampedMs = target.inMilliseconds.clamp(0, _duration.inMilliseconds);
    final clamped = Duration(milliseconds: clampedMs);

    _isSeeking = true;
    try {
      await _player.seek(clamped);
      if (mounted) {
        _positionNotifier.value = clamped;
        _syncForegroundAudio(_isPlaying);
        if (_playbackError != null) {
          setState(() => _playbackError = null);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _playbackError = 'Seek error: $e');
      }
    } finally {
      _isSeeking = false;
    }
  }

  Future<void> _loadVersion(
    SongVersion version, {
    VideoVariant? explicitVariant,
    bool isInitial = false,
  }) async {
    if (_isSwitching) return;
    final variant = explicitVariant ??
        widget.song.variantFor(
          version,
          extraLabel: version == SongVersion.alt ? _currentVariant?.extraLabel : null,
        );
    if (variant == null) {
      setState(() => _playbackError = 'Version unavailable');
      return;
    }

    _isSwitching = true;
    try {
      if (!isInitial) {
        await _player.pause();
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      if (!mounted) return;
      _positionNotifier.value = Duration.zero;
      setState(() {
        _currentVersion = version;
        _currentVariant = variant;
        _duration = Duration.zero;
        _isScrubbing = false;
        _isCompleted = false;
        _playbackError = null;
        _isBuffering = true;
        _primarySub = null;
        _secondarySub = null;
      });
      await _player.open(Media(variant.streamUrl), play: true);
      if (!mounted) return;
      await _loadSubtitlesForVariant(variant);
    } catch (e) {
      if (mounted) {
        setState(() {
          _playbackError = 'Playback error: $e';
          _isBuffering = false;
        });
      }
    } finally {
      _isSwitching = false;
    }
  }

  Future<void> _switchQuality(VideoVariant newVariant) async {
    if (_isSwitching) return;
    if (_currentVariant?.itemId == newVariant.itemId) return;

    _isSwitching = true;
    final resumeAt = _position;
    try {
      await _player.pause();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (!mounted) return;
      setState(() {
        _currentVariant = newVariant;
        _isScrubbing = false;
        _playbackError = null;
        _isBuffering = true;
      });
      await _player.open(Media(newVariant.streamUrl), play: true);
      if (!mounted) return;
      if (resumeAt > Duration.zero) {
        for (int i = 0; i < 30; i++) {
          if (!mounted) break;
          if (_player.state.duration > Duration.zero) break;
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        if (mounted && _player.state.duration > Duration.zero) {
          final safeMs = resumeAt.inMilliseconds.clamp(0, _player.state.duration.inMilliseconds);
          await _player.seek(Duration(milliseconds: safeMs));
        }
      }
      if (!mounted) return;
      await _loadSubtitlesForVariant(newVariant);
    } catch (e) {
      if (mounted) {
        setState(() {
          _playbackError = 'Quality switch error: $e';
          _isBuffering = false;
        });
      }
    } finally {
      _isSwitching = false;
    }
  }

  Future<void> _loadSubtitlesForVariant(VideoVariant variant) async {
    final primaryLang = widget.state.subtitleLang;
    final secondaryLang = widget.state.secondarySubtitleLang;

    final pSub = await _fetchParsedSub(variant, primaryLang);
    final sSub = (secondaryLang == primaryLang)
        ? null
        : await _fetchParsedSub(variant, secondaryLang);

    if (mounted) {
      setState(() {
        _primarySub = pSub;
        _secondarySub = sSub;
      });
    }
  }

  Future<ParsedSubtitle?> _fetchParsedSub(VideoVariant variant, SubtitleLanguage lang) async {
    if (lang == SubtitleLanguage.off) return null;
    final track = variant.trackFor(lang);
    final session = widget.state.session;
    if (track == null || session == null) return null;

    final cacheKey = '${variant.itemId}:${lang.name}';
    if (_subCache.containsKey(cacheKey)) return _subCache[cacheKey];

    try {
      final raw = await widget.state.jellyfin.fetchSubtitleRaw(session, track);
      final parsed = AssParser.parse(raw);
      _subCache[cacheKey] = parsed;
      return parsed;
    } catch (_) {
      return null;
    }
  }

  String _fmtDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (d.inHours > 0) {
      return '${d.inHours}:$m:$s';
    }
    return '$m:$s';
  }

  void _openSubtitleSheet() {
    final variant = _currentVariant ?? widget.song.variantFor(_currentVersion);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF141624),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return ListenableBuilder(
          listenable: widget.state,
          builder: (context, _) {
            final s = widget.state.strings;
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.subtitlesLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(s.subtitleLanguage, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final lang in SubtitleLanguage.values)
                          ChoiceChip(
                            label: Text(_subLabel(s, lang)),
                            selected: widget.state.subtitleLang == lang,
                            onSelected: (_) async {
                              await widget.state.setSubtitleLang(lang);
                              if (variant != null) await _loadSubtitlesForVariant(variant);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(s.secondarySubtitle, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final lang in SubtitleLanguage.values)
                          ChoiceChip(
                            label: Text(_subLabel(s, lang)),
                            selected: widget.state.secondarySubtitleLang == lang,
                            onSelected: (_) async {
                              await widget.state.setSecondarySubtitleLang(lang);
                              if (variant != null) await _loadSubtitlesForVariant(variant);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(s.prettySubs, style: const TextStyle(color: Colors.white)),
                      value: widget.state.prettySubtitles,
                      activeThumbColor: const Color(0xFF33CCBB),
                      onChanged: (v) => widget.state.setPrettySubtitles(v),
                    ),
                    const SizedBox(height: 6),
                    Text(s.outlineColorLabel, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: Text(s.outlineAuto),
                          selected: widget.state.outlineMode == OutlineMode.auto,
                          onSelected: (_) => widget.state.setOutlineMode(OutlineMode.auto),
                        ),
                        ChoiceChip(
                          label: Text(s.outlineBlack),
                          selected: widget.state.outlineMode == OutlineMode.black,
                          onSelected: (_) => widget.state.setOutlineMode(OutlineMode.black),
                        ),
                        ChoiceChip(
                          label: Text(s.outlineWhite),
                          selected: widget.state.outlineMode == OutlineMode.white,
                          onSelected: (_) => widget.state.setOutlineMode(OutlineMode.white),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openQualitySheet(AppStrings strings) {
    final qualities = widget.song.qualitiesFor(
      _currentVersion,
      extraLabel: _currentVersion == SongVersion.alt ? _currentVariant?.extraLabel : null,
    );
    if (qualities.isEmpty) return;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF141624),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        final accent = widget.song.group.accentColor;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  strings.qualityLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                for (final q in qualities)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    leading: Icon(
                      _currentVariant?.itemId == q.itemId
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: _currentVariant?.itemId == q.itemId ? accent : Colors.white54,
                    ),
                    title: Text(
                      q.qualityLabel,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      q.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _switchQuality(q);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _subLabel(AppStrings s, SubtitleLanguage lang) {
    switch (lang) {
      case SubtitleLanguage.off:
        return s.subOff;
      case SubtitleLanguage.es:
        return s.subEs;
      case SubtitleLanguage.romaji:
        return s.subRomaji;
      case SubtitleLanguage.en:
        return s.subEn;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final strings = widget.state.strings;
        final isAudioOnly = _currentVersion == SongVersion.none;
        final defaultOutline = _primarySub?.defaultOutline ?? widget.song.defaultOutline;

        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: [
              isAudioOnly
                  ? _buildAudioOnlyPlayer(strings, defaultOutline)
                  : _buildVideoPlayer(strings, defaultOutline),
              if (_playbackError != null)
                Positioned(
                  top: 68,
                  left: 16,
                  right: 16,
                  child: SafeArea(
                    child: Material(
                      color: const Color(0xEE2B1218),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.7)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _playbackError!,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontSize: 12.5),
                              ),
                            ),
                            TextButton(
                              onPressed: () => _loadVersion(_currentVersion),
                              child: Text(strings.retry),
                            ),
                            IconButton(
                              onPressed: () => setState(() => _playbackError = null),
                              icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 18),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSubtitleLayer(String defaultOutline) {
    return ValueListenableBuilder<Duration>(
      valueListenable: _positionNotifier,
      builder: (context, pos, _) {
        final primaryCue = _primarySub?.activeAt(pos);
        final secondaryCue = _secondarySub?.activeAt(pos);
        return PrettySubtitleView(
          primaryCue: primaryCue,
          secondaryCue: secondaryCue,
          pretty: widget.state.prettySubtitles,
          outlineMode: widget.state.outlineMode,
          songDefaultOutline: defaultOutline,
          fontSize: widget.state.subtitleFontSize,
        );
      },
    );
  }

  Widget _buildAudioOnlyPlayer(
    AppStrings strings,
    String defaultOutline,
  ) {
    final accent = widget.song.group.accentColor;
    final maxMs = _duration.inMilliseconds.toDouble().clamp(1.0, double.infinity);

    return AnimatedGroupBackground(
      group: widget.song.group,
      child: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 30),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          strings.audioOnlyMode.toUpperCase(),
                          style: TextStyle(
                            color: accent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                        Text(
                          widget.song.group.displayName,
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: strings.subtitlesLabel,
                    onPressed: _openSubtitleSheet,
                    icon: const Icon(Icons.subtitles_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),

            // Version switcher pills
            _VersionSwitcherRow(
              song: widget.song,
              current: _currentVersion,
              currentVariant: _currentVariant,
              strings: strings,
              onSelect: (v, {variant}) => _loadVersion(v, explicitVariant: variant),
            ),

            // Cover art + synced subtitles
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 240,
                        height: 240,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: accent.withValues(alpha: 0.6), width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.30),
                              blurRadius: 36,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.network(
                            widget.song.coverUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: const Color(0xFF171928),
                              child: Icon(Icons.music_note_rounded, color: accent, size: 64),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        widget.song.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (widget.song.producer != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          widget.song.producer!,
                          style: const TextStyle(color: Colors.white60, fontSize: 13),
                        ),
                      ],
                      const SizedBox(height: 18),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 84, maxWidth: 680),
                        child: Center(
                          child: _buildSubtitleLayer(defaultOutline),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Music Controls
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  children: [
                    ValueListenableBuilder<Duration>(
                      valueListenable: _positionNotifier,
                      builder: (context, pos, _) {
                        final posMs = (_isScrubbing ? _scrubMs : pos.inMilliseconds.toDouble())
                            .clamp(0.0, maxMs);
                        final displayPos =
                            _isScrubbing ? Duration(milliseconds: _scrubMs.round()) : pos;
                        return Column(
                          children: [
                            Slider(
                              min: 0,
                              max: maxMs,
                              value: posMs,
                              activeColor: accent,
                              inactiveColor: Colors.white24,
                              onChangeStart: (v) {
                                setState(() {
                                  _isScrubbing = true;
                                  _scrubMs = v;
                                });
                              },
                              onChanged: (v) {
                                setState(() => _scrubMs = v);
                              },
                              onChangeEnd: (v) async {
                                setState(() => _isScrubbing = false);
                                await _safeSeek(Duration(milliseconds: v.round()));
                              },
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(_fmtDuration(displayPos),
                                      style: const TextStyle(color: Colors.white60, fontSize: 12)),
                                  Text(_fmtDuration(_duration),
                                      style: const TextStyle(color: Colors.white60, fontSize: 12)),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          iconSize: 32,
                          color: Colors.white,
                          onPressed: () =>
                              _safeSeek(_position - const Duration(seconds: 10)),
                          icon: const Icon(Icons.replay_10_rounded),
                        ),
                        const SizedBox(width: 18),
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent,
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: 0.45),
                                blurRadius: 18,
                              ),
                            ],
                          ),
                          child: IconButton(
                            iconSize: 34,
                            color: Colors.white,
                            onPressed: _togglePlayPause,
                            icon: _isBuffering
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : Icon(_isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                          ),
                        ),
                        const SizedBox(width: 18),
                        IconButton(
                          iconSize: 32,
                          color: Colors.white,
                          onPressed: () =>
                              _safeSeek(_position + const Duration(seconds: 10)),
                          icon: const Icon(Icons.forward_10_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoPlayer(
    AppStrings strings,
    String defaultOutline,
  ) {
    final accent = widget.song.group.accentColor;
    final maxMs = _duration.inMilliseconds.toDouble().clamp(1.0, double.infinity);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() => _showControls = !_showControls);
        if (_showControls) _scheduleHideControls();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: Video(
              controller: _videoController,
              controls: NoVideoControls,
              pauseUponEnteringBackgroundMode: false,
              subtitleViewConfiguration: const SubtitleViewConfiguration(visible: false),
            ),
          ),

          if (_isBuffering)
            Center(
              child: CircularProgressIndicator(color: accent),
            ),

          // Subtitles anchored bottom-center above video (moves cleanly above controls when visible)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 200),
            left: 16,
            right: 16,
            bottom: _showControls ? 128 : 22,
            child: IgnorePointer(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: _buildSubtitleLayer(defaultOutline),
                ),
              ),
            ),
          ),

          // Controls overlay (auto-hidden in tiny PiP windows to prevent overflow)
          if (_showControls)
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxHeight < 220) {
                  return const SizedBox.shrink();
                }
                final isCompactHeight = constraints.maxHeight < 420;
                return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.72),
                    Colors.transparent,
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.82),
                  ],
                  stops: const [0.0, 0.25, 0.65, 1.0],
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    // Top bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 12, 4),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  widget.song.group.displayName,
                                  style: TextStyle(color: accent, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          if (widget.song
                              .qualitiesFor(
                                _currentVersion,
                                extraLabel:
                                    _currentVersion == SongVersion.alt ? _currentVariant?.extraLabel : null,
                              )
                              .isNotEmpty)
                            TextButton.icon(
                              onPressed: () {
                                _scheduleHideControls();
                                _openQualitySheet(strings);
                              },
                              icon: const Icon(Icons.high_quality_rounded, color: Colors.white, size: 19),
                              label: Text(
                                _currentVariant?.qualityLabel ?? '',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          IconButton(
                            tooltip: strings.subtitlesLabel,
                            onPressed: _openSubtitleSheet,
                            icon: const Icon(Icons.subtitles_rounded, color: Colors.white),
                          ),
                          if (Platform.isAndroid)
                            IconButton(
                              tooltip: strings.pipMode,
                              onPressed: _enterPip,
                              icon: const Icon(
                                Icons.picture_in_picture_alt_rounded,
                                color: Colors.white,
                              ),
                            ),
                          IconButton(
                            tooltip: _isFullscreen ? strings.exitFullscreen : strings.fullscreen,
                            onPressed: _toggleFullscreen,
                            icon: Icon(
                              _isFullscreen
                                  ? Icons.fullscreen_exit_rounded
                                  : Icons.fullscreen_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (!_isFullscreen && !isCompactHeight)
                      _VersionSwitcherRow(
                        song: widget.song,
                        current: _currentVersion,
                        currentVariant: _currentVariant,
                        strings: strings,
                        onSelect: (v, {variant}) => _loadVersion(v, explicitVariant: variant),
                      ),

                    const Spacer(),

                    // Center play/pause & skip buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          iconSize: 36,
                          color: Colors.white,
                          onPressed: () {
                            _safeSeek(_position - const Duration(seconds: 10));
                            _scheduleHideControls();
                          },
                          icon: const Icon(Icons.replay_10_rounded),
                        ),
                        const SizedBox(width: 24),
                        Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(alpha: 0.9),
                          ),
                          child: IconButton(
                            iconSize: 36,
                            color: Colors.white,
                            onPressed: () async {
                              await _togglePlayPause();
                              _scheduleHideControls();
                            },
                            icon: Icon(
                              _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        IconButton(
                          iconSize: 36,
                          color: Colors.white,
                          onPressed: () {
                            _safeSeek(_position + const Duration(seconds: 10));
                            _scheduleHideControls();
                          },
                          icon: const Icon(Icons.forward_10_rounded),
                        ),
                      ],
                    ),

                    const Spacer(),

                    // Bottom seek bar + volume (desktop)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: ValueListenableBuilder<Duration>(
                        valueListenable: _positionNotifier,
                        builder: (context, pos, _) {
                          final posMs = (_isScrubbing ? _scrubMs : pos.inMilliseconds.toDouble())
                              .clamp(0.0, maxMs);
                          final displayPos =
                              _isScrubbing ? Duration(milliseconds: _scrubMs.round()) : pos;
                          return Column(
                            children: [
                              Slider(
                                min: 0,
                                max: maxMs,
                                value: posMs,
                                activeColor: accent,
                                inactiveColor: Colors.white30,
                                onChangeStart: (v) {
                                  _hideTimer?.cancel();
                                  setState(() {
                                    _isScrubbing = true;
                                    _scrubMs = v;
                                  });
                                },
                                onChanged: (v) {
                                  setState(() => _scrubMs = v);
                                },
                                onChangeEnd: (v) async {
                                  setState(() => _isScrubbing = false);
                                  await _safeSeek(Duration(milliseconds: v.round()));
                                  _scheduleHideControls();
                                },
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Row(
                                  children: [
                                    Text(
                                      '${_fmtDuration(displayPos)} / ${_fmtDuration(_duration)}',
                                      style: const TextStyle(color: Colors.white, fontSize: 12.5),
                                    ),
                                    const Spacer(),
                                    if (!Platform.isAndroid) ...[
                                      const Icon(Icons.volume_up_rounded,
                                          color: Colors.white70, size: 18),
                                      SizedBox(
                                        width: 110,
                                        child: Slider(
                                          min: 0,
                                          max: 100,
                                          value: _volume.clamp(0, 100),
                                          activeColor: accent,
                                          onChanged: (v) {
                                            _player.setVolume(v);
                                            _scheduleHideControls();
                                          },
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
              },
            ),
        ],
      ),
    );
  }
}

class _VersionSwitcherRow extends StatelessWidget {
  final SongItem song;
  final SongVersion current;
  final VideoVariant? currentVariant;
  final AppStrings strings;
  final void Function(SongVersion version, {VideoVariant? variant}) onSelect;

  const _VersionSwitcherRow({
    required this.song,
    required this.current,
    this.currentVariant,
    required this.strings,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final accent = song.group.accentColor;
    final items = [
      (SongVersion.mv3d, strings.version3mv),
      (SongVersion.mv2d, strings.version2mv),
      (SongVersion.originalMv, strings.versionOriginalMv),
      (SongVersion.none, strings.versionNone),
    ];

    final extras = song.distinctExtraVariants;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final (ver, label) in items)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Text(label),
                selected: current == ver,
                selectedColor: accent.withValues(alpha: 0.35),
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                side: BorderSide(
                  color: current == ver ? accent : Colors.white12,
                ),
                labelStyle: TextStyle(
                  color: song.hasVersion(ver) ? Colors.white : Colors.white30,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: song.hasVersion(ver) ? (_) => onSelect(ver) : null,
              ),
            ),
          for (final altVar in extras)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                avatar: Icon(
                  Icons.live_tv_rounded,
                  size: 15,
                  color: (current == SongVersion.alt &&
                          (currentVariant?.extraLabel ?? currentVariant?.name) ==
                              (altVar.extraLabel ?? altVar.name))
                      ? Colors.white
                      : accent,
                ),
                label: Text(altVar.extraLabel ?? altVar.name),
                selected: current == SongVersion.alt &&
                    (currentVariant?.extraLabel ?? currentVariant?.name) ==
                        (altVar.extraLabel ?? altVar.name),
                selectedColor: accent.withValues(alpha: 0.35),
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                side: BorderSide(
                  color: (current == SongVersion.alt &&
                          (currentVariant?.extraLabel ?? currentVariant?.name) ==
                              (altVar.extraLabel ?? altVar.name))
                      ? accent
                      : Colors.white12,
                ),
                labelStyle: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => onSelect(SongVersion.alt, variant: altVar),
              ),
            ),
        ],
      ),
    );
  }
}
