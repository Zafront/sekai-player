import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_strings.dart';
import '../models/pjsk_data.dart';
import '../services/jellyfin_service.dart';

class AppState extends ChangeNotifier {
  final JellyfinService jellyfin = JellyfinService();

  JellyfinSession? _session;
  JellyfinSession? get session => _session;

  String? _lastServerUrl;
  String? get lastServerUrl => _lastServerUrl;

  String? _lastUsername;
  String? get lastUsername => _lastUsername;

  String _language = 'es';
  String get language => _language;
  AppStrings get strings => AppStrings(_language);

  SubtitleLanguage _subtitleLang = SubtitleLanguage.es;
  SubtitleLanguage get subtitleLang => _subtitleLang;

  SubtitleLanguage _secondarySubtitleLang = SubtitleLanguage.romaji;
  SubtitleLanguage get secondarySubtitleLang => _secondarySubtitleLang;

  bool _prettySubtitles = true;
  bool get prettySubtitles => _prettySubtitles;

  OutlineMode _outlineMode = OutlineMode.auto;
  OutlineMode get outlineMode => _outlineMode;

  double _subtitleFontSize = 22.0;
  double get subtitleFontSize => _subtitleFontSize;

  SongVersion? _defaultVersion; // null means ask every time
  SongVersion? get defaultVersion => _defaultVersion;

  bool _isLoadingLibrary = false;
  bool get isLoadingLibrary => _isLoadingLibrary;

  String? _libraryError;
  String? get libraryError => _libraryError;

  Map<PjskGroupId, List<SongItem>> _songsByGroup = {
    for (final g in PjskGroup.all) g.id: [],
  };
  Map<PjskGroupId, List<SongItem>> get songsByGroup => _songsByGroup;

  List<SongItem> get allSongs => _songsByGroup.values.expand((e) => e).toList();

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _language = prefs.getString('ui_lang') ?? 'es';
    _prettySubtitles = prefs.getBool('pretty_subs') ?? true;
    _subtitleFontSize = prefs.getDouble('sub_font_size') ?? 22.0;

    final subIdx = prefs.getInt('sub_lang') ?? SubtitleLanguage.es.index;
    _subtitleLang = SubtitleLanguage.values[subIdx.clamp(0, SubtitleLanguage.values.length - 1)];

    final secIdx = prefs.getInt('sec_sub_lang') ?? SubtitleLanguage.romaji.index;
    _secondarySubtitleLang =
        SubtitleLanguage.values[secIdx.clamp(0, SubtitleLanguage.values.length - 1)];

    final outIdx = prefs.getInt('outline_mode') ?? OutlineMode.auto.index;
    _outlineMode = OutlineMode.values[outIdx.clamp(0, OutlineMode.values.length - 1)];

    final defVerIdx = prefs.getInt('default_version') ?? -1;
    _defaultVersion = (defVerIdx >= 0 && defVerIdx < SongVersion.values.length)
        ? SongVersion.values[defVerIdx]
        : null;

    final url = prefs.getString('jf_url');
    final token = prefs.getString('jf_token');
    final userId = prefs.getString('jf_uid');
    final username = prefs.getString('jf_user');
    final imgTag = prefs.getString('jf_img_tag');
    _lastServerUrl = url;
    _lastUsername = username;

    if (url != null && token != null && userId != null && username != null) {
      _session = JellyfinSession(
        serverUrl: url,
        accessToken: token,
        userId: userId,
        username: username,
        primaryImageTag: imgTag,
      );
      notifyListeners();
      // Refresh user avatar and library silently
      _session = await jellyfin.refreshUser(_session!);
      await loadLibrary();
    } else {
      notifyListeners();
    }
  }

  Future<void> login({
    required String serverUrl,
    required String username,
    required String password,
  }) async {
    final session = await jellyfin.authenticate(
      serverUrl: serverUrl,
      username: username,
      password: password,
    );
    _session = session;
    _lastServerUrl = session.normalizedUrl;
    _lastUsername = session.username;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('jf_url', session.normalizedUrl);
    await prefs.setString('jf_token', session.accessToken);
    await prefs.setString('jf_uid', session.userId);
    await prefs.setString('jf_user', session.username);
    if (session.primaryImageTag != null) {
      await prefs.setString('jf_img_tag', session.primaryImageTag!);
    } else {
      await prefs.remove('jf_img_tag');
    }
    notifyListeners();
    await loadLibrary();
  }

  Future<void> logout() async {
    _session = null;
    _songsByGroup = {for (final g in PjskGroup.all) g.id: []};
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jf_token');
    await prefs.remove('jf_uid');
    await prefs.remove('jf_img_tag');
    notifyListeners();
  }

  Future<void> loadLibrary() async {
    final s = _session;
    if (s == null) return;
    _isLoadingLibrary = true;
    _libraryError = null;
    notifyListeners();

    try {
      _songsByGroup = await jellyfin.fetchProjectSekaiLibrary(s);
    } catch (e) {
      _libraryError = e.toString();
    } finally {
      _isLoadingLibrary = false;
      notifyListeners();
    }
  }

  Future<void> setLanguage(String lang) async {
    _language = lang;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ui_lang', lang);
  }

  Future<void> setSubtitleLang(SubtitleLanguage lang) async {
    _subtitleLang = lang;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sub_lang', lang.index);
  }

  Future<void> setSecondarySubtitleLang(SubtitleLanguage lang) async {
    _secondarySubtitleLang = lang;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sec_sub_lang', lang.index);
  }

  Future<void> setPrettySubtitles(bool val) async {
    _prettySubtitles = val;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pretty_subs', val);
  }

  Future<void> setOutlineMode(OutlineMode mode) async {
    _outlineMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('outline_mode', mode.index);
  }

  Future<void> setSubtitleFontSize(double size) async {
    _subtitleFontSize = size;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('sub_font_size', size);
  }

  Future<void> setDefaultVersion(SongVersion? version) async {
    _defaultVersion = version;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('default_version', version?.index ?? -1);
  }
}
