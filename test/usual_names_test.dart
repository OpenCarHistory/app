import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/car.dart';
import 'package:opencarhistory/filters.dart';

import 'car_test.dart' show openCatalog, sample;

/// The letters that start the catalogue names of each Mercedes class.
const mercedes = {
  'classe a': 'A',
  'classe b': 'B',
  'classe c': 'C',
  'classe cl': 'CL',
  'classe cla': 'CLA',
  'classe cls': 'CLS',
  'classe e': 'E',
  'classe g': 'G',
  'classe gl': 'GL',
  'classe gla': 'GLA',
  'classe glk': 'GLK',
  'classe m': 'ML',
  'classe ml': 'ML',
  'classe r': 'R',
  'classe s': 'S',
  'classe sl': 'SL',
  'classe slk': 'SLK',
  'classe v': 'V',
};

/// Every first word that a BMW series may have in the two editions.
const bmw = {
  'série 1':
      '114d 114i 116d 116i 118d 118i 120d 120i 123d 125d 125i 135i M135i',
  'série 2': '214d 216d 218d 218i 220d 220i 225d 225i 228i M235i M235ixDrive',
  'série 3': '316d 316i 318d 320d 320i 325d 325i 328i 330d 330i 335d 335i ActiveHybrid',
  'série 4': '418d 420d 420i 425d 428i 430d 435d 435i',
  'série 5': '518d 520d 525d 528i 530d 535d 535i M550d ActiveHybrid',
  'série 6': '640d 640i 650i',
  'série 7': '730d 730Ld 740d 740i 740Li 750d 750i 750Ld 750Li 760i 760Li ActiveHybrid',
};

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
    SearchMode mode = SearchMode.model,
    Filters filters = const Filters(),
  }) => candidates(catalog, query, mode, filters);
  ({List<String> words, String rest})? unusable(
    String query, {
    SearchMode mode = SearchMode.model,
    Filters filters = const Filters(),
  }) => unusableWords(catalog, query, mode, filters);
  String firstWord(Car car) => car.name.replaceAll('"', '').split(' ').first;

  test('Each Mercedes class lists all its cars and no other model', () {
    for (final MapEntry(key: query, value: letters) in mercedes.entries) {
      final expected = catalog.where(
        (car) =>
            car.make.startsWith('MERCEDES') &&
            RegExp('^$letters( |[0-9])').hasMatch(car.name),
      );
      expect(expected, isNotEmpty, reason: query);
      expect(search(query), expected, reason: query);
    }
  });

  test('Each BMW series lists all its cars and no other model', () {
    for (final MapEntry(key: query, :value) in bmw.entries) {
      final results = search(query);
      expect(
        {for (final car in results) firstWord(car)},
        value.split(' ').toSet(),
        reason: query,
      );
      expect({for (final car in results) car.make}, {'BMW'}, reason: query);
      final digit = query.substring(query.length - 1);
      final expected = catalog.where(
        (car) =>
            car.make == 'BMW' &&
            RegExp('^"?M?$digit[0-9]{2}[a-zA-Z]|^ActiveHybrid $digit')
                .hasMatch(car.name),
      );
      expect(results, expected, reason: query);
    }
  });

  test('A model with its own name belongs to no class or series', () {
    final listed = {
      for (final query in [...mercedes.keys, ...bmw.keys])
        for (final car in search(query)) car.id,
    };
    final own = RegExp(
      '^"?(AMG|SLS|VIANO|VITO|CITAN|SPRINTER|MARCO|COMBI|M[3-6] |X[1-6]|Z4|i[38])',
    );
    final others = catalog.where(
      (car) =>
          (car.make.startsWith('MERCEDES') || car.make.startsWith('BMW')) &&
          !listed.contains(car.id),
    );
    expect(others, isNotEmpty);
    expect([
      for (final car in others)
        if (!own.hasMatch(car.name)) car.name,
    ], isEmpty);
    expect([
      for (final car in catalog)
        if (own.hasMatch(car.name) && listed.contains(car.id)) car.name,
    ], isEmpty);
  });

  test('A class or series combines with the other words', () {
    final a180 = search('classe a 180');
    expect(a180, isNotEmpty);
    expect(a180.map((car) => car.name), everyElement(startsWith('A 180')));
    for (final query in [
      'Classe A 180',
      'mercedes classe-a 180',
      '180 CLASSE A',
      'classe a180',
    ]) {
      expect(search(query), a180, reason: query);
    }
    expect(search('bmw serie3'), search('série 3'));
    final touring = search('série 3 touring diesel');
    expect(touring, isNotEmpty);
    expect(
      touring.map((car) => '${car.name} ${car.fuel}'),
      everyElement(allOf(contains('Touring'), contains('Diesel'))),
    );
  });

  test('A class or series of another make is not invented', () {
    for (final query in [
      'audi série 3',
      'peugeot classe a',
      'classe x',
      'classe',
      'série 8',
      'première classe a',
    ]) {
      expect(search(query), isEmpty, reason: query);
    }
  });

  test('A generation or a year without a result is named, never dropped', () {
    for (final (query, words, rest) in [
      ('megane iii', ['iii'], 'megane'),
      ('Mégane III dCi', ['III'], 'Mégane dCi'),
      ('renault clio 2012', ['2012'], 'renault clio'),
      ('2012 clio', ['2012'], 'clio'),
      ('golf mk7', ['mk7'], 'golf'),
      ('clio phase 2', ['phase 2'], 'clio'),
      ('clio iv 2013', ['iv', '2013'], 'clio'),
      ('classe a 2013', ['2013'], 'classe a'),
      // 2008 is also a model.
      ('peugeot 2008 2014', ['2014'], 'peugeot 2008'),
    ]) {
      expect(search(query), isEmpty, reason: query);
      final found = unusable(query);
      expect(found?.words, words, reason: query);
      expect(found?.rest, rest, reason: query);
      expect(search(rest), isNotEmpty, reason: query);
    }
  });

  test('Nothing is offered when the word is not what prevents a result', () {
    for (final query in [
      '',
      'introuvable',
      'introuvable 2012',
      'megane introuvable iii',
      '1999',
      'iii',
      // These names do hold the generation or the year.
      'laguna iii',
      'cherokee 2012',
      'peugeot 2008',
    ]) {
      expect(unusable(query), isNull, reason: query);
    }
    expect(unusable('megane iii', mode: SearchMode.cnit), isNull);
    // The filter hides these cars, not their generation.
    const electric = Filters(energy: 'EL');
    expect(search('laguna iii', filters: electric), isEmpty);
    expect(unusable('laguna iii', filters: electric), isNull);
    // The offered search would be empty too.
    expect(unusable('megane iii', filters: electric), isNull);
  });

  testWidgets('The message names the word and the button searches without it', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openCatalog(tester, [sample]);
    await tester.enterText(find.byType(TextField), 'megane iv 2012');
    await tester.pumpAndSettle();

    final list = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    final message = find.textContaining('ne contient pas « iv » ni « 2012 »');
    await tester.scrollUntilVisible(message, 80, scrollable: list);
    expect(
      tester
          .getSemantics(message)
          .getSemanticsData()
          .flagsCollection
          .isLiveRegion,
      isTrue,
    );
    final button = find.text('Chercher sans « iv » ni « 2012 »');
    await tester.scrollUntilVisible(button, 80, scrollable: list);
    await tester.pumpAndSettle();
    final box = tester.getRect(button);
    expect(box.left, greaterThanOrEqualTo(0));
    expect(box.right, lessThanOrEqualTo(320));
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'megane',
    );
    expect(find.byType(CheckboxListTile), findsOneWidget);
    expect(find.textContaining('ne contient pas'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
