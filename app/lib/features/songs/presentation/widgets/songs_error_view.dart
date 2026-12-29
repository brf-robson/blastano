import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design_system/tokens.dart';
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
    final theme = Theme.of(context);
    final details = switch (error) {
      SongsDatabaseException(:final message) => message,
      _ => 'Tente de novo. Se continuar, feche o app e abra outra vez.',
    };
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.readableWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                liveRegion: true,
                child: Column(
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      details,
                      style: theme.textTheme.bodyLarge,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                key: const ValueKey('retry-songs'),
                onPressed: () => reopenSongsDatabase(ref),
                child: const Text('Tentar de novo'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
