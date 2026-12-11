import 'dart:io';
import 'package:flutter/material.dart';
import '../models/pjsk_data.dart';
import '../state/app_state.dart';
import '../widgets/song_grid.dart';
import '../widgets/song_launcher.dart';
import 'group_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppState state;

  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final strings = state.strings;
    final session = state.session;
    if (session == null) {
      return const Scaffold(backgroundColor: Color(0xFF0A0B13));
    }
    final avatarUrl = session.avatarUrl;

    final q = _query.trim().toLowerCase();
    final filteredSongs = q.isEmpty
        ? <SongItem>[]
        : state.allSongs
            .where((s) =>
                s.title.toLowerCase().contains(q) ||
                (s.producer?.toLowerCase().contains(q) ?? false) ||
                s.singers.any((ch) => ch.toLowerCase().contains(q)))
            .toList();

    return Scaffold(
      backgroundColor: const Color(0xFF0A0B13),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF101325),
              Color(0xFF090A12),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top bar: SEKAI Player + user Jellyfin avatar + quick lang + settings
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF33CCBB), Color(0xFF884499)],
                        ),
                      ),
                      child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.appTitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            session.username,
                            style: const TextStyle(color: Colors.white54, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    // Language toggle button
                    TextButton.icon(
                      onPressed: () => state.setLanguage(state.language == 'es' ? 'en' : 'es'),
                      icon: const Icon(Icons.translate_rounded, size: 16, color: Color(0xFF33CCBB)),
                      label: Text(
                        state.language.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: strings.refresh,
                      onPressed: state.isLoadingLibrary ? null : () => state.loadLibrary(),
                      icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => SettingsScreen(state: state)),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: const Color(0xFF23263B),
                          backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                          child: avatarUrl == null
                              ? Text(
                                  session.username.isNotEmpty
                                      ? session.username[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Search bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: strings.searchHint,
                    prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF33CCBB)),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, color: Colors.white54),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                ),
              ),

              if (state.isLoadingLibrary)
                const LinearProgressIndicator(
                  minHeight: 2,
                  color: Color(0xFF33CCBB),
                  backgroundColor: Colors.transparent,
                ),

              if (state.libraryError != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${strings.libraryError}\n${state.libraryError}',
                            style: const TextStyle(color: Color(0xFFFFB4B4), fontSize: 12),
                          ),
                        ),
                        TextButton(
                          onPressed: () => state.loadLibrary(),
                          child: Text(strings.retry),
                        ),
                      ],
                    ),
                  ),
                ),

              // Main content: search results 3xN grid OR 6 Project SEKAI groups
              Expanded(
                child: _query.trim().isNotEmpty
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                            child: Text(
                              strings.searchResultsTitle,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Expanded(
                            child: filteredSongs.isEmpty
                                ? Center(
                                    child: Text(
                                      strings.noResults,
                                      style: const TextStyle(color: Colors.white54),
                                    ),
                                  )
                                : SongGrid(
                                    songs: filteredSongs,
                                    onSongTap: (song) => openSongWithVersionPicker(
                                      context,
                                      state,
                                      song,
                                    ),
                                  ),
                          ),
                        ],
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          // Mobile: 2 columns x 3 rows; PC / wide screen: 3 columns x 2 rows
                          final isDesktopGrid = !Platform.isAndroid && constraints.maxWidth >= 680;
                          final cols = isDesktopGrid ? 3 : 2;
                          final rows = isDesktopGrid ? 2 : 3;
                          const spacing = 12.0;
                          final availW = (constraints.maxWidth - 32 - spacing * (cols - 1)).clamp(200.0, 2400.0);
                          final availH = (constraints.maxHeight - 48 - spacing * (rows - 1)).clamp(240.0, 2400.0);
                          final cellW = availW / cols;
                          final cellH = (availH / rows).clamp(150.0, 340.0);
                          final aspectRatio = (cellW / cellH).clamp(0.75, 1.75);

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                                child: Text(
                                  strings.groupsSectionTitle,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: GridView.builder(
                                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: cols,
                                    crossAxisSpacing: spacing,
                                    mainAxisSpacing: spacing,
                                    childAspectRatio: aspectRatio,
                                  ),
                                  itemCount: PjskGroup.all.length,
                                  itemBuilder: (context, index) {
                                    final group = PjskGroup.all[index];
                                    final count = state.songsByGroup[group.id]?.length ?? 0;
                                    return _GroupCard(
                                      group: group,
                                      songCount: count,
                                      countText: strings.songsCount(count),
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => GroupScreen(
                                              state: state,
                                              group: group,
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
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
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  final PjskGroup group;
  final int songCount;
  final String countText;
  final VoidCallback onTap;

  const _GroupCard({
    required this.group,
    required this.songCount,
    required this.countText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: group.accentColor.withValues(alpha: 0.65),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: group.accentColor.withValues(alpha: 0.22),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16.5),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Subtle unit-tinted backdrop behind transparent character CGs
              Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.2),
                    radius: 1.0,
                    colors: [
                      group.accentColor.withValues(alpha: 0.34),
                      group.bgTopColor,
                      const Color(0xFF0A0B13),
                    ],
                  ),
                ),
              ),
              // Group artwork photo
              Image.asset(
                group.imageAsset,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                cacheWidth: 640,
                errorBuilder: (_, _, _) => Container(
                  color: group.bgTopColor,
                  child: Icon(group.icon, color: group.accentColor, size: 42),
                ),
              ),
              // Dark gradient scrim for text legibility
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.22),
                      Colors.black.withValues(alpha: 0.88),
                    ],
                    stops: const [0.35, 0.62, 1.0],
                  ),
                ),
              ),
              // Top-left unit accent bar
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 3.5,
                  color: group.accentColor,
                ),
              ),
              // Bottom text info
              Positioned(
                left: 12,
                right: 12,
                bottom: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      group.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        height: 1.15,
                        shadows: [
                          Shadow(color: Colors.black, blurRadius: 8),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: group.accentColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          countText,
                          style: TextStyle(
                            color: songCount > 0 ? group.accentColor : Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
