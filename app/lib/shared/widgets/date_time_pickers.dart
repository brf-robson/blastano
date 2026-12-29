import 'package:material_ui/material_ui.dart';

import '../../core/design_system/tokens.dart';

/// Até este tamanho de texto, o calendário e o relógio cabem. Acima dele, os
/// números são cortados ou ficam uns sobre os outros, e os seletores abrem só
/// com campos de digitação.
const _maxGraphicScale = 1.3;

/// Abaixo desta largura, já com texto acima de 100% o ano do calendário some e
/// os números do relógio encostam uns nos outros.
const _narrowWidth = 360.0;

/// Teto do texto dentro dos seletores: acima dele, nem a digitação cabe.
const _maxPickerScale = 2.0;

bool _typeOnly(BuildContext context) {
  final narrow = MediaQuery.sizeOf(context).width < _narrowWidth;
  return MediaQuery.textScalerOf(context).scale(1) >
      (narrow ? 1.0 : _maxGraphicScale);
}

/// Pede uma data. Devolve nulo se a pessoa cancelar.
///
/// Use no lugar de `showDatePicker`, que corta os dias com texto grande.
Future<DateTime?> pickDate(
  BuildContext context, {
  DateTime? initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) => showDatePicker(
  context: context,
  initialDate: initialDate,
  firstDate: firstDate,
  lastDate: lastDate,
  initialEntryMode: _typeOnly(context)
      ? DatePickerEntryMode.inputOnly
      : DatePickerEntryMode.calendar,
  // Os textos padrão ("Selecione a data", "Formato inválido.") são cortados
  // com texto em 200%.
  helpText: 'Data',
  errorFormatText: 'Data inválida.',
  errorInvalidText: 'Fora do período.',
  builder: (context, child) => _PickerFrame(child: child!),
);

/// Pede uma hora, sempre em 24 h. Devolve nulo se a pessoa cancelar.
///
/// Use no lugar de `showTimePicker`, que não cabe com texto grande.
Future<TimeOfDay?> pickTime(
  BuildContext context, {
  required TimeOfDay initialTime,
}) => showTimePicker(
  context: context,
  initialTime: initialTime,
  initialEntryMode: _typeOnly(context)
      ? TimePickerEntryMode.inputOnly
      : TimePickerEntryMode.dial,
  builder: (context, child) => _PickerFrame(child: child!),
);

/// Ajustes para os seletores caberem em 320 px de largura.
class _PickerFrame extends StatelessWidget {
  const _PickerFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxPickerScale,
      child: Theme(
        data: theme.copyWith(
          textTheme: text.copyWith(
            // Campo da data: "dd/mm/aaaa" inteiro com texto em 200%.
            bodyLarge: text.bodyLarge?.copyWith(letterSpacing: 0),
            // Mensagem de erro da hora.
            bodyMedium: text.bodyMedium?.copyWith(height: 1.2),
          ),
          datePickerTheme: theme.datePickerTheme.copyWith(
            // No tamanho padrão (32), "qua., 29 de set." não cabe.
            headerHeadlineStyle: text.titleLarge,
          ),
          inputDecorationTheme: theme.inputDecorationTheme.copyWith(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.md,
            ),
          ),
          timePickerTheme: theme.timePickerTheme.copyWith(
            padding: const EdgeInsets.all(AppSpacing.md),
            helpTextStyle: text.bodyMedium?.copyWith(height: 1.2),
          ),
        ),
        child: child,
      ),
    );
  }
}
