import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../models/pjsk_data.dart';

class JellyfinSession {
  final String serverUrl;
  final String accessToken;
  final String userId;
  final String username;
  final String? primaryImageTag;

  const JellyfinSession({
    required this.serverUrl,
    required this.accessToken,
    required this.userId,
    required this.username,
    this.primaryImageTag,
  });

  String get normalizedUrl =>
      serverUrl.endsWith('/') ? serverUrl.substring(0, serverUrl.length - 1) : serverUrl;

  String? get avatarUrl {
    if (primaryImageTag == null || primaryImageTag!.isEmpty) return null;
    return '$normalizedUrl/Users/$userId/Images/Primary?tag=$primaryImageTag&quality=90&api_key=$accessToken';
  }
}

class _HttpResult {
  final int statusCode;
  final Uint8List bodyBytes;
  final String? location;
  final String? finalUrl;

  const _HttpResult({
    required this.statusCode,
    required this.bodyBytes,
    this.location,
    this.finalUrl,
  });

  String get body => utf8.decode(bodyBytes, allowMalformed: true);
}

class JellyfinService {
  static const MethodChannel _nativeChannel = MethodChannel('sekai_player/native');
  final http.Client _client;

  JellyfinService({http.Client? client}) : _client = client ?? http.Client();

  Future<_HttpResult> _request(
    String method,
    Uri uri, {
    required Map<String, String> headers,
    String? body,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    if (Platform.isAndroid) {
      try {
        final raw = await _nativeChannel.invokeMethod<Map<Object?, Object?>>(
          'httpRequest',
          {
            'method': method,
            'url': uri.toString(),
            'headers': headers,
            'body': body,
            'timeoutMs': timeout.inMilliseconds,
          },
        );
        if (raw != null) {
          return _HttpResult(
            statusCode: (raw['statusCode'] as num).toInt(),
            bodyBytes: (raw['bodyBytes'] as Uint8List?) ?? Uint8List(0),
            location: raw['location'] as String?,
            finalUrl: raw['finalUrl'] as String?,
          );
        }
      } on MissingPluginException {
        // Fallback to Dart http client in unit tests
      } on PlatformException catch (e) {
        throw Exception('${e.message ?? e.code} [$uri]');
      }
    }

    final http.Response resp;
    if (method == 'POST') {
      resp = await _client.post(uri, headers: headers, body: body).timeout(timeout);
    } else {
      resp = await _client.get(uri, headers: headers).timeout(timeout);
    }
    return _HttpResult(
      statusCode: resp.statusCode,
      bodyBytes: resp.bodyBytes,
      location: resp.headers['location'],
      finalUrl: uri.toString(),
    );
  }

  Map<String, String> _authHeaders({String? token}) {
    final device = Platform.isAndroid ? 'Android' : 'Linux';
    final deviceId = Platform.isAndroid ? 'sekai-player-android' : 'sekai-player-linux';
    final authBase =
        'MediaBrowser Client="SEKAI Player", Device="$device", DeviceId="$deviceId", Version="0.1.0"';
    return {
      'Content-Type': 'application/json',
      'Authorization': token == null ? authBase : '$authBase, Token="$token"',
    };
  }

  static String normalizeServerUrl(String input) {
    var url = input.trim().replaceAll(RegExp(r'\s+'), '');
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'http://$url';
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  Future<JellyfinSession> authenticate({
    required String serverUrl,
    required String username,
    required String password,
  }) async {
    var base = normalizeServerUrl(serverUrl);
    var uri = Uri.parse('$base/Users/AuthenticateByName');
    final payload = jsonEncode({
      'Username': username.trim(),
      'Pw': password,
    });

    _HttpResult resp;
    try {
      resp = await _request('POST', uri, headers: _authHeaders(), body: payload);
    } catch (firstError) {
      // If user typed https:// on Jellyfin's plain HTTP port 8096, automatically fall back to http://
      if (base.startsWith('https://') && base.contains(':8096')) {
        base = base.replaceFirst('https://', 'http://');
        uri = Uri.parse('$base/Users/AuthenticateByName');
        resp = await _request('POST', uri, headers: _authHeaders(), body: payload);
      } else {
        rethrow;
      }
    }

    // Follow 301/302/307/308 redirects (e.g. HTTP -> HTTPS reverse proxy)
    if (resp.statusCode == 301 ||
        resp.statusCode == 302 ||
        resp.statusCode == 307 ||
        resp.statusCode == 308) {
      final loc = resp.location;
      if (loc != null && loc.isNotEmpty) {
        final redirected = uri.resolve(loc);
        base = '${redirected.scheme}://${redirected.authority}';
        resp = await _request('POST', redirected, headers: _authHeaders(), body: payload);
      }
    } else if (resp.finalUrl != null && resp.finalUrl!.isNotEmpty) {
      final finalUri = Uri.tryParse(resp.finalUrl!);
      if (finalUri != null && finalUri.hasAuthority) {
        base = '${finalUri.scheme}://${finalUri.authority}';
      }
    }

    if (resp.statusCode != 200) {
      final detail = resp.body.trim();
      final shortDetail = detail.length > 120 ? '${detail.substring(0, 120)}...' : detail;
      throw Exception('HTTP ${resp.statusCode}${shortDetail.isNotEmpty ? ': $shortDetail' : ''}');
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final user = data['User'] as Map<String, dynamic>;
    final token = data['AccessToken'] as String;

    return JellyfinSession(
      serverUrl: base,
      accessToken: token,
      userId: user['Id'] as String,
      username: (user['Name'] as String?) ?? username,
      primaryImageTag: user['PrimaryImageTag'] as String?,
    );
  }

  Future<JellyfinSession> refreshUser(JellyfinSession session) async {
    final uri = Uri.parse('${session.normalizedUrl}/Users/${session.userId}');
    final resp = await _request(
      'GET',
      uri,
      headers: _authHeaders(token: session.accessToken),
      timeout: const Duration(seconds: 12),
    );
    if (resp.statusCode != 200) return session;
    final user = jsonDecode(resp.body) as Map<String, dynamic>;
    return JellyfinSession(
      serverUrl: session.normalizedUrl,
      accessToken: session.accessToken,
      userId: session.userId,
      username: (user['Name'] as String?) ?? session.username,
      primaryImageTag: user['PrimaryImageTag'] as String?,
    );
  }

  Future<Map<PjskGroupId, List<SongItem>>> fetchProjectSekaiLibrary(JellyfinSession session) async {
    final base = session.normalizedUrl;
    final headers = _authHeaders(token: session.accessToken);

    final viewsResp = await _request(
      'GET',
      Uri.parse('$base/Users/${session.userId}/Views'),
      headers: headers,
      timeout: const Duration(seconds: 15),
    );
    if (viewsResp.statusCode != 200) {
      throw Exception('Failed to fetch views (${viewsResp.statusCode})');
    }

    final viewsJson = jsonDecode(viewsResp.body) as Map<String, dynamic>;
    final viewItems = (viewsJson['Items'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();

    Map<String, dynamic>? pjskView;
    for (final v in viewItems) {
      final name = (v['Name'] as String? ?? '').toLowerCase();
      if (name == 'project sekai' || name.contains('sekai')) {
        pjskView = v;
        break;
      }
    }
    if (pjskView == null) {
      throw Exception('Project SEKAI library not found on Jellyfin');
    }

    final parentId = pjskView['Id'] as String;
    final itemsResp = await _request(
      'GET',
      Uri.parse(
        '$base/Users/${session.userId}/Items?ParentId=$parentId&Recursive=true&Fields=Path,MediaSources,MediaStreams,Overview,ParentId',
      ),
      headers: headers,
      timeout: const Duration(seconds: 20),
    );

    if (itemsResp.statusCode != 200) {
      throw Exception('Failed to fetch library items (${itemsResp.statusCode})');
    }

    final itemsJson = jsonDecode(itemsResp.body) as Map<String, dynamic>;
    final rawItems = (itemsJson['Items'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();

    final Map<PjskGroupId, List<SongItem>> grouped = {
      for (final g in PjskGroup.all) g.id: [],
    };

    // Map folder IDs -> items
    final Map<String, PjskGroup> groupFolderById = {};
    final List<Map<String, dynamic>> songFolders = [];
    final Map<String, List<Map<String, dynamic>>> videosByParentId = {};

    for (final item in rawItems) {
      final type = item['Type'] as String? ?? '';
      final name = item['Name'] as String? ?? '';
      final id = item['Id'] as String;
      if (type == 'Folder') {
        final matchedGroup = PjskGroup.fromFolderName(name);
        if (matchedGroup != null) {
          groupFolderById[id] = matchedGroup;
        } else if (name.toLowerCase() != 'pjsk') {
          songFolders.add(item);
        }
      } else if (type == 'Video') {
        final pId = item['ParentId'] as String? ?? '';
        videosByParentId.putIfAbsent(pId, () => []).add(item);
      }
    }

    for (final folder in songFolders) {
      final folderId = folder['Id'] as String;
      final parentGroupId = folder['ParentId'] as String? ?? '';
      final group = groupFolderById[parentGroupId] ?? _inferGroupFromPath(folder['Path'] as String? ?? '');
      if (group == null) continue;

      final videos = videosByParentId[folderId] ?? const [];
      if (videos.isEmpty) continue;

      final Map<SongVersion, List<VideoVariant>> variants = {};
      for (final vid in videos) {
        final vName = vid['Name'] as String? ?? '';
        final vPath = vid['Path'] as String? ?? '';
        final detected = _detectVersion(vName, vPath);
        final version = detected.version;
        final extraLabel = detected.extraLabel;

        final vidId = vid['Id'] as String;
        final sources = (vid['MediaSources'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
        final mediaSourceId = sources.isNotEmpty ? (sources.first['Id'] as String? ?? vidId) : vidId;

        final streams = (vid['MediaStreams'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
        int videoHeight = 0;
        final subs = <SubtitleTrackInfo>[];
        for (final ms in streams) {
          if (ms['Type'] == 'Video') {
            videoHeight = (ms['Height'] as num?)?.toInt() ?? 0;
            continue;
          }
          if (ms['Type'] != 'Subtitle') continue;
          final codec = (ms['Codec'] as String? ?? '').toLowerCase();
          if (codec != 'ass' && codec != 'ssa' && codec != 'srt') continue;
          final subPath = ms['Path'] as String? ?? '';
          final langCode = (ms['Language'] as String? ?? '').toLowerCase();
          final detectedLang = _detectSubLang(subPath, langCode);
          if (detectedLang == null) continue;
          subs.add(
            SubtitleTrackInfo(
              language: detectedLang,
              videoId: vidId,
              mediaSourceId: mediaSourceId,
              streamIndex: (ms['Index'] as num).toInt(),
              path: subPath,
            ),
          );
        }

        final qualityInfo = _detectQuality(vName, vPath, videoHeight);

        variants.putIfAbsent(version, () => []).add(
              VideoVariant(
                version: version,
                itemId: vidId,
                mediaSourceId: mediaSourceId,
                name: vName,
                qualityLabel: qualityInfo.label,
                height: qualityInfo.height,
                streamUrl: '$base/Videos/$vidId/stream?static=true&api_key=${session.accessToken}',
                subtitles: subs,
                extraLabel: extraLabel,
              ),
            );
      }

      if (variants.isEmpty) continue;

      // Sort each version's quality variants highest-first and share subtitles only within matching extraLabel
      for (final entry in variants.entries) {
        entry.value.sort((a, b) => b.height.compareTo(a.height));
        final Map<String, List<SubtitleTrackInfo>> subsByLabel = {};
        for (final v in entry.value) {
          if (v.subtitles.isNotEmpty) {
            final key = v.extraLabel ?? '';
            subsByLabel.putIfAbsent(key, () => []).addAll(v.subtitles);
          }
        }
        for (int i = 0; i < entry.value.length; i++) {
          final v = entry.value[i];
          final key = v.extraLabel ?? '';
          final sharedSubs = subsByLabel[key];
          if (v.subtitles.isEmpty && sharedSubs != null && sharedSubs.isNotEmpty) {
            entry.value[i] = VideoVariant(
              version: v.version,
              itemId: v.itemId,
              mediaSourceId: v.mediaSourceId,
              name: v.name,
              qualityLabel: v.qualityLabel,
              height: v.height,
              streamUrl: v.streamUrl,
              subtitles: sharedSubs,
              extraLabel: v.extraLabel,
            );
          }
        }
      }

      final overview = folder['Overview'] as String? ?? '';
      final parsedMeta = _parseOverviewMetadata(overview);

      final imageTags = folder['ImageTags'] as Map<String, dynamic>?;
      final primaryTag = imageTags?['Primary'] as String?;
      final coverUrl = primaryTag != null
          ? '$base/Items/$folderId/Images/Primary?tag=$primaryTag&fillWidth=600&quality=92&api_key=${session.accessToken}'
          : '$base/Items/$folderId/Images/Primary?fillWidth=600&quality=92&api_key=${session.accessToken}';

      grouped[group.id]!.add(
        SongItem(
          folderId: folderId,
          title: folder['Name'] as String? ?? 'Unknown',
          group: group,
          coverUrl: coverUrl,
          variants: variants,
          producer: parsedMeta.producer,
          singers: parsedMeta.singers,
          defaultOutline: parsedMeta.outline,
        ),
      );
    }

    for (final list in grouped.values) {
      list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    }

    return grouped;
  }

  Future<String> fetchSubtitleRaw(JellyfinSession session, SubtitleTrackInfo track) async {
    final url =
        '${session.normalizedUrl}/Videos/${track.videoId}/${track.mediaSourceId}/Subtitles/${track.streamIndex}/Stream.ass';
    final resp = await _request(
      'GET',
      Uri.parse(url),
      headers: _authHeaders(token: session.accessToken),
      timeout: const Duration(seconds: 15),
    );
    if (resp.statusCode != 200) {
      throw Exception('Subtitle fetch failed (${resp.statusCode})');
    }
    return resp.body;
  }

  static PjskGroup? _inferGroupFromPath(String path) {
    final lower = path.toLowerCase();
    for (final g in PjskGroup.all) {
      if (lower.contains(g.folderName.toLowerCase())) {
        return g;
      }
    }
    return null;
  }

  static ({SongVersion version, String? extraLabel}) _detectVersion(String name, String path) {
    final combined = '$name $path'.toLowerCase();
    if (combined.contains('3dmv') || combined.contains('3mv')) {
      return (version: SongVersion.mv3d, extraLabel: null);
    }
    if (combined.contains('2dmv') || combined.contains('2mv')) {
      return (version: SongVersion.mv2d, extraLabel: null);
    }
    if (combined.contains('originalmv') || combined.contains('original mv')) {
      return (version: SongVersion.originalMv, extraLabel: null);
    }

    // Extract clean label inside parentheses, e.g. "Lavie (Connect Live - Mizuki & Airi)"
    final match = RegExp(r'\(([^)]+)\)').firstMatch(name);
    if (match != null) {
      final label = match
          .group(1)!
          .replaceAll(RegExp(r'\[\d+p\]|\[4k\]', caseSensitive: false), '')
          .trim();
      if (label.isNotEmpty) {
        return (version: SongVersion.alt, extraLabel: label);
      }
    }
    return (version: SongVersion.mv2d, extraLabel: null);
  }

  static ({String label, int height}) _detectQuality(String name, String path, int streamHeight) {
    final combined = '$name $path'.toLowerCase();
    if (combined.contains('2160p') || combined.contains('[4k]') || combined.contains(' 4k')) {
      return (label: '4K', height: 2160);
    }
    if (combined.contains('1440p')) return (label: '1440p', height: 1440);
    if (combined.contains('1080p')) return (label: '1080p', height: 1080);
    if (combined.contains('720p')) return (label: '720p', height: 720);
    if (combined.contains('480p')) return (label: '480p', height: 480);
    if (combined.contains('360p')) return (label: '360p', height: 360);

    if (streamHeight >= 2160) return (label: '4K', height: streamHeight);
    if (streamHeight >= 1440) return (label: '1440p', height: streamHeight);
    if (streamHeight >= 1080) return (label: '1080p', height: streamHeight);
    if (streamHeight >= 720) return (label: '720p', height: streamHeight);
    if (streamHeight >= 480) return (label: '480p', height: streamHeight);
    if (streamHeight > 0) return (label: '${streamHeight}p', height: streamHeight);
    return (label: 'Auto', height: 1080);
  }

  static SubtitleLanguage? _detectSubLang(String path, String langCode) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.romaji.ass') || lower.contains('.romaji.')) return SubtitleLanguage.romaji;
    if (lower.endsWith('.es.ass') || lower.contains('.es.') || langCode == 'spa' || langCode == 'es') {
      return SubtitleLanguage.es;
    }
    if (lower.endsWith('.en.ass') || lower.contains('.en.') || langCode == 'eng' || langCode == 'en') {
      return SubtitleLanguage.en;
    }
    return null;
  }

  static ({String? producer, List<String> singers, String outline}) _parseOverviewMetadata(String overview) {
    String? producer;
    List<String> singers = [];
    String outline = 'black';

    for (final part in overview.split('|')) {
      final p = part.trim();
      if (p.toLowerCase().startsWith('producer:')) {
        producer = p.substring('producer:'.length).trim();
      } else if (p.toLowerCase().startsWith('singers:')) {
        singers = p
            .substring('singers:'.length)
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      } else if (p.toLowerCase().startsWith('outline:')) {
        final o = p.substring('outline:'.length).trim().toLowerCase();
        if (o == 'white' || o == 'black') outline = o;
      }
    }
    return (producer: producer, singers: singers, outline: outline);
  }
}
