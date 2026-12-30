import 'dart:convert';

import 'history.dart';
import 'identifier_match.dart';
import 'inspection.dart';
import 'observation_date.dart';
import 'purchase_file.dart';
import 'timeline.dart';

const _format = 'opencarhistory-files';
const _version = 1;

/// Text of both files, for the browser's storage and for the user's own copy.
/// Empty values are left out. The VIN and plate typed in the comparison are
/// not in [PurchaseFile], so they cannot appear here.
String encodeFiles(List<PurchaseFile> files) => jsonEncode({
  'format': _format,
  'version': _version,
  'files': [for (final file in files) _encodeFile(file)],
});

/// '09/03/2023' becomes '2023-03-09' and '03/2023' becomes '2023-03', so that the
/// text does not depend on the language of the interface.
String _iso(String date) => date.split('/').reversed.join('-');

/// Throws a [FormatException] at the first unknown field or value. An older
/// version of the app then refuses a newer file instead of losing part of it.
List<PurchaseFile> decodeFiles(String text) {
  final root = _Fields(jsonDecode(text));
  if (root.take<String>('format') != _format ||
      root.take<int>('version') != _version) {
    throw const FormatException('Unknown format');
  }
  final files = root.list('files');
  if (files.length != PurchaseSession.aliases.length) {
    throw const FormatException('Unexpected number of files');
  }
  root.end();
  return [
    for (final (index, fields) in files.indexed)
      _decodeFile(PurchaseSession.aliases[index], fields),
  ];
}

Map<String, Object> _encodeFile(PurchaseFile file) => {
  if (file.reference case final car?)
    'car': {'edition': car.edition, 'row': car.row, 'cnit': car.cnit},
  if (file.model.isNotEmpty) 'model': file.model,
  if (file.mileage.isNotEmpty) 'mileage': file.mileage,
  // Kept as typed, day first, because it may still be invalid.
  if (file.declarationDate.isNotEmpty) 'date': file.declarationDate,
  if (file.fromSeller) 'fromSeller': true,
  if (file.matches.isNotEmpty)
    'matches': {
      for (final type in Identifier.values)
        if (file.matches[type] case final result?) type.name: result.name,
    },
  if (file.inspections.requireFavorable) 'requireFavorable': true,
  if (file.inspections.entries.isNotEmpty)
    'inspections': [
      for (final item in file.inspections.entries)
        {
          'source': item.source.name,
          if (item.day case final day?) 'day': _iso(formatDay(day)),
          'verdict': item.verdict.name,
          'followUp': item.followUp.name,
          'reading': ?item.reading,
          'unit': item.unit.name,
        },
    ],
  if (file.history.isNotEmpty)
    'history': [
      for (final fact in file.history)
        {
          'kind': fact.kind.name,
          if (fact.day case final day?) 'day': _iso(formatDay(day)),
          if (fact.consulted case final day?) 'consulted': _iso(formatDay(day)),
          'owners': ?fact.owners,
          'situation': fact.situation.name,
          if (fact.confirmed) 'confirmed': true,
        },
    ],
  if (file.services.isNotEmpty)
    'services': [
      for (final item in file.services)
        {
          'source': item.source.name,
          if (item.date.isNotEmpty) 'date': _iso(item.date),
          if (item.consulted case final day?) 'consulted': _iso(formatDay(day)),
          'reading': ?item.reading,
          'unit': item.unit.name,
          if (item.confirmed) 'confirmed': true,
          if (item.replacement) 'replacement': true,
          if (item.operations.isNotEmpty)
            'operations': [
              for (final value in ServiceOperation.values)
                if (item.operations.contains(value)) value.name,
            ],
        },
    ],
};

PurchaseFile _decodeFile(String alias, _Fields fields) {
  final file = PurchaseFile(alias)
    ..model = fields.text('model')
    ..mileage = fields.text('mileage')
    ..declarationDate = fields.text('date')
    ..fromSeller = fields.flag('fromSeller');
  if (fields.child('car') case final car?) {
    file.unresolved = (
      edition: car.take('edition'),
      row: car.take('row'),
      cnit: car.take('cnit'),
    );
    car.end();
  }
  if (fields.child('matches') case final matches?) {
    for (final type in Identifier.values) {
      if (matches.option(type.name, MatchResult.values) case final result?) {
        file.matches[type] = result;
      }
    }
    matches.end();
  }
  file.inspections.requireFavorable = fields.flag('requireFavorable');
  for (final item in fields.list('inspections')) {
    file.inspections.entries.add(
      Inspection(
        source: item.choice('source', InspectionSource.values),
        day: item.day('day'),
        verdict: item.choice('verdict', Verdict.values),
        followUp: item.choice('followUp', FollowUp.values),
        reading: item.count('reading', ReadingInput.inspection.maxDigits),
        unit: item.choice('unit', ReadingUnit.values),
      ),
    );
    item.end();
  }
  for (final item in fields.list('history')) {
    file.history.add(
      HistoryFact(
        kind: item.choice('kind', HistoryKind.values),
        day: item.day('day'),
        consulted: item.day('consulted'),
        owners: item.count('owners', 4),
        situation: item.choice('situation', AdministrativeNote.values),
        confirmed: item.flag('confirmed'),
      ),
    );
    item.end();
  }
  for (final item in fields.list('services')) {
    file.services.add(
      ServiceRecord(
        source: item.choice('source', ServiceSource.values),
        date: item.period('date'),
        consulted: item.day('consulted'),
        reading: item.count('reading', ReadingInput.service.maxDigits),
        unit: item.choice('unit', ReadingUnit.values),
        confirmed: item.flag('confirmed'),
        replacement: item.flag('replacement'),
        operations: item.choices('operations', ServiceOperation.values),
      ),
    );
    item.end();
  }
  fields.end();
  return file;
}

/// Reads an object field by field, then refuses what is left.
class _Fields {
  _Fields(Object? value) : _left = {..._cast<Map<String, Object?>>(value)};
  final Map<String, Object?> _left;

  static T _cast<T>(Object? value) =>
      value is T ? value : throw const FormatException('Unexpected value');

  static T _named<T extends Enum>(Object? name, List<T> values) =>
      values.where((value) => value.name == name).firstOrNull ??
      (throw const FormatException('Unknown choice'));

  T take<T>(String key) => _cast<T>(_left.remove(key));

  String text(String key) => take<String?>(key) ?? '';
  bool flag(String key) => take<bool?>(key) ?? false;

  int? count(String key, int maxDigits) {
    final value = take<int?>(key);
    if (value != null && (value < 0 || '$value'.length > maxDigits)) {
      throw const FormatException('Number out of range');
    }
    return value;
  }

  // Whether a date is in the future is not checked: a wrong clock must not make
  // the user's own files unreadable.
  DateTime? day(String key) {
    final value = period(key);
    if (value.isEmpty) return null;
    return parseDay(value) ?? (throw const FormatException('Invalid date'));
  }

  String period(String key) {
    final value = text(key).split('-').reversed.join('/');
    final full = switch (value.length) {
      0 => '01/01/2000',
      4 => '01/01/$value',
      7 => '01/$value',
      _ => value,
    };
    if (parseDay(full) == null) throw const FormatException('Invalid date');
    return value;
  }

  T choice<T extends Enum>(String key, List<T> values) =>
      _named(_left.remove(key), values);

  T? option<T extends Enum>(String key, List<T> values) =>
      _left.containsKey(key) ? choice(key, values) : null;

  Set<T> choices<T extends Enum>(String key, List<T> values) => {
    for (final name in take<List<Object?>?>(key) ?? const [])
      _named(name, values),
  };

  _Fields? child(String key) =>
      _left.containsKey(key) ? _Fields(_left.remove(key)) : null;

  List<_Fields> list(String key) => [
    for (final item in take<List<Object?>?>(key) ?? const []) _Fields(item),
  ];

  void end() {
    if (_left.isNotEmpty) throw const FormatException('Unknown field');
  }
}
