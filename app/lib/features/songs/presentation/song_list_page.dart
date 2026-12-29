import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/app_icons.dart';
import '../../../core/design_system/tokens.dart';
import '../domain/song.dart';
import 'song_editor_page.dart';
import 'song_page.dart';
import 'songs_providers.dart';
import 'widgets/songs_error_view.dart';

/// Repertório: lista e busca de músicas, com botão para cadastrar.
class SongListPage extends ConsumerStatefulWidget {
  const SongListPage({super.key});

  @override
  ConsumerState<SongListPage> createState() => _SongListPageState();
}

class _SongListPageState extends ConsumerState<SongListPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final songs = ref.watch(songListProvider(_query.trim()));

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('add-song'),
        onPressed: () => editSong(context),
        icon: const Icon(AppIcons.add),
        label: const Text('Nova música'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: TextField(
              key: const ValueKey('song-search-field'),
              textInputAction: TextInputAction.search,
              style: theme.textTheme.titleMedium,
              decoration: const InputDecoration(
                prefixIcon: Icon(AppIcons.search),
                hintText: 'Buscar por título ou artista',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: switch (songs) {
              AsyncData(:final value) when value.isEmpty => _Empty(
                searching: _query.trim().isNotEmpty,
              ),
              AsyncData(:final value) => ListView.separated(
                // Espaço no fim para o botão flutuante não cobrir a última.
                padding: const EdgeInsets.only(bottom: 96),
                itemCount: value.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) => _SongTile(song: value[i]),
              ),
              AsyncError(:final error) => SongsErrorView(
                title: 'Não foi possível abrir o repertório.',
                error: error,
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

class _SongTile extends StatelessWidget {
  const _SongTile({required this.song});

  final SongSummary song;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (song.artist.isNotEmpty) song.artist,
      if (song.originalKey case final key?) 'Tom $key',
      if (song.bpm case final bpm?) '$bpm BPM',
    ];
    return ListTile(
      key: ValueKey('song-${song.id}'),
      minTileHeight: AppSizes.minTouchTarget + AppSpacing.md,
      leading: const Icon(AppIcons.song),
      title: Text(song.title),
      subtitle: details.isEmpty ? null : Text(details.join(' · ')),
      trailing: const Icon(AppIcons.next),
      onTap: () => openSong(context, song.id),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.searching});

  final bool searching;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Icon(AppIcons.repertoire, size: 64, color: theme.colorScheme.primary),
        const SizedBox(height: AppSpacing.md),
        Text(
          searching ? 'Nenhuma música encontrada.' : 'O repertório está vazio.',
          style: theme.textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          searching
              ? 'Confira a grafia ou busque pelo artista.'
              : 'Toque em "Nova música" para cadastrar a primeira, com letra '
                    'e cifra.',
          style: theme.textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
