import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:opencarhistory/car.dart';
import 'package:opencarhistory/filters.dart';

import 'car_test.dart' show sample;

/// Made-up rows, each with a make, a name, a CNIT, a fuel and a variant.
List<Car> fictional(List<List<String>> rows) => march2015.decode(
  jsonEncode([
    for (final [make, name, cnit, fuel, tvv] in rows)
      [make, name, cnit, fuel, ...sample.sublist(4, 10), tvv],
  ]),
);

void main() {
  late List<Car> catalog;
  setUpAll(() {
    catalog = [
      for (final edition in catalogEditions)
        ...edition.decode(File(edition.asset).readAsStringSync()),
    ];
  });

  List<Car> search(
    String query, {
    List<Car>? cars,
    SearchMode mode = SearchMode.model,
  }) => candidates(cars ?? catalog, query, mode, const Filters());
  List<String> names(List<Car> cars) => [for (final car in cars) car.name];
  bool is208(Car car) => car.make == 'PEUGEOT' && car.name.startsWith('208 ');

  test('"208 essence" lists every petrol 208 before a code with 208', () {
    final results = search('208 essence');
    final expected = catalog.where((c) => is208(c) && c.energyCode == 'ES');
    expect(expected, isNotEmpty);
    expect(results.take(expected.length), expected);
    // The other rows stay reachable, after the 208s.
    expect(results.length, greaterThan(expected.length));
    expect(results.skip(expected.length).where(is208), isEmpty);
  });

  test('"208 1.6 hdi" lists the 1.6 HDi first and no other size', () {
    final results = search('208 1.6 hdi');
    final expected = catalog.where(
      (c) =>
          is208(c) &&
          c.name.contains('1.6') &&
          c.name.toLowerCase().contains('hdi'),
    );
    expect(expected, isNotEmpty);
    expect(results.take(expected.length), expected);
    expect(names(results), everyElement(contains('1.6')));
    expect(search('208 1,6 HDi'), results);
  });

  test('A word found only in a code ranks lower, and two lower still', () {
    final cars = fictional([
      ['ALPHA', 'Zeta', 'X208Y777', 'ES', 'V1'],
      ['ALPHA', 'Zeta', 'X1', 'ES', '208'],
      ['ALPHA', '208 Zeta', 'X777', 'ES', 'V1'],
      ['ALPHA', '208 777', 'X3', 'ES', 'V1'],
    ]);
    expect(names(search('208', cars: cars)), [
      '208 Zeta',
      '208 777',
      'Zeta',
      'Zeta',
    ]);
    expect(names(search('208 777', cars: cars)), [
      '208 777',
      '208 Zeta',
      'Zeta',
    ]);
  });

  test('A size is one term, with a dot or a comma, never pieces', () {
    final cars = fictional([
      ['ALPHA', 'Beta 1 GT 6', 'X16', 'GO', '1-6'],
      ['ALPHA', 'Beta 2.0 16V', 'X2', 'GO', 'V'],
      ['ALPHA', 'Beta 1.6dCi', 'X3', 'GO', 'V'],
      ['ALPHA', 'Beta 1,6 l', 'X4', 'GO', 'V'],
      ['ALPHA', 'Beta 11.6 m', 'X5', 'GO', 'V'],
    ]);
    for (final size in ['1.6', '1,6']) {
      expect(names(search(size, cars: cars)), ['Beta 1.6dCi', 'Beta 1,6 l']);
    }
  });

  test('A name that states no size stays listed, after those that match', () {
    final cars = fictional([
      ['ALPHA', 'Other', 'XBETA', 'GO', 'V'],
      ['ALPHA', 'Beta', 'X1', 'GO', 'V'],
      ['ALPHA', 'Beta 1.4', 'X2', 'GO', 'V'],
      ['ALPHA', 'Beta 1.6', 'X3', 'GO', 'V'],
    ]);
    expect(names(search('beta 1.6', cars: cars)), ['Beta 1.6', 'Beta']);
    expect(names(search('1.6', cars: cars)), ['Beta 1.6']);

    // Renault gives no size in these names.
    final results = search('Mégane 1.5 dCi');
    expect(results, isNotEmpty);
    expect(
      names(results).map(normalize),
      everyElement(allOf(contains('megane'), contains('dci'))),
    );
  });

  test('Accents and an incomplete word give the same first results', () {
    final results = search('megane dci');
    expect(results, isNotEmpty);
    expect(search('MÉGANE dCi'), results);
    expect(search('mega dci').take(results.length), results);
    expect(is208(search('peug 208').first), isTrue);
  });

  test('A complete or partial CNIT is found, an exact one first', () {
    final cars = fictional([
      ['ALPHA', 'AB12 Beta', 'X1', 'GO', 'V'],
      ['ALPHA', 'Beta', 'AB123', 'GO', 'V'],
      ['ALPHA', 'Beta', 'AB12', 'GO', 'V'],
    ]);
    expect(search('ab12', cars: cars), [cars[2], cars[0], cars[1]]);

    final car = catalog.firstWhere(is208);
    for (final mode in SearchMode.values) {
      expect(search(car.cnit, mode: mode).first.cnit, car.cnit);
      expect(search(car.cnit.substring(3), mode: mode), contains(car));
    }
    // A dot between two digits does not hide a code.
    final code = fictional([
      ['ALPHA', 'Beta', 'A1.23', 'GO', 'V'],
    ]);
    for (final mode in SearchMode.values) {
      expect(search('A1.23', cars: code, mode: mode), code);
      expect(search('A123', cars: code, mode: mode), code);
    }
  });

  test('An unknown word or size gives no result', () {
    for (final query in ['208 introuvable', '208 9.9 hdi', '9.9', '...']) {
      expect(search(query), isEmpty, reason: query);
    }
  });
}
