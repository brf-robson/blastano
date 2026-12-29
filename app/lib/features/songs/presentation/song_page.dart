import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/app_icons.dart';
import '../../../core/design_system/tokens.dart';
import '../domain/chord.dart';
import '../domain/chord_sheet.dart';
import '../domain/song.dart';
import 'song_editor_page.dart';
import 'songs_providers.dart';
import 'widgets/chord_sheet_view.dart';
import 'widgets/songs_error_view.dart';

/// Abre a música para leitura, com transposição.
Future<void> openSong(BuildContext context, String id) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<void>(builder: (_) => SongPage(songId: id)));

/// Letra e cifra de uma música, com troca de tom em tempo real.
class SongPage extends ConsumerWidget {
  const SongPage({super.key, required this.songId});

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = ref.watch(songProvider(songId));
    final loaded = song.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(loaded?.title ?? 'Música'),
        actions: [
          if (loaded != null)
            IconButton(
              key: const ValueKey('edit-song'),
              tooltip: 'Editar música',
              onPressed: () => editSong(context, song: loaded),
              icon: const Icon(AppIcons.edit),
            ),
        ],
      ),
      body: switch (song) {
        AsyncData(:final value?) => _SongBody(song: value),
        AsyncData() => const Center(child: Text('Esta música foi apagada.')),
        AsyncError(:final error) => SongsErrorView(
          title: 'Não foi possível abrir a música.',
          error: error,
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _SongBody extends ConsumerWidget {
  const _SongBody({required this.song});

  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semitones = ref.watch(transpositionProvider(song.id!));
    final showChords = ref.watch(showChordsProvider);
    final targetKey = song.originalKey?.transpose(semitones);
    final flats = flatsFor(targetKey: targetKey, semitones: semitones);
    final labels = song.sectionLabels;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.readableWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (song.artist.isNotEmpty)
                  Text(song.artist, style: theme.textTheme.titleMedium),
                if (song.bpm case final bpm?)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Row(
                      children: [
                        const Icon(AppIcons.tempo, size: 20),
                        const SizedBox(width: AppSpacing.xs),
                        Text('$bpm BPM', style: theme.textTheme.bodyLarge),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                _TransposeBar(
                  song: song,
                  semitones: semitones,
                  showChords: showChords,
                ),
                const SizedBox(height: AppSpacing.md),
                if (song.sections.isEmpty)
                  Text(
                    'Esta música ainda não tem letra.',
                    style: theme.textTheme.bodyLarge,
                  ),
                for (final (i, section) in song.sections.indexed) ...[
                  Semantics(
                    header: true,
                    child: Text(
                      labels[i],
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ChordSheetView(
                    key: ValueKey('section-$i'),
                    content: ChordSheet.transpose(
                      section.content,
                      semitones,
                      flats: flats,
                    ),
                    showChords: showChords,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Botões de meio tom para baixo e para cima, tom atual e "tom original".
///
/// Os botões − e + vêm antes do nome do tom: assim não mudam de lugar
/// quando o nome cresce ("G" → "Ab (+1)"), e dá para tocar várias vezes
/// seguidas sem errar.
class _TransposeBar extends ConsumerWidget {
  const _TransposeBar({
    required this.song,
    required this.semitones,
    required this.showChords,
  });

  final Song song;
  final int semitones;
  final bool showChords;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final controller = ref.read(transpositionProvider(song.id!).notifier);
    final original = song.originalKey;
    final current = original?.transpose(semitones);
    final shift = semitones == 0
        ? ''
        : ' (${semitones > 0 ? '+' : '−'}${semitones.abs()})';
    final keyText = current == null
        ? (semitones == 0 ? 'Tom original' : 'Transposta$shift')
        : 'Tom: $current$shift';

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        IconButton.outlined(
          key: const ValueKey('transpose-down'),
          tooltip: 'Descer meio tom',
          onPressed: () => controller.step(-1),
          icon: const Icon(AppIcons.transposeDown),
        ),
        IconButton.outlined(
          key: const ValueKey('transpose-up'),
          tooltip: 'Subir meio tom',
          onPressed: () => controller.step(1),
          icon: const Icon(AppIcons.transposeUp),
        ),
        Semantics(
          liveRegion: true,
          child: original == null
              ? Text(
                  keyText,
                  key: const ValueKey('current-key'),
                  style: theme.textTheme.titleMedium,
                )
              : OutlinedButton(
                  key: const ValueKey('current-key'),
                  onPressed: () async {
                    final picked = await _pickKey(context, original, current!);
                    if (picked != null) controller.toKey(original, picked);
                  },
                  child: Text(keyText),
                ),
        ),
        if (semitones != 0)
          TextButton.icon(
            key: const ValueKey('transpose-reset'),
            onPressed: controller.reset,
            icon: const Icon(AppIcons.resetKey),
            label: Text(
              original == null ? 'Tom original' : 'Voltar para $original',
            ),
          ),
        IconButton.outlined(
          key: const ValueKey('toggle-chords'),
          tooltip: showChords ? 'Mostrar só a letra' : 'Mostrar a cifra',
          isSelected: showChords,
          onPressed: ref.read(showChordsProvider.notifier).toggle,
          icon: const Icon(AppIcons.chords),
          selectedIcon: const Icon(AppIcons.chords, fill: 1),
        ),
      ],
    );
  }
}

/// Lista dos 12 tons no mesmo modo do original (maior ou menor).
Future<MusicalKey?> _pickKey(
  BuildContext context,
  MusicalKey original,
  MusicalKey current,
) => showModalBottomSheet<MusicalKey>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) {
    final keys = [
      for (final k in MusicalKey.all)
        if (k.minor == original.minor) k,
    ];
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Text(
              'Escolher o tom',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          for (final k in keys)
            ListTile(
              key: ValueKey('key-${k.name}'),
              minTileHeight: AppSizes.minTouchTarget,
              title: Text(k == original ? '$k (original)' : k.name),
              trailing: k == current ? const Icon(AppIcons.selected) : null,
              onTap: () => Navigator.of(context).pop(k),
            ),
        ],
      ),
    );
  },
);
