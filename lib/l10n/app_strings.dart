class AppStrings {
  final String langCode;

  const AppStrings(this.langCode);

  bool get isEs => langCode == 'es';

  String get appTitle => 'SEKAI Player';
  String get subtitleTagline =>
      isEs ? 'Vídeos y música de Project SEKAI vía Jellyfin' : 'Project SEKAI videos & music via Jellyfin';

  // Login
  String get loginTitle => isEs ? 'Conectar a Jellyfin' : 'Connect to Jellyfin';
  String get serverUrlLabel => isEs ? 'URL del servidor Jellyfin' : 'Jellyfin server URL';
  String get serverUrlHint => 'https://jellyfin.example.com:8096';
  String get usernameLabel => isEs ? 'Usuario' : 'Username';
  String get passwordLabel => isEs ? 'Contraseña' : 'Password';
  String get loginButton => isEs ? 'Iniciar sesión' : 'Sign in';
  String get loggingIn => isEs ? 'Conectando...' : 'Connecting...';
  String get loginRequiredFields =>
      isEs ? 'Introduce la URL del servidor y tu usuario.' : 'Enter server URL and username.';
  String get loginFailed =>
      isEs ? 'No se pudo iniciar sesión. Revisa URL y credenciales.' : 'Sign in failed. Check URL and credentials.';

  // Home
  String get searchHint => isEs ? 'Buscar canción...' : 'Search song...';
  String get groupsSectionTitle => isEs ? 'Grupos de Project SEKAI' : 'Project SEKAI Units';
  String get searchResultsTitle => isEs ? 'Resultados de búsqueda' : 'Search results';
  String get noResults => isEs ? 'No se encontraron canciones.' : 'No songs found.';
  String get libraryLoading => isEs ? 'Cargando biblioteca...' : 'Loading library...';
  String get libraryError =>
      isEs ? 'Error al cargar la biblioteca de Jellyfin.' : 'Failed to load Jellyfin library.';
  String get retry => isEs ? 'Reintentar' : 'Retry';
  String get refresh => isEs ? 'Actualizar' : 'Refresh';
  String songsCount(int count) =>
      isEs ? (count == 1 ? '1 canción' : '$count canciones') : (count == 1 ? '1 song' : '$count songs');

  // Group Screen
  String get emptyGroup =>
      isEs ? 'Aún no hay canciones descargadas en este grupo.' : 'No downloaded songs in this unit yet.';
  String get chooseVersion => isEs ? 'Elige versión' : 'Choose version';
  String get participantsLabel => isEs ? 'Participan' : 'Featuring';
  String get producerLabel => isEs ? 'Productor' : 'Producer';
  String get version3mv => '3MV';
  String get version2mv => '2MV';
  String get versionOriginalMv => 'OriginalMV';
  String get versionNone => 'None';
  String get versionAlt => 'Extra';
  String get extrasSectionLabel =>
      isEs ? 'Versiones alternativas / Live' : 'Alternative / Live versions';
  String get version3mvSub => isEs ? 'Concierto 3DMV' : '3DMV Concert';
  String get version2mvSub => isEs ? 'Vídeo 2DMV' : '2DMV Video';
  String get versionOrigSub => isEs ? 'MV Original' : 'Original MV';
  String get versionNoneSub => isEs ? 'Solo música' : 'Music only';
  String get unavailable => isEs ? 'No disponible' : 'Unavailable';

  // Player
  String get subtitlesLabel => isEs ? 'Subtítulos' : 'Subtitles';
  String get subtitleLanguage => isEs ? 'Idioma principal' : 'Primary language';
  String get secondarySubtitle => isEs ? 'Segunda línea' : 'Secondary line';
  String get subtitleStyle => isEs ? 'Estilo de subtítulos' : 'Subtitle style';
  String get prettySubs => isEs ? 'Bonitos (colores por personaje)' : 'Pretty (character colors)';
  String get normalSubs => isEs ? 'Normales' : 'Normal';
  String get outlineColorLabel => isEs ? 'Contorno' : 'Outline';
  String get outlineAuto => isEs ? 'Auto (según canción)' : 'Auto (per song)';
  String get outlineBlack => isEs ? 'Negro' : 'Black';
  String get outlineWhite => isEs ? 'Blanco' : 'White';
  String get subOff => isEs ? 'Desactivados' : 'Off';
  String get subEs => isEs ? 'Castellano' : 'Spanish';
  String get subRomaji => 'Romaji';
  String get subEn => isEs ? 'Inglés' : 'English';
  String get fullscreen => isEs ? 'Pantalla completa' : 'Fullscreen';
  String get exitFullscreen => isEs ? 'Salir de pantalla completa' : 'Exit fullscreen';
  String get pipMode => isEs ? 'Ventana pequeña (PiP)' : 'Picture-in-Picture';
  String get versionLabel => isEs ? 'Versión' : 'Version';
  String get qualityLabel => isEs ? 'Calidad' : 'Quality';
  String get lyricsLabel => isEs ? 'Letra sincronizada' : 'Synced lyrics';
  String get audioOnlyMode => isEs ? 'Reproductor de música' : 'Music Player';

  // Settings
  String get settingsTitle => isEs ? 'Ajustes' : 'Settings';
  String get interfaceLanguage => isEs ? 'Idioma de la interfaz' : 'Interface language';
  String get languageNote => isEs
      ? 'Solo cambia los textos de la app; los nombres de las canciones se mantienen.'
      : 'Only changes app UI text; song titles stay untouched.';
  String get subtitleSettings => isEs ? 'Subtítulos' : 'Subtitles';
  String get fontSizeLabel => isEs ? 'Tamaño de letra' : 'Font size';
  String get defaultVersionLabel => isEs ? 'Versión por defecto al pulsar canción' : 'Default version on song tap';
  String get askEveryTime => isEs ? 'Preguntar siempre' : 'Ask every time';
  String get accountSection => isEs ? 'Cuenta de Jellyfin' : 'Jellyfin Account';
  String get serverLabel => isEs ? 'Servidor' : 'Server';
  String get refreshLibrary => isEs ? 'Recargar biblioteca' : 'Reload library';
  String get logout => isEs ? 'Cerrar sesión' : 'Sign out';
}
