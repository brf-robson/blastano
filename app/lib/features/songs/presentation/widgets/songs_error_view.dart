import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/message_view.dart';
import '../../domain/songs_database_exception.dart';
import '../songs_providers.dart';

/// Aviso de que o repertório ou a música não abriu, com "Tentar de novo".
class SongsErrorView extends ConsumerWidget {
  const SongsErrorView({super.key, required this.title, required this.error});

  final String title;

  /// Só o texto de [SongsDatabaseException] aparece. Os outros erros trazem
  /// inglês e SQL, e viram um texto simples.
  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = switch (error) {
      SongsDatabaseException(:final message) => message,
      _ => 'Tente de novo. Se continuar, feche o app e abra outra vez.',
    };
    return Center(
      // Os avisos são longos: com texto grande, precisam rolar.
      child: SingleChildScrollView(
        child: Semantics(
          liveRegion: true,
          child: MessageView(
            text: '$title\n$details',
            action: FilledButton(
              key: const ValueKey('retry-songs'),
              onPressed: () => reopenSongsDatabase(ref),
              child: const Text('Tentar de novo'),
            ),
          ),
        ),
      ),
    );
  }
}
