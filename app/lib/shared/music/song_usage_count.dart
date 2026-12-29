/// Em quantos cultos distintos uma música aparece.
class SongUsageCount {
  const SongUsageCount({required this.upcoming, required this.past});

  /// Cultos de hoje em diante, incluindo os de hoje que já começaram.
  final int upcoming;

  /// Cultos de dias anteriores.
  final int past;

  int get total => upcoming + past;

  @override
  bool operator ==(Object other) =>
      other is SongUsageCount &&
      other.upcoming == upcoming &&
      other.past == past;

  @override
  int get hashCode => Object.hash(upcoming, past);

  @override
  String toString() => 'SongUsageCount(upcoming: $upcoming, past: $past)';
}
