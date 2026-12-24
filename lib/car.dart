String normalize(String text) => text
    .toLowerCase()
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[àâä]'), 'a')
    .replaceAll(RegExp('[^a-z0-9]+'), ' ')
    .trim();

class Car {
  Car(this.fields);
  final List<String> fields;
  String get make => fields[0];
  String get name => fields[1];
  String get cnit => fields[2];
  String get fuel =>
      const {'GO': 'Diesel', 'ES': 'Essence', 'EL': 'Électrique'}[fields[3]] ??
      fields[3];
  double? get kw => double.tryParse(fields[4]);
  double? get mass => double.tryParse(fields[5]);
  double? get hp => kw == null ? null : kw! * 1.3596216173;
  double? get hpPerTonne =>
      hp == null || mass == null || mass! <= 0 ? null : hp! * 1000 / mass!;
  String get weight => fields[5] == fields[6] || fields[6].isEmpty
      ? fields[5]
      : '${fields[5]}–${fields[6]}';
  late final String searchKey = normalize(
    '$make $name $cnit $fuel ${fields[10]}',
  );
  bool matches(List<String> terms) => terms.every(searchKey.contains);
}
