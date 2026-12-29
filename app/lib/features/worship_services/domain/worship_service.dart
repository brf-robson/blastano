import 'calendar_date.dart';
import 'service_item.dart';

/// Nome, data e hora de um culto.
class ServiceDetails {
  const ServiceDetails({
    required this.title,
    required this.date,
    required this.startMinutes,
  });

  final String title;
  final CalendarDate date;

  /// Hora de início, em minutos desde a meia-noite (0 a 1439).
  final int startMinutes;
}

/// Um culto com o roteiro na ordem.
class WorshipService {
  const WorshipService({
    required this.id,
    required this.details,
    required this.items,
  });

  final String id;
  final ServiceDetails details;
  final List<ServiceItem> items;
}

/// Linha da lista de cultos (sem os itens).
class WorshipServiceSummary {
  const WorshipServiceSummary({
    required this.id,
    required this.details,
    required this.itemCount,
  });

  final String id;
  final ServiceDetails details;
  final int itemCount;
}
