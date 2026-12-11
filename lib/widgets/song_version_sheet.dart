import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/pjsk_data.dart';

typedef VersionSelectionCallback = void Function(SongVersion version, {VideoVariant? variant});

class SongVersionSheet extends StatelessWidget {
  final SongItem song;
  final AppStrings strings;
  final VersionSelectionCallback onSelectVersion;

  const SongVersionSheet({
    super.key,
    required this.song,
    required this.strings,
    required this.onSelectVersion,
  });

  @override
  Widget build(BuildContext context) {
    final accent = song.group.accentColor;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF131420),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: accent.withValues(alpha: 0.55), width: 1.5),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    song.coverUrl,
                    width: 68,
                    height: 68,
                    cacheWidth: 200,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 68,
                      height: 68,
                      color: const Color(0xFF1D1F31),
                      child: Icon(Icons.music_note_rounded, color: accent),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (song.producer != null && song.producer!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          song.producer!,
                          style: const TextStyle(color: Colors.white60, fontSize: 12.5),
                        ),
                      ],
                      if (song.singers.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            for (final singer in song.singers)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: CharacterColors.colorFor(singer),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      singer,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              strings.chooseVersion.toUpperCase(),
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.55,
              children: [
                _VersionButton(
                  label: strings.version3mv,
                  subtitle: strings.version3mvSub,
                  icon: Icons.view_in_ar_rounded,
                  accent: accent,
                  enabled: song.hasVersion(SongVersion.mv3d),
                  onTap: () => onSelectVersion(SongVersion.mv3d),
                ),
                _VersionButton(
                  label: strings.version2mv,
                  subtitle: strings.version2mvSub,
                  icon: Icons.ondemand_video_rounded,
                  accent: accent,
                  enabled: song.hasVersion(SongVersion.mv2d),
                  onTap: () => onSelectVersion(SongVersion.mv2d),
                ),
                _VersionButton(
                  label: strings.versionOriginalMv,
                  subtitle: strings.versionOrigSub,
                  icon: Icons.movie_creation_outlined,
                  accent: accent,
                  enabled: song.hasVersion(SongVersion.originalMv),
                  onTap: () => onSelectVersion(SongVersion.originalMv),
                ),
                _VersionButton(
                  label: strings.versionNone,
                  subtitle: strings.versionNoneSub,
                  icon: Icons.headphones_rounded,
                  accent: accent,
                  enabled: song.hasVersion(SongVersion.none),
                  onTap: () => onSelectVersion(SongVersion.none),
                ),
              ],
            ),
            if (song.distinctExtraVariants.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                strings.extrasSectionLabel.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              for (final altVar in song.distinctExtraVariants)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: () => onSelectVersion(SongVersion.alt, variant: altVar),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: accent.withValues(alpha: 0.45)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.live_tv_rounded, color: accent, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                altVar.extraLabel ?? altVar.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Icon(Icons.play_arrow_rounded, color: accent),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ],
          ),
        ),
      ),
    );
  }
}

class _VersionButton extends StatelessWidget {
  final String label;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final bool enabled;
  final VoidCallback onTap;

  const _VersionButton({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: enabled ? accent.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.04),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: enabled ? accent.withValues(alpha: 0.45) : Colors.white10,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: enabled ? accent : Colors.white24,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: enabled ? Colors.white : Colors.white38,
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: enabled ? Colors.white60 : Colors.white24,
                        fontSize: 11,
                      ),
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
