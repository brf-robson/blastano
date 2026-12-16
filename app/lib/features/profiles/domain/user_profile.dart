/// Os três perfis de uso do Blastáno.
enum UserProfile {
  /// Membro da igreja: Culto Hoje, Bíblia e Avisos, com foco em
  /// acessibilidade (idosos, letras grandes).
  member(
    id: 'membro',
    label: 'Membro',
    description: 'Acompanhe o culto, leia a Bíblia e veja os avisos.',
  ),

  /// Equipe de louvor: repertório, cifras, escalas e roteiro.
  team(
    id: 'equipe',
    label: 'Equipe',
    description: 'Repertório, cifras, escalas e roteiro do culto.',
  ),

  /// Técnico de projeção: cabine, telas e controle ao vivo.
  technician(
    id: 'tecnico',
    label: 'Técnico',
    description: 'Cabine de projeção: Bíblia, letras e telas ao vivo.',
  );

  const UserProfile({
    required this.id,
    required this.label,
    required this.description,
  });

  /// Identificador estável, usado para persistir o perfil.
  final String id;

  /// Nome exibido.
  final String label;

  /// Frase curta que explica o perfil na tela de seleção.
  final String description;

  static UserProfile? fromId(String? id) {
    for (final profile in values) {
      if (profile.id == id) return profile;
    }
    return null;
  }
}
