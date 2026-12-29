import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/app_icons.dart';
import '../../../core/design_system/tokens.dart';
import '../domain/chord.dart';
import '../domain/chord_sheet.dart';
import '../domain/song.dart';
import '../domain/song_repository.dart';
import 'song_page.dart';
import 'songs_providers.dart';

/// Abre o cadastro: nova música (sem [song]) ou edição.
///
/// Depois de cadastrar uma música nova, já abre a música salva.
Future<void> editSong(BuildContext context, {Song? song}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final id = await navigator.push<String>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => SongEditorPage(song: song),
    ),
  );
  if (id != null && song == null && context.mounted) {
    await openSong(context, id);
  }
}

/// Cadastro de música: dados gerais e blocos da letra com a cifra.
class SongEditorPage extends ConsumerStatefulWidget {
  const SongEditorPage({super.key, this.song});

  final Song? song;

  @override
  ConsumerState<SongEditorPage> createState() => _SongEditorPageState();
}

class _SectionDraft {
  _SectionDraft(this.type, String content)
    : controller = TextEditingController(text: content);

  final key = UniqueKey();
  SectionType type;
  final TextEditingController controller;
}

class _SongEditorPageState extends ConsumerState<SongEditorPage> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.song?.title);
  late final _artist = TextEditingController(text: widget.song?.artist);
  late final _bpm = TextEditingController(text: widget.song?.bpm?.toString());
  late MusicalKey? _key = widget.song?.originalKey;
  late final List<_SectionDraft> _sections = [
    for (final s in widget.song?.sections ?? const <SongSection>[])
      _SectionDraft(s.type, s.content),
    if (widget.song == null) ...[
      _SectionDraft(SectionType.verse, ''),
      _SectionDraft(SectionType.chorus, ''),
    ],
  ];
  bool _saving = false;
  bool _failed = false;

  bool get _editing => widget.song?.id != null;

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    _bpm.dispose();
    for (final s in _sections) {
      s.controller.dispose();
    }
    super.dispose();
  }

  /// Grava com [action]. Se falhar, avisa com [failure], mantém a tela como
  /// está e devolve `null`.
  Future<T?> _write<T extends Object>(
    Future<T> Function(SongRepository repository) action, {
    required String failure,
  }) async {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    // A falha pode ter sido na abertura do banco: tentar de novo o reabre.
    if (_failed) reopenSongsDatabase(ref);
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      return await action(ref.read(songRepositoryProvider));
    } on Object {
      // O repositório já registrou a causa.
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
        messenger.showSnackBar(
          SnackBar(
            content: Text(failure),
            duration: const Duration(seconds: 10),
          ),
        );
      }
      return null;
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final song = Song(
      id: widget.song?.id,
      title: _title.text.trim(),
      artist: _artist.text.trim(),
      originalKey: _key,
      bpm: int.tryParse(_bpm.text.trim()),
      sections: [
        for (final s in _sections)
          if (s.controller.text.trim().isNotEmpty)
            SongSection(
              type: s.type,
              content: ChordSheet.normalize(s.controller.text),
            ),
      ],
    );
    final id = await _write(
      (repository) => repository.save(song),
      failure:
          'Não foi possível salvar. O que você preencheu continua aqui. '
          'Tente de novo.',
    );
    if (id != null && mounted) Navigator.of(context).pop(id);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Apagar música?'),
        content: Text(
          '"${widget.song!.title}" sai do repertório deste aparelho.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const ValueKey('confirm-delete-song'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Apagar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final deleted = await _write(
      (repository) async {
        await repository.delete(widget.song!.id!);
        return true;
      },
      failure:
          'Não foi possível apagar. A música e o que você preencheu continuam '
          'aqui. Tente de novo.',
    );
    if (deleted != null && mounted) Navigator.of(context).pop();
  }

  void _move(int index, int offset) => setState(() {
    final item = _sections.removeAt(index);
    _sections.insert(index + offset, item);
  });

  void _remove(int index) => setState(() {
    _sections.removeAt(index).controller.dispose();
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Editar música' : 'Nova música'),
        actions: [
          if (_editing)
            IconButton(
              key: const ValueKey('delete-song'),
              tooltip: 'Apagar música',
              onPressed: _saving ? null : _delete,
              icon: const Icon(AppIcons.delete),
            ),
          // Só o ícone no topo, para caber com texto grande; o botão com
          // nome fica no fim do formulário.
          IconButton.filled(
            key: const ValueKey('save-song'),
            tooltip: 'Salvar música',
            onPressed: _saving ? null : _save,
            icon: const Icon(AppIcons.save),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSizes.readableWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      key: const ValueKey('song-title'),
                      controller: _title,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Título',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Escreva o título da música.'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      key: const ValueKey('song-artist'),
                      controller: _artist,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Artista ou compositor',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.md,
                      children: [
                        SizedBox(
                          width: 200,
                          child: DropdownButtonFormField<MusicalKey?>(
                            key: const ValueKey('song-key'),
                            initialValue: _key,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Tom original',
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              const DropdownMenuItem(
                                value: null,
                                child: Text('Não informado'),
                              ),
                              for (final k in MusicalKey.all)
                                DropdownMenuItem(value: k, child: Text(k.name)),
                            ],
                            onChanged: (k) => setState(() => _key = k),
                          ),
                        ),
                        SizedBox(
                          width: 160,
                          child: TextFormField(
                            key: const ValueKey('song-bpm'),
                            controller: _bpm,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'BPM',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              final text = (value ?? '').trim();
                              if (text.isEmpty) return null;
                              final bpm = int.tryParse(text);
                              if (bpm == null ||
                                  bpm < Song.minBpm ||
                                  bpm > Song.maxBpm) {
                                return 'De ${Song.minBpm} a ${Song.maxBpm}.';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Letra e cifra', style: theme.textTheme.titleLarge),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Escreva o acorde entre colchetes antes da sílaba em '
                      'que ele entra: [G]Santo, [D/F#]santo. Também dá para '
                      'colar a cifra com os acordes na linha de cima: ao '
                      'salvar, o app encaixa cada acorde no lugar.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (final (i, section) in _sections.indexed)
                      _SectionEditor(
                        key: section.key,
                        index: i,
                        draft: section,
                        isFirst: i == 0,
                        isLast: i == _sections.length - 1,
                        onTypeChanged: (t) => setState(() => section.type = t),
                        onMoveUp: () => _move(i, -1),
                        onMoveDown: () => _move(i, 1),
                        onRemove: () => _remove(i),
                      ),
                    OutlinedButton.icon(
                      key: const ValueKey('add-section'),
                      onPressed: () => setState(
                        () =>
                            _sections.add(_SectionDraft(SectionType.verse, '')),
                      ),
                      icon: const Icon(AppIcons.add),
                      label: const Text('Adicionar bloco'),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton.icon(
                      key: const ValueKey('save-song-bottom'),
                      onPressed: _saving ? null : _save,
                      icon: const Icon(AppIcons.save),
                      label: const Text('Salvar música'),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionEditor extends StatelessWidget {
  const _SectionEditor({
    super.key,
    required this.index,
    required this.draft,
    required this.isFirst,
    required this.isLast,
    required this.onTypeChanged,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onRemove,
  });

  final int index;
  final _SectionDraft draft;
  final bool isFirst;
  final bool isLast;
  final ValueChanged<SectionType> onTypeChanged;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final number = index + 1;
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 200,
                  child: DropdownButtonFormField<SectionType>(
                    key: ValueKey('section-type-$index'),
                    initialValue: draft.type,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Bloco $number',
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      for (final t in SectionType.values)
                        DropdownMenuItem(value: t, child: Text(t.label)),
                    ],
                    onChanged: (t) {
                      if (t != null) onTypeChanged(t);
                    },
                  ),
                ),
                IconButton(
                  tooltip: 'Subir o bloco $number',
                  onPressed: isFirst ? null : onMoveUp,
                  icon: const Icon(AppIcons.moveUp),
                ),
                IconButton(
                  tooltip: 'Descer o bloco $number',
                  onPressed: isLast ? null : onMoveDown,
                  icon: const Icon(AppIcons.moveDown),
                ),
                IconButton(
                  key: ValueKey('remove-section-$index'),
                  tooltip: 'Remover o bloco $number',
                  onPressed: onRemove,
                  icon: const Icon(AppIcons.delete),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              key: ValueKey('section-content-$index'),
              controller: draft.controller,
              minLines: 4,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              // Fonte monoespaçada: na cifra com acordes na linha de cima,
              // a coluna de cada acorde precisa bater com a letra.
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(fontFamily: 'monospace'),
              decoration: InputDecoration(
                labelText: 'Letra com acordes do bloco $number',
                alignLabelWithHint: true,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
