import 'package:flutter/material.dart';
import '../models/pjsk_data.dart';

class SongGrid extends StatelessWidget {
  final List<SongItem> songs;
  final ValueChanged<SongItem> onSongTap;

  const SongGrid({
    super.key,
    required this.songs,
    required this.onSongTap,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 12,
        mainAxisSpacing: 16,
        childAspectRatio: 0.76,
      ),
      itemCount: songs.length,
      itemBuilder: (context, index) {
        final song = songs[index];
        return _SongGridTile(
          song: song,
          onTap: () => onSongTap(song),
        );
      },
    );
  }
}

class _SongGridTile extends StatelessWidget {
  final SongItem song;
  final VoidCallback onTap;

  const _SongGridTile({required this.song, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: song.group.accentColor.withValues(alpha: 0.45),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: song.group.accentColor.withValues(alpha: 0.18),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: Image.network(
                  song.coverUrl,
                  fit: BoxFit.cover,
                  cacheWidth: 420,
                  errorBuilder: (_, _, _) => Container(
                    color: const Color(0xFF1A1C2B),
                    child: Icon(
                      Icons.music_note_rounded,
                      color: song.group.accentColor,
                      size: 36,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            song.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}
