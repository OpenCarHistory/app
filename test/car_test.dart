import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opencarhistory/car.dart';
import 'package:opencarhistory/main.dart';

const sample = [
  'RENAULT',
  'MEGANE dCi',
  'ABC',
  'GO',
  '81',
  '1320',
  '1420',
  '4,7',
  '123',
  'M 6',
  'VarianteX',
];

Car readCar(List<String> row) => march2015.decode(jsonEncode([row])).single;

/// Sans [earlier], seule l’édition de mars 2015 est demandée.
Future<void> openCatalog(
  WidgetTester tester,
  List<Object> rows, {
  List<Object>? earlier,
}) async {
  final files = {
    march2015.asset: utf8.encode(jsonEncode(rows)),
    if (earlier != null) march2014.asset: utf8.encode(jsonEncode(earlier)),
  };
  tester.binding.defaultBinaryMessenger.setMockMessageHandler(
    'flutter/assets',
    (request) async {
      final path = utf8.decode(
        request!.buffer.asUint8List(
          request.offsetInBytes,
          request.lengthInBytes,
        ),
      );
      final bytes = files[path];
      return bytes == null ? null : ByteData.sublistView(bytes);
    },
  );
  await tester.pumpWidget(
    MaterialApp(
      home: Catalog(
        editions: earlier == null ? const [march2015] : catalogEditions,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test(
    'Colonnes v1, recherche et conversions sans altération de la source',
    () {
      final car = readCar(sample);
      expect(car.raw, sample);
      expect(() => car.raw[0] = '', throwsUnsupportedError);
      expect(
        car.rank(normalize('Mégane diesel ABC varianteX').split(' ')),
        isNotNull,
      );
      expect(car.energyCode, 'GO');
      expect(car.kw, 81);
      expect(car.hp!.round(), 110);
      expect(car.hpPerTonne, closeTo(83.43, 0.02));
      expect(car.weight, '1320–1420');
      expect(car.consumption, 4.7);
      expect(car.co2, 123);
      expect(car.gearbox, 'M 6');
      expect(car.tvv, 'VarianteX');
      expect(readCar([...sample]..[3] = 'ZZ').fuel, 'ZZ');
    },
  );

  test(
    'Une erreur de structure rejette le lot entier sans décaler de champ',
    () {
      for (final invalid in [
        null,
        sample.sublist(0, 10),
        [...sample, 'inconnue'],
        [...sample]..[2] = ' ',
        <Object>[...sample]..[5] = 123,
      ]) {
        expect(
          () => march2015.decode(jsonEncode([sample, invalid])),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'provenance',
              contains('ademe/2015-03/2'),
            ),
          ),
        );
      }
      for (final json in ['[]', '{}', 'invalide']) {
        expect(() => march2015.decode(json), throwsFormatException);
      }
      const future = CatalogEdition(
        sourceId: 'test',
        editionId: 'beta',
        label: 'Essai',
        asset: 'test.json',
        schemaVersion: 2,
      );
      expect(() => future.decode(jsonEncode([sample])), throwsFormatException);
    },
  );

  test(
    'Distinguer absence, texte invalide et zéro sans inventer de mesure',
    () {
      for (final value in [
        '',
        'N/D',
        'NaN',
        'Infinity',
        '-1',
        '123 kg',
        '4,5.6',
      ]) {
        final car = readCar([...sample]..fillRange(4, 9, value));
        expect(car.raw[4], value);
        expect([
          car.kw,
          car.mass,
          car.maxMass,
          car.consumption,
          car.co2,
          car.hp,
          car.hpPerTonne,
          car.weight,
        ], everyElement(isNull));
      }
      final zero = readCar([...sample]..fillRange(5, 9, '0'));
      expect(zero.co2, 0);
      expect(zero.consumption, 0);
      expect(zero.hpPerTonne, isNull);
      expect(readCar([...sample]..[6] = '').weight, '1320');
      expect(readCar([...sample]..[5] = '').hpPerTonne, isNull);
      expect(readCar([...sample]..[4] = '').hpPerTonne, isNull);
    },
  );

  test(
    'Deux éditions fictives gardent les variantes et les lignes identiques',
    () {
      CatalogEdition edition(String key) => CatalogEdition(
        sourceId: 'test',
        editionId: key,
        label: 'Essai',
        asset: 'test.json',
        schemaVersion: 1,
      );
      final json = jsonEncode([
        sample,
        [...sample]..[10] = 'VarianteY',
        sample,
      ]);
      final first = edition('a').decode(json);
      final second = edition('b').decode(json);
      expect(first.map((c) => c.cnit), everyElement('ABC'));
      expect(first.map((c) => c.tvv), ['VarianteX', 'VarianteY', 'VarianteX']);
      expect(first.map((c) => c.id), ['test/a/1', 'test/a/2', 'test/a/3']);
      expect(
        edition('a').decode(json).map((c) => c.id),
        first.map((c) => c.id),
      );
      expect({...first, ...second}.map((c) => c.id).toSet(), hasLength(6));
    },
  );

  test('Référence de mars 2015, ordre et contenu complet', () {
    final json = File(march2015.asset).readAsStringSync();
    final cars = march2015.decode(json);
    expect(cars, hasLength(20880));
    expect(cars.map((c) => c.cnit).toSet(), hasLength(20819));
    expect(cars.map((c) => c.id).toSet(), hasLength(20880));
    expect(cars.first.id, 'ademe/2015-03/1');
    expect(cars.last.id, 'ademe/2015-03/20880');
    expect(cars.map((c) => c.raw), jsonDecode(json));
    expect(cars.where((c) => c.kw == null), hasLength(56));
    expect(cars.where((c) => c.rank(['megane', 'dci']) == 0), isNotEmpty);
  });

  test('Référence de mars 2014, séparée de mars 2015', () {
    final json = File(march2014.asset).readAsStringSync();
    final earlier = march2014.decode(json);
    expect(earlier, hasLength(55044));
    expect(earlier.map((c) => c.cnit).toSet(), hasLength(54982));
    expect(earlier.first.id, 'ademe/2014-03/1');
    expect(earlier.last.id, 'ademe/2014-03/55044');
    expect(earlier.map((c) => c.raw), jsonDecode(json));
    // Les 34 fiches sans consommation ni CO₂ sont électriques.
    for (final car in earlier) {
      expect(car.kw, isNotNull);
      expect(car.weight, isNotNull);
      expect(car.consumption == null, car.co2 == null);
      if (car.co2 == null) expect(car.energyCode, 'EL');
      // Sans le bruit d’arrondi de l’archive, 11,3 et non 11,30000019.
      expect(car.raw[4], matches(RegExp(r'^\d+(,\d)?$')));
      expect(car.raw[7], matches(RegExp(r'^(\d+(,\d)?)?$')));
    }
    expect(earlier.where((c) => c.co2 == null), hasLength(34));

    final current = march2015.decode(File(march2015.asset).readAsStringSync());
    final all = [...current, ...earlier];
    expect(all.map((c) => c.id).toSet(), hasLength(20880 + 55044));
    expect(all.map((c) => c.cnit).toSet(), hasLength(71887));
    // Même code, deux fiches : chaque édition garde ses propres valeurs.
    final both = [
      for (final car in all)
        if (car.cnit == 'M10ALFVP000G340') car,
    ];
    expect(both.map((c) => c.edition.id), ['ademe/2015-03', 'ademe/2014-03']);
    expect(both.map((c) => c.make), ['ALFA ROMEO', 'ALFA-ROMEO']);
  });

  testWidgets('360 px · deux éditions côte à côte pour le même CNIT', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await openCatalog(
      tester,
      [
        sample,
        [...sample]..[2] = 'ABCD',
      ],
      earlier: [
        [...sample]
          ..[4] = '80'
          ..[7] = ''
          ..[8] = '',
        [...sample]..[2] = 'XYZ',
      ],
    );
    expect(find.textContaining('dans 3 CNIT'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pumpAndSettle();
    expect(find.textContaining('3 résultat(s)'), findsOneWidget);
    // Les codes exacts d’abord, de l’édition la plus récente à la plus ancienne.
    final tiles = find.byType(CheckboxListTile);
    for (final (index, label) in [march2015.label, march2014.label].indexed) {
      expect(
        find.descendant(
          of: tiles.at(index),
          matching: find.textContaining(label),
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(tiles.at(index));
      await tester.pumpAndSettle();
      await tester.tap(tiles.at(index));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Comparer les 2'));
    await tester.pumpAndSettle();
    expect(find.text(march2015.label), findsOneWidget);
    expect(find.text(march2014.label), findsOneWidget);
    expect(find.text('Puissance · -1 kW'), findsOneWidget);
    expect(find.text('Non renseigné'), findsNWidgets(2));
    expect(find.textContaining('Deux éditions du catalogue'), findsOneWidget);
    expect(find.text('Notice ADEME'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Chercher dans 2015 pendant le chargement de 2014', (
    tester,
  ) async {
    final late = Completer<ByteData>();
    ByteData asset(List<String> row) =>
        ByteData.sublistView(utf8.encode(jsonEncode([row])));
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      (request) async =>
          utf8.decode(Uint8List.sublistView(request!)) == march2015.asset
          ? asset(sample)
          : late.future,
    );
    await tester.pumpWidget(const MaterialApp(home: Catalog()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    final loading = find.text('${march2014.label} en cours de chargement…');
    expect(find.textContaining('1 résultat(s)'), findsOneWidget);
    expect(loading, findsOneWidget);
    late.complete(asset(sample));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 résultat(s)'), findsOneWidget);
    expect(loading, findsNothing);
    expect(find.text('Voir la fiche'), findsOneWidget);
  });

  testWidgets('Une édition mal formée laisse l’autre utilisable', (
    tester,
  ) async {
    const broken = [
      sample,
      ['ligne incomplète'],
    ];
    for (final (rows, earlier, kept, lost) in [
      ([sample], broken, march2015, march2014),
      (broken, [sample], march2014, march2015),
    ]) {
      await openCatalog(tester, rows, earlier: earlier);
      final notice = find.textContaining('${lost.label} indisponible');
      expect(notice, findsOneWidget);
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pumpAndSettle();
      expect(notice, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(CheckboxListTile),
          matching: find.textContaining(kept.label),
        ),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    }
    await openCatalog(tester, broken, earlier: broken);
    expect(
      find.text('Catalogue indisponible. Recharge la page.'),
      findsOneWidget,
    );
  });

  testWidgets('Conserver la sélection entre deux recherches', (tester) async {
    final rows = jsonDecode(File(march2015.asset).readAsStringSync()) as List;
    await openCatalog(tester, rows.take(2).cast<Object>().toList());
    for (final code in ['M10ALFVP000G340', 'M10ALFVP000U221']) {
      await tester.enterText(find.byType(TextField), code);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CheckboxListTile).first);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Comparer les 2'));
    await tester.pumpAndSettle();
    expect(find.text('Comparatif'), findsOneWidget);
    expect(find.text('147 kW · ≈ 200 ch'), findsOneWidget);
    expect(find.text(march2015.label), findsNWidgets(2));
  });

  testWidgets(
    '360 px, recherche vide et comparaison de deux lignes du même CNIT',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await openCatalog(tester, [
        sample,
        [...sample]
          ..[4] = 'invalide'
          ..[7] = ''
          ..[10] = 'VarianteY',
      ]);
      expect(find.text('Comparer deux versions'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Introuvable');
      await tester.pumpAndSettle();
      expect(find.text('Aucune version trouvée'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'ABC');
      await tester.pumpAndSettle();
      final tiles = find.byType(CheckboxListTile);
      expect(tiles, findsNWidgets(2));
      for (var i = 0; i < 2; i++) {
        await tester.ensureVisible(tiles.at(i));
        await tester.pumpAndSettle();
        await tester.tap(tiles.at(i));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Comparer les 2'));
      await tester.pumpAndSettle();
      expect(find.text('VarianteX'), findsOneWidget);
      expect(find.text('VarianteY'), findsOneWidget);
      expect(find.text('Non renseigné'), findsNWidgets(3));
      expect(find.text('4.7 L/100 km'), findsOneWidget);
    },
  );

  testWidgets('Catalogue mal formé, aucun résultat partiel', (tester) async {
    await openCatalog(tester, [
      sample,
      ['ligne incomplète'],
    ]);
    expect(
      find.text('Catalogue indisponible. Recharge la page.'),
      findsOneWidget,
    );
    expect(find.byType(CheckboxListTile), findsNothing);
  });
}
