import 'package:flutter/material.dart';
import '../models/pjsk_data.dart';
import '../screens/player_screen.dart';
import '../state/app_state.dart';
import 'song_version_sheet.dart';

void openSongWithVersionPicker(BuildContext context, AppState state, SongItem song) {
  final defaultVer = state.defaultVersion;
  if (defaultVer != null && song.hasVersion(defaultVer)) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlayerScreen(
          state: state,
          song: song,
          initialVersion: defaultVer,
        ),
      ),
    );
    return;
  }

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetCtx) {
      return SongVersionSheet(
        song: song,
        strings: state.strings,
        onSelectVersion: (version, {variant}) {
          Navigator.of(sheetCtx).pop();
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PlayerScreen(
                state: state,
                song: song,
                initialVersion: version,
                initialVariant: variant,
              ),
            ),
          );
        },
      );
    },
  );
}
