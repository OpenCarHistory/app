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

Future<void> openCatalog(WidgetTester tester, List<Object> rows) async {
  final bytes = utf8.encode(jsonEncode(rows));
  rootBundle.evict(march2015.asset);
  tester.binding.defaultBinaryMessenger.setMockMessageHandler(
    'flutter/assets',
    (request) async {
      final path = utf8.decode(
        request!.buffer.asUint8List(
          request.offsetInBytes,
          request.lengthInBytes,
        ),
      );
      return path == march2015.asset ? ByteData.sublistView(bytes) : null;
    },
  );
  addTearDown(() => rootBundle.evict(march2015.asset));
  await tester.pumpWidget(const MaterialApp(home: Catalog()));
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
        car.matches(normalize('Mégane diesel ABC varianteX').split(' ')),
        isTrue,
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
    expect(cars.where((c) => c.matches(['megane', 'dci'])), isNotEmpty);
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
