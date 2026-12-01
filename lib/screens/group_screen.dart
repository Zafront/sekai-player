import 'package:flutter/material.dart';
import '../models/pjsk_data.dart';
import '../state/app_state.dart';
import '../widgets/animated_group_background.dart';
import '../widgets/song_grid.dart';
import '../widgets/song_launcher.dart';

class GroupScreen extends StatelessWidget {
  final AppState state;
  final PjskGroup group;

  const GroupScreen({
    super.key,
    required this.state,
    required this.group,
  });

  @override
  Widget build(BuildContext context) {
    final strings = state.strings;
    final songs = state.songsByGroup[group.id] ?? const <SongItem>[];

    return Scaffold(
      body: AnimatedGroupBackground(
        group: group,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    ),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: group.accentColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: group.accentColor.withValues(alpha: 0.6)),
                      ),
                      child: Icon(group.icon, color: group.accentColor, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.displayName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            strings.songsCount(songs.length),
                            style: TextStyle(color: group.accentColor, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: songs.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                group.icon,
                                size: 54,
                                color: group.accentColor.withValues(alpha: 0.45),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                strings.emptyGroup,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white60, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      )
                    : SongGrid(
                        songs: songs,
                        onSongTap: (song) => openSongWithVersionPicker(context, state, song),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
