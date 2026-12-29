import 'dart:convert';

import 'public_page.dart';

const _folded = {
  'éèêë': 'e',
  'àâä': 'a',
  'îïìí': 'i',
  'ôöòó': 'o',
  'ûüùú': 'u',
  'ç': 'c',
  'œ': 'oe',
};
final _letters = {
  for (final MapEntry(:key, :value) in _folded.entries)
    for (final unit in key.codeUnits) unit: value,
};

/// Un seul passage, car la première recherche prépare chaque fiche chargée.
String normalize(String text) {
  final result = StringBuffer();
  var gap = false;
  for (final unit in text.toLowerCase().codeUnits) {
    final plain =
        (unit >= 0x61 && unit <= 0x7a) || (unit >= 0x30 && unit <= 0x39);
    final folded = plain ? null : _letters[unit];
    if (!plain && folded == null) {
      gap = true;
      continue;
    }
    if (gap && result.isNotEmpty) result.write(' ');
    gap = false;
    if (plain) {
      result.writeCharCode(unit);
    } else {
      result.write(folded);
    }
  }
  return result.toString();
}

const march2015 = CatalogEdition(
  sourceId: 'ademe',
  editionId: '2015-03',
  label: 'ADEME · Mars 2015',
  asset: 'assets/ademe.json',
  schemaVersion: 1,
  publicNotice: PublicPage.ademe,
  license: 'Licence Ouverte',
);

const march2014 = CatalogEdition(
  sourceId: 'ademe',
  editionId: '2014-03',
  label: 'ADEME · Mars 2014',
  asset: 'assets/ademe-2014-03.json',
  schemaVersion: 1,
  publicNotice: PublicPage.ademe,
  license: 'Licence Ouverte',
);

/// Ordre de chargement et d’affichage, de la plus récente à la plus ancienne.
const catalogEditions = [march2015, march2014];
const catalogLabel = 'Catalogue ADEME · Mars 2015 et 2014';

/// Le format historique n'a pas d'en-tête. Le descripteur fixe son contrat.
class CatalogEdition {
  const CatalogEdition({
    required this.sourceId,
    required this.editionId,
    required this.label,
    required this.asset,
    required this.schemaVersion,
    this.publicNotice,
    this.license,
  });

  final String sourceId;
  final String editionId;
  final String label;
  final String asset;
  final int schemaVersion;
  final PublicPage? publicNotice;
  final String? license;

  String get id => '$sourceId/$editionId';

  List<Car> decode(String json) {
    if (schemaVersion != 1) {
      throw FormatException('Schéma inconnu pour $id');
    }
    final rows = jsonDecode(json);
    if (rows is! List || rows.isEmpty) {
      throw FormatException('Catalogue vide ou invalide pour $id');
    }
    return [for (var i = 0; i < rows.length; i++) _readRow(rows[i], i + 1)];
  }

  Car _readRow(Object? row, int number) {
    if (row is! List ||
        row.length != 11 ||
        !row.every((value) => value is String) ||
        row.take(3).any((value) => (value as String).trim().isEmpty)) {
      throw FormatException('Ligne invalide $id/$number');
    }
    return Car._(this, number, List<String>.unmodifiable(row));
  }
}

class Car {
  Car._(this.edition, this.rowNumber, this.raw);

  final CatalogEdition edition;
  final int rowNumber;
  final List<String> raw;
  String get id => '${edition.id}/$rowNumber';

  // Ordre v1 défini par FIELDS dans tools/catalog.py et docs/CATALOGUE.md.
  String get make => raw[0];
  String get name => raw[1];
  String get cnit => raw[2];
  String get energyCode => raw[3];
  double? get kw => _number(raw[4]);
  double? get mass => _number(raw[5], positive: true);
  double? get maxMass => _number(raw[6], positive: true);
  double? get consumption => _number(raw[7]);
  double? get co2 => _number(raw[8]);
  String get gearbox => raw[9];
  String get tvv => raw[10];

  static final _decimal = RegExp(r'^\d+([.,]\d+)?$');

  static double? _number(String raw, {bool positive = false}) {
    if (!_decimal.hasMatch(raw)) return null;
    final value = double.tryParse(raw.replaceFirst(',', '.'));
    if (value == null || !value.isFinite || (positive && value == 0)) {
      return null;
    }
    return value;
  }

  String get fuel =>
      const {'GO': 'Diesel', 'ES': 'Essence', 'EL': 'Électrique'}[energyCode] ??
      energyCode;
  double? get hp {
    final power = kw;
    if (power == null) return null;
    final result = power * 1.3596216173;
    return result.isFinite ? result : null;
  }

  double? get hpPerTonne {
    final power = hp;
    final kg = mass;
    if (power == null || kg == null) return null;
    final ratio = power * 1000 / kg;
    return ratio.isFinite ? ratio : null;
  }

  String? get weight {
    final min = mass;
    final max = maxMass;
    if (min == null || (max != null && max < min)) return null;
    return max == null || min == max ? raw[5] : '${raw[5]}–${raw[6]}';
  }

  late final String code = normalize(cnit).replaceAll(' ', '');
  late final String searchKey = normalize('$make $name $cnit $fuel $tvv');
  bool matches(List<String> terms) => terms.every(searchKey.contains);
}

/// Le schéma v1 n’identifie pas le cycle de mesure de la consommation et du CO₂.
Iterable<String> differences(Car left, Car right) sync* {
  final measures = <(String, String, double? Function(Car))>[
    ('Puissance', 'kW', (c) => c.kw),
    ('Masse minimale', 'kg', (c) => c.weight == null ? null : c.mass),
    (
      'Puissance par tonne',
      'ch/t',
      (c) => c.weight == null ? null : c.hpPerTonne,
    ),
  ];
  for (final (label, unit, read) in measures) {
    final a = read(left), b = read(right);
    if (a == null || b == null) {
      yield '$label · écart indisponible';
      continue;
    }
    final delta = b - a;
    final sign = delta == 0
        ? ''
        : delta < 0
        ? '-'
        : '+';
    final value = delta
        .abs()
        .toStringAsFixed(1)
        .replaceFirst(RegExp(r'\.0$'), '')
        .replaceFirst('.', ',');
    yield '$label · $sign${value == "0" && delta != 0 ? "< 0,1" : value} $unit';
  }
  for (final (label, a, b) in [
    ('Énergie', left.fuel, right.fuel),
    ('Boîte', left.gearbox, right.gearbox),
    ('Variante', left.tvv, right.tvv),
  ]) {
    if (a.isNotEmpty && b.isNotEmpty && a != b)
      yield '$label · $a à gauche, $b à droite';
  }
}
