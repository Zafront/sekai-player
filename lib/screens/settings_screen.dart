import 'package:flutter/material.dart';
import '../models/pjsk_data.dart';
import '../state/app_state.dart';

class SettingsScreen extends StatelessWidget {
  final AppState state;

  const SettingsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final s = state.strings;
        final session = state.session;
        final avatarUrl = session?.avatarUrl;

        return Scaffold(
          backgroundColor: const Color(0xFF0A0B13),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: Text(s.settingsTitle),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // Account Card
              if (session != null)
                _SectionCard(
                  title: s.accountSection,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: const Color(0xFF23263B),
                            backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                            child: avatarUrl == null
                                ? Text(
                                    session.username.isNotEmpty
                                        ? session.username[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(color: Colors.white, fontSize: 20),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  session.username,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${s.serverLabel}: ${session.normalizedUrl}',
                                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => state.loadLibrary(),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: Text(s.refreshLibrary),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFFF8888),
                                side: const BorderSide(color: Color(0x66FF8888)),
                              ),
                              onPressed: () async {
                                await state.logout();
                                if (context.mounted) {
                                  Navigator.of(context).popUntil((r) => r.isFirst);
                                }
                              },
                              icon: const Icon(Icons.logout_rounded, size: 18),
                              label: Text(s.logout),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 14),

              // Interface Language
              _SectionCard(
                title: s.interfaceLanguage,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'es', label: Text('Español')),
                        ButtonSegment(value: 'en', label: Text('English')),
                      ],
                      selected: {state.language},
                      onSelectionChanged: (sel) => state.setLanguage(sel.first),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s.languageNote,
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Subtitles settings
              _SectionCard(
                title: s.subtitleSettings,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.subtitleLanguage, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final lang in SubtitleLanguage.values)
                          ChoiceChip(
                            label: Text(_subLabel(s, lang)),
                            selected: state.subtitleLang == lang,
                            onSelected: (_) => state.setSubtitleLang(lang),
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
                            selected: state.secondarySubtitleLang == lang,
                            onSelected: (_) => state.setSecondarySubtitleLang(lang),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(s.prettySubs, style: const TextStyle(color: Colors.white)),
                      value: state.prettySubtitles,
                      activeThumbColor: const Color(0xFF33CCBB),
                      onChanged: (v) => state.setPrettySubtitles(v),
                    ),
                    const SizedBox(height: 8),
                    Text(s.outlineColorLabel, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: Text(s.outlineAuto),
                          selected: state.outlineMode == OutlineMode.auto,
                          onSelected: (_) => state.setOutlineMode(OutlineMode.auto),
                        ),
                        ChoiceChip(
                          label: Text(s.outlineBlack),
                          selected: state.outlineMode == OutlineMode.black,
                          onSelected: (_) => state.setOutlineMode(OutlineMode.black),
                        ),
                        ChoiceChip(
                          label: Text(s.outlineWhite),
                          selected: state.outlineMode == OutlineMode.white,
                          onSelected: (_) => state.setOutlineMode(OutlineMode.white),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(s.fontSizeLabel, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        Text('${state.subtitleFontSize.round()} px',
                            style: const TextStyle(color: Color(0xFF33CCBB))),
                      ],
                    ),
                    Slider(
                      min: 15,
                      max: 34,
                      divisions: 19,
                      value: state.subtitleFontSize,
                      activeColor: const Color(0xFF33CCBB),
                      onChanged: (v) => state.setSubtitleFontSize(v),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Default version
              _SectionCard(
                title: s.defaultVersionLabel,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(s.askEveryTime),
                      selected: state.defaultVersion == null,
                      onSelected: (_) => state.setDefaultVersion(null),
                    ),
                    for (final v in SongVersion.values.where((e) => e != SongVersion.alt))
                      ChoiceChip(
                        label: Text(_verLabel(s, v)),
                        selected: state.defaultVersion == v,
                        onSelected: (_) => state.setDefaultVersion(v),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static String _subLabel(dynamic s, SubtitleLanguage lang) {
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

  static String _verLabel(dynamic s, SongVersion v) {
    switch (v) {
      case SongVersion.mv3d:
        return s.version3mv;
      case SongVersion.mv2d:
        return s.version2mv;
      case SongVersion.originalMv:
        return s.versionOriginalMv;
      case SongVersion.none:
        return s.versionNone;
      case SongVersion.alt:
        return s.versionAlt;
    }
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141624),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              color: Color(0xFF33CCBB),
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
