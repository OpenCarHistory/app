String formatDay(DateTime day) => [
  day.day.toString().padLeft(2, '0'),
  day.month.toString().padLeft(2, '0'),
  day.year.toString().padLeft(4, '0'),
].join('/');

DateTime? parseDay(String input) {
  final match = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(input);
  if (match == null) return null;
  final day = DateTime.utc(
    int.parse(match[3]!),
    int.parse(match[2]!),
    int.parse(match[1]!),
  );
  // DateTime normalise notamment le 31/02 au lieu de le rejeter.
  return day.year > 0 && formatDay(day) == input ? day : null;
}

String? validatePastDay(String? value) {
  final input = value?.trim() ?? '';
  if (input.isEmpty) return null;
  final date = parseDay(input);
  if (date == null) return 'Date attendue au format JJ/MM/AAAA';
  final now = DateTime.now();
  if (date.isAfter(DateTime.utc(now.year, now.month, now.day))) {
    return 'Cette date est dans le futur.';
  }
  return null;
}
