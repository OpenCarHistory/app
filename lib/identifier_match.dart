enum MatchResult {
  same('Concordance des deux saisies'),
  different('Écart · relire les deux pièces'),
  unknown('Comparaison impossible · vérifier le format et les caractères');

  const MatchResult(this.label);
  final String label;
}

enum Identifier {
  vin(
    'VIN',
    '17 lettres ou chiffres, sans I, O ni Q',
    r'^[A-HJ-NPR-Z0-9]{17}$',
  ),
  plate(
    'Plaque',
    'Format français AA-123-AA, sans I, O ni U',
    r'^[A-HJ-NP-TV-Z]{2}[0-9]{3}[A-HJ-NP-TV-Z]{2}$',
  );

  const Identifier(this.label, this.hint, this.pattern);
  final String label;
  final String hint;
  final String pattern;

  // Refuser les caractères étrangers avant la conversion en majuscules.
  String? _normalize(String input) {
    if (RegExp(r'[^a-zA-Z0-9 -]').hasMatch(input)) return null;
    final text = input.replaceAll(RegExp('[ -]'), '').toUpperCase();
    return RegExp(pattern).hasMatch(text) ? text : null;
  }

  MatchResult compare(String first, String second) {
    final a = _normalize(first);
    final b = _normalize(second);
    if (a == null || b == null) return MatchResult.unknown;
    return a == b ? MatchResult.same : MatchResult.different;
  }
}
