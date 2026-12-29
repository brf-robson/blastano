import '../../../shared/bible/passage_ref.dart';
import '../../../shared/music/chord.dart';

/// Um item do roteiro. O [id] não muda ao mover nem ao editar.
class ServiceItem {
  const ServiceItem({required this.id, required this.content});

  final String id;
  final ServiceItemContent content;
}

/// O que o item mostra, conforme o tipo.
sealed class ServiceItemContent {
  const ServiceItemContent();
}

/// Uma música do repertório.
class SongContent extends ServiceItemContent {
  const SongContent({required this.songId, required this.title, this.key});

  /// UUID da música. Ela pode já ter sido apagada do repertório.
  final String songId;

  /// Último título conhecido, para quando a música não existir mais.
  final String title;

  /// Tom deste culto; nulo para acompanhar o tom original.
  final MusicalKey? key;
}

/// Uma leitura bíblica. Cada pessoa lê na tradução que escolheu.
class ReadingContent extends ServiceItemContent {
  const ReadingContent(this.passage);

  final PassageRef passage;
}

/// Um aviso, que aparece só no roteiro.
class NoticeContent extends ServiceItemContent {
  const NoticeContent({required this.title, this.text = ''});

  final String title;
  final String text;
}

/// A pregação. Tudo é opcional.
class SermonContent extends ServiceItemContent {
  const SermonContent({this.theme = '', this.preacher = '', this.passage});

  final String theme;
  final String preacher;

  /// Texto-base.
  final PassageRef? passage;
}

/// Uma linha do banco que esta versão não entende.
///
/// Só vem da leitura. O item pode ser movido e removido, mas não editado.
class InvalidContent extends ServiceItemContent {
  const InvalidContent(this.type);

  /// O tipo gravado, para diagnóstico.
  final String type;
}
