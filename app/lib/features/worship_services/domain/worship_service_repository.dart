import '../../../shared/music/song_usage_count.dart';
import 'calendar_date.dart';
import 'service_item.dart';
import 'worship_service.dart';

enum MoveDirection { up, down }

/// Cultos e roteiros, guardados no aparelho.
///
/// Cada escrita é gravada na hora, por inteiro ou nada. Valores fora dos
/// limites, culto ou item que não existe mais e roteiro cheio lançam uma
/// `ServiceException`.
abstract interface class WorshipServiceRepository {
  /// Todos os cultos, por data e hora.
  Stream<List<WorshipServiceSummary>> watchServices();

  /// Culto com o roteiro na ordem, ou `null` se foi apagado.
  Stream<WorshipService?> watchService(String id);

  /// Cria um culto sem itens e devolve o id, um UUID.
  Future<String> createService(ServiceDetails details);

  Future<void> updateService(String id, ServiceDetails details);

  /// Apaga o culto e os itens dele. As músicas continuam no repertório.
  Future<void> deleteService(String id);

  /// Põe um item no fim do roteiro e devolve o id dele, um UUID.
  Future<String> addItem(String serviceId, ServiceItemContent content);

  /// Troca o conteúdo do item, que fica na mesma posição.
  ///
  /// Recusa um item que esta versão não entende ([InvalidContent]).
  Future<void> updateItem(String itemId, ServiceItemContent content);

  /// Troca o item de lugar com o vizinho. Na ponta, não faz nada.
  Future<void> moveItem(String itemId, MoveDirection direction);

  Future<void> removeItem(String itemId);

  /// Em quantos cultos distintos a música está, antes e a partir de [today].
  Future<SongUsageCount> countServicesUsing(String songId, CalendarDate today);

  /// Atualiza o título guardado em todos os itens da música.
  Future<void> updateSongTitle(String songId, String title);
}
