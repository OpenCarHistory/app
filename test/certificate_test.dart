import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:opencarhistory/car.dart';
import 'package:opencarhistory/certificate.dart';
import 'package:opencarhistory/filters.dart';

import 'car_test.dart' show readCar, sample;

const make = CertificateField.make;
const type = CertificateField.type;
const cnit = CertificateField.cnit;
const name = CertificateField.name;
const power = CertificateField.power;
const fuel = CertificateField.fuel;

/// The sample row with other values, by position in the catalogue.
Car row([Map<int, String> values = const {}]) => readCar([
  for (final (index, value) in sample.indexed) values[index] ?? value,
]);

Fit fit(CertificateField field, String typed, [Map<int, String>? values]) =>
    CertificateQuery({field: typed}).fits(row(values ?? {}))[field]!;

void main() {
  late List<Car> catalog;
  setUpAll(() {
    catalog = [
      for (final edition in catalogEditions)
        ...edition.decode(File(edition.asset).readAsStringSync()),
    ];
  });

  List<String> ids(CertificateSearch found) => [
    for (final match in found.matches) match.car.id,
  ];

  test('D.2.1 alone gives the rows of the CNIT search, in the same order', () {
    for (final code in [
      'M10LEXVP000Y688',
      'm10-ren vp308b918',
      'M10ALFVP000G340',
      'ALFVP000',
      'INTROUVABLE',
      'SS-150-ES',
    ]) {
      expect(
        ids(CertificateSearch(catalog, {cnit: code})),
        candidates(
          catalog,
          code,
          SearchMode.cnit,
          const Filters(),
        ).map((car) => car.id),
        reason: code,
      );
    }
    final shared = CertificateSearch(catalog, {cnit: 'M10LEXVP000Y688'});
    expect(shared.matches, hasLength(2));
    expect(shared.outcome, Outcome.agreement);
  });

  test('Nothing typed, or only punctuation, is not a search', () {
    for (final typed in [
      <CertificateField, String>{},
      {cnit: ' - ', make: ''},
    ]) {
      final found = CertificateSearch([row()], typed);
      expect(CertificateQuery(typed).isEmpty, isTrue);
      expect(found.outcome, Outcome.nothing);
      expect(found.matches, isEmpty);
    }
  });

  test('D.1 matches whole words, whichever side has more of them', () {
    expect(fit(make, 'Renault'), Fit.agrees);
    expect(fit(make, 'Citroën', {0: 'CITROEN'}), Fit.agrees);
    expect(fit(make, 'MERCEDES', {0: 'MERCEDES BENZ'}), Fit.agrees);
    expect(fit(make, 'MERCEDES BENZ', {0: 'MERCEDES'}), Fit.agrees);
    expect(fit(make, 'ALFA ROMEO', {0: 'ALFA-ROMEO'}), Fit.agrees);
    expect(
      fit(make, 'LAND ROVER', {0: 'JAGUAR LAND ROVER LIMITED'}),
      Fit.agrees,
    );
    expect(fit(make, 'MERCEDES BENZ', {0: 'MERCEDES AMG'}), Fit.differs);
    expect(fit(make, 'REN'), Fit.differs);
  });

  test('D.2 ignores separators and accepts part of the code', () {
    expect(fit(type, 'variante-x'), Fit.agrees);
    expect(fit(type, 'variante'), Fit.agrees);
    expect(fit(type, 'VarianteXY'), Fit.differs);
    expect(fit(type, 'VarianteX', {10: ''}), Fit.missing);
  });

  test('D.3 keeps a name that is only partly in the catalogue', () {
    expect(fit(name, 'Mégane'), Fit.agrees);
    expect(fit(name, 'RENAULT MEGANE'), Fit.agrees);
    expect(fit(name, 'MEGANE III'), Fit.partly);
    expect(fit(name, 'CLIO'), Fit.differs);
    expect(fit(name, 'RENAULT CLIO'), Fit.differs);
    expect(fit(name, 'C200', {1: 'C 200 BVA7'}), Fit.agrees);
    expect(fit(name, '320 D', {1: '320d Berline'}), Fit.agrees);
    expect(fit(name, 'MEG'), Fit.differs);
    // A lone digit is too little to say that two names are related.
    expect(fit(name, 'PANDA 3', {1: 'MAZDA 3'}), Fit.differs);
    expect(fit(name, 'MINI', {0: 'MINI', 1: 'COOPER D'}), Fit.agrees);
  });

  test('D.3 understands the usual names of Mercedes and BMW models', () {
    const mercedes = {0: 'MERCEDES BENZ', 1: 'A 160 CDI BVM6'};
    const bmw = {0: 'BMW', 1: '320d Touring'};
    expect(fit(name, 'CLASSE A', mercedes), Fit.agrees);
    expect(fit(name, 'MERCEDES CLASSE A 160', mercedes), Fit.agrees);
    expect(fit(name, 'CLASSE A EDITION', mercedes), Fit.partly);
    expect(fit(name, 'CLASSE C', mercedes), Fit.differs);
    expect(fit(name, 'CLASSE C 160', mercedes), Fit.differs);
    expect(fit(name, 'Série 3', bmw), Fit.agrees);
    expect(fit(name, 'SERIE 3 TOURING', bmw), Fit.agrees);
    expect(fit(name, 'SERIE 5', bmw), Fit.differs);
    expect(fit(name, 'SERIE 3', {0: 'BMW', 1: 'X3 xDrive20d'}), Fit.differs);
    expect(fit(name, 'CLASSE A', {0: 'AUDI', 1: 'A 160'}), Fit.differs);
  });

  test('P.2 allows for a rounded value, never for a missing one', () {
    expect(fit(power, '81'), Fit.agrees);
    expect(fit(power, '081,0'), Fit.agrees);
    expect(fit(power, '80'), Fit.differs);
    for (final rounded in ['172', '172.5', '173']) {
      expect(fit(power, rounded, {4: '172,5'}), Fit.agrees);
    }
    expect(fit(power, '81', {4: ''}), Fit.missing);
  });

  test('P.3 codes of annex VI are translated to the catalogue codes', () {
    for (final (typed, code, expected) in [
      ('GO', 'GO', Fit.agrees),
      (' es ', 'ES', Fit.agrees),
      ('ES', 'GO', Fit.differs),
      // One code on the certificate, two in either order in the catalogue.
      ('EG', 'ES/GP', Fit.agrees),
      ('EG', 'GP/ES', Fit.agrees),
      ('EN', 'GN/ES', Fit.agrees),
      ('EG', 'ES/GN', Fit.partly),
      ('ES', 'ES/GP', Fit.partly),
      ('EN', 'GN', Fit.partly),
      ('ES/GP', 'GP/ES', Fit.agrees),
      // Until 22 April 2012, EE and GL covered every hybrid.
      ('EE', 'EE', Fit.agrees),
      ('EE', 'EH', Fit.partly),
      ('GL', 'GH', Fit.partly),
      ('EH', 'EE', Fit.differs),
      ('GH', 'GL', Fit.differs),
      // In the annex, but in neither edition.
      ('H2', 'ES', Fit.differs),
      ('EL', '', Fit.missing),
      // Outside the annex: compared only when both sides are identical.
      ('ZZ', 'ES', Fit.unread),
      ('ES', 'ZZ', Fit.unread),
      ('ZZ', 'ZZ', Fit.agrees),
    ]) {
      expect(fit(fuel, typed, {3: code}), expected, reason: '$typed, $code');
    }
  });

  test('Every fuel code of both editions is known', () {
    for (final code in {for (final car in catalog) car.energyCode}) {
      expect(isKnownFuel(code), isTrue, reason: code);
    }
    for (final code in ['ZZ', 'ES/ZZ', 'Diesel', '/', '']) {
      expect(isKnownFuel(code), isFalse, reason: code);
    }
  });

  test('An unknown fuel code rules nothing out and lists nothing alone', () {
    final rows = [
      row(),
      row({0: 'FIAT'}),
    ];
    expect(ids(CertificateSearch(rows, {make: 'RENAULT', fuel: 'ZZ'})), [
      rows.first.id,
    ]);
    expect(CertificateSearch(rows, {fuel: 'ZZ'}).outcome, Outcome.nothing);
  });

  test('A missing value never rules a version out', () {
    final rows = [
      row({4: ''}),
      row(),
      row({4: '66'}),
    ];
    final found = CertificateSearch(rows, {make: 'RENAULT', power: '81'});
    expect(found.outcome, Outcome.agreement);
    expect(
      [for (final match in found.matches) match.fits[power]],
      [Fit.agrees, Fit.missing],
    );

    final alone = CertificateSearch(rows, {power: '300'});
    expect(alone.outcome, Outcome.unconfirmed);
    expect(alone.matches.single.car, rows.first);
  });

  test('Contradictory fields show the closest versions and the conflict', () {
    final rows = [
      row(),
      row({0: 'PEUGEOT', 1: '208', 2: 'XYZ'}),
      row({0: 'FIAT', 1: 'PANDA', 2: 'PQR'}),
    ];
    final found = CertificateSearch(rows, {make: 'RENAULT', name: '208'});
    expect(found.outcome, Outcome.contradiction);
    expect(found.conflicts, {make, name});
    // D.3 says more about the version than D.1.
    expect(found.matches.map((match) => match.car), [rows[1], rows[0]]);
    expect(found.matches.first.fits, {make: Fit.differs, name: Fit.agrees});
  });

  test('An exact D.2.1 stays first even when the other fields differ', () {
    final rows = [
      row({2: 'XYZ', 4: '66', 3: 'ES'}),
      row({4: '53'}),
      row(),
    ];
    final found = CertificateSearch(rows, {
      cnit: 'ABC',
      power: '66',
      fuel: 'ES',
    });
    expect(found.outcome, Outcome.contradiction);
    expect(found.matches.map((match) => match.car), [
      rows[1],
      rows[2],
      rows[0],
    ]);
    expect(found.conflicts, {cnit, power, fuel});
  });

  test('Every row of a shared code stays listed when P.2 fits only one', () {
    final found = CertificateSearch(catalog, {
      cnit: 'M10RENVP308B918',
      power: '53',
    });
    expect(found.outcome, Outcome.agreement);
    expect(found.matches, hasLength(4));
    expect(
      [for (final match in found.matches) match.fits[power]],
      [Fit.agrees, Fit.agrees, Fit.differs, Fit.differs],
    );
  });

  test('No field in common gives no version', () {
    final found = CertificateSearch([row()], {cnit: 'XYZ', make: 'FIAT'});
    expect(found.outcome, Outcome.nothing);
    expect(found.matches, isEmpty);
  });

  test('The next field is one that separates the remaining versions', () {
    Iterable<CertificateField> next(
      List<Car> rows,
      Map<CertificateField, String> typed,
    ) => CertificateSearch(rows, typed).next;

    final other = row({2: 'XYZ', 4: '66'});
    expect(next([row(), other], {make: 'RENAULT'}), [cnit, power]);
    expect(next([row()], {make: 'RENAULT'}), isEmpty);
    // The same code in two editions differs only by a missing power.
    expect(
      next(
        [
          row(),
          row({4: ''}),
        ],
        {make: 'RENAULT'},
      ),
      isEmpty,
    );
    // Two values of one dual-fuel type: P.2 would choose a fuel, not a version.
    expect(
      next(
        [
          row({3: 'ES/GP', 4: '54'}),
          row({3: 'GP/ES', 4: '53'}),
        ],
        {cnit: 'ABC'},
      ),
      isEmpty,
    );
    // Part of a code is not enough: ask for all of it first.
    expect(
      next(
        [
          row(),
          row({2: 'ABCD', 4: '66'}),
        ],
        {cnit: 'AB'},
      ),
      [cnit, power],
    );
    // Names reworded from one edition to the next separate nothing.
    expect(
      next(
        [
          row(),
          row({1: 'MEGANE III dCi'}),
        ],
        {cnit: 'ABC'},
      ),
      isEmpty,
    );
  });

  test('Only versions that fit best decide the next field', () {
    final rows = [
      row(),
      row({2: 'XYZ', 1: 'MEGANE'}),
      row({2: 'PQR', 1: 'CLIO'}),
    ];
    expect(
      CertificateSearch(rows, {name: 'CLIO', make: 'RENAULT'}).next,
      isEmpty,
    );
  });
}
