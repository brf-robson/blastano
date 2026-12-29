import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

/// Ícones do Blastáno, num lugar só.
///
/// A família é o Material Symbols arredondado: traço macio e amigável,
/// com eixos variáveis (peso, preenchimento e grau). Cada ícone sai
/// vazado quando inativo e preenchido quando selecionado; o peso e o grau
/// vêm do tema (mais grossos no alto contraste).
///
/// Use sempre estes nomes em vez de `Icons.*` ou `Symbols.*` direto, para
/// que um mesmo conceito tenha sempre o mesmo desenho no app inteiro.
abstract final class AppIcons {
  // Perfil Membro.
  static const serviceToday = Symbols.church_rounded;
  static const bible = Symbols.menu_book_rounded;
  static const notices = Symbols.campaign_rounded;

  // Perfil Equipe.
  static const repertoire = Symbols.library_music_rounded;
  static const schedules = Symbols.calendar_month_rounded;
  static const serviceOrder = Symbols.format_list_numbered_rounded;
  static const sermon = Symbols.record_voice_over_rounded;

  // Perfil Técnico.
  static const projectionBooth = Symbols.present_to_all_rounded;
  static const settings = Symbols.tune_rounded;

  // Perfis.
  static const memberProfile = Symbols.group_rounded;
  static const teamProfile = Symbols.queue_music_rounded;
  static const technicianProfile = projectionBooth;
  static const person = Symbols.person_rounded;

  // Aparência e ações.
  static const appearance = Symbols.contrast_rounded;
  static const textSmaller = Symbols.text_decrease_rounded;
  static const textLarger = Symbols.text_increase_rounded;
  static const selected = Symbols.check_circle_rounded;
  static const search = Symbols.search_rounded;
  static const copy = Symbols.content_copy_rounded;
  static const delete = Symbols.delete_rounded;
  static const close = Symbols.close_rounded;
  static const info = Symbols.info_rounded;
  static const previous = Symbols.chevron_left_rounded;
  static const next = Symbols.chevron_right_rounded;

  // Bíblia.
  static const translation = Symbols.translate_rounded;
  static const compare = Symbols.compare_rounded;
  static const favorite = Symbols.bookmark_rounded;
  static const marks = Symbols.bookmarks_rounded;
  static const note = Symbols.edit_note_rounded;

  // Músicas e cifras.
  static const song = Symbols.music_note_rounded;
  static const add = Symbols.add_rounded;
  static const edit = Symbols.edit_rounded;
  static const save = Symbols.check_rounded;
  static const transposeUp = Symbols.add_rounded;
  static const transposeDown = Symbols.remove_rounded;
  static const resetKey = Symbols.restart_alt_rounded;
  static const chords = Symbols.piano_rounded;
  static const tempo = Symbols.timer_rounded;
  static const moveUp = Symbols.arrow_upward_rounded;
  static const moveDown = Symbols.arrow_downward_rounded;

  /// Peso do traço (100 a 700). Um pouco acima do padrão (400) para
  /// leitura fácil; mais grosso no alto contraste.
  static const weight = 500.0;
  static const highContrastWeight = 600.0;

  /// Grau: engrossa o traço sem mudar o tamanho (−25 a 200).
  static const highContrastGrade = 200.0;
}

/// Marca do Blastáno: um broto saindo de um livro aberto ("Semeando a
/// Palavra"; βλαστάνω = germinar, brotar).
///
/// Desenhada na mesma grade 24 × 24 dos ícones, segue a cor e o tamanho
/// do [IconTheme] como um ícone comum.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size, this.color, this.semanticLabel});

  static const asset = 'assets/icons/blastano.svg';

  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final side = size ?? iconTheme.size ?? 24;
    final paint = color ?? iconTheme.color ?? const Color(0xFF000000);
    return SvgPicture.asset(
      asset,
      width: side,
      height: side,
      colorFilter: ColorFilter.mode(paint, BlendMode.srcIn),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}
