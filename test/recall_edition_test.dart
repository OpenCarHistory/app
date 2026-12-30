import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/recall_edition.dart';
import 'package:opencarhistory/recalls.dart';

const url = 'https://rappel.conso.gouv.fr/fiche-rappel/1/rapex';

/// Fictional notice, with the fields of tools/recalls.py.
List<Object?> notice({
  Object? reference = 'SR/00001/99',
  Object? make = 'étoile',
  Object? periods = const [
    ['2015-02-01', '2016-04-03'],
  ],
  Object? link = url,
}) => [
  reference,
  '2098-05-06',
  make,
  'nova voiture de tourisme',
  'blessures|incendie',
  ['e0*2007/46*12'],
  periods,
  link,
];

String edition({
  Object? schema = 1,
  Object? retrieved = '2099-01-10',
  Object? notices,
}) => jsonEncode({
  'schema': schema,
  'retrieved': retrieved,
  'notices': notices ?? [notice()],
});

Future<void> openGuide(
  WidgetTester tester,
  String? asset,
  DateTime today,
) async {
  await tester.binding.setSurfaceSize(const Size(320, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  rootBundle.evict(recallAsset);
  addTearDown(() => rootBundle.evict(recallAsset));
  tester.binding.defaultBinaryMessenger.setMockMessageHandler(
    'flutter/assets',
    (_) async =>
        asset == null ? null : ByteData.sublistView(utf8.encode(asset)),
  );
  await tester.pumpWidget(MaterialApp(home: RecallGuide(today: today)));
  await tester.pumpAndSettle();
}

void main() {
  test('Avis lu avec ses types, sa période et son adresse', () {
    final read = RecallEdition.decode(edition());
    expect(read.retrieved, DateTime.utc(2099, 1, 10));
    final recall = read.notices.single;
    expect(recall.reference, 'SR/00001/99');
    expect(recall.published, DateTime.utc(2098, 5, 6));
    expect(recall.make, 'étoile');
    expect(recall.model, 'nova voiture de tourisme');
    expect(recall.risks, ['blessures', 'incendie']);
    expect(recall.approvals, ['e0*2007/46*12']);
    expect(recall.periods.single.first, DateTime.utc(2015, 2));
    expect(recall.periods.single.last, DateTime.utc(2016, 4, 3));
    expect(recall.url, url);
    expect(() => read.notices.clear(), throwsUnsupportedError);
  });

  test('Marque et période absentes conservées comme inconnues', () {
    final recall = RecallEdition.decode(
      edition(
        notices: [notice(make: '', periods: [])],
      ),
    ).notices.single;
    expect(recall.make, isEmpty);
    expect(recall.periods, isEmpty);
  });

  test('Aucun résultat partiel si un seul avis est invalide', () {
    for (final content in [
      '',
      '[]',
      edition(schema: 2),
      edition(retrieved: '2099-02-31'),
      edition(retrieved: null),
      edition(notices: []),
      edition(notices: [notice(), notice().sublist(1)]),
      edition(notices: [notice(), notice(reference: null)]),
      edition(
        notices: [
          notice(
            periods: [
              ['2015-02-01'],
            ],
          ),
        ],
      ),
      for (final link in [
        'https://example.org/fiche-rappel/1/rapex',
        'https://rappel.conso.gouv.fr.example.org/fiche-rappel/1/rapex',
        'https://rappel.conso.gouv.fr@example.org/fiche-rappel/1/rapex',
        'http://rappel.conso.gouv.fr/fiche-rappel/1/rapex',
      ])
        edition(
          notices: [
            notice(),
            notice(link: link),
          ],
        ),
    ]) {
      expect(
        () => RecallEdition.decode(content),
        throwsFormatException,
        reason: content,
      );
    }
  });

  test('Copie ancienne après 30 jours ou si la date est future', () {
    final read = RecallEdition.decode(edition());
    expect(read.isOutdated(DateTime.utc(2099, 1, 10)), isFalse);
    expect(read.isOutdated(DateTime.utc(2099, 2, 9)), isFalse);
    expect(read.isOutdated(DateTime.utc(2099, 2, 10)), isTrue);
    // The day the file was made may not have started here yet.
    expect(read.isOutdated(DateTime.utc(2099, 1, 9)), isFalse);
    expect(read.isOutdated(DateTime.utc(2099, 1, 8)), isTrue);
  });

  test('Fichier embarqué lisible par l’application', () {
    final read = RecallEdition.decode(File(recallAsset).readAsStringSync());
    expect(read.notices.length, greaterThan(1000));
    expect(
      read.notices.map((n) => n.reference).toSet(),
      hasLength(read.notices.length),
    );
  });

  testWidgets('Date de la copie visible, sans comparaison annoncée', (
    tester,
  ) async {
    await openGuide(tester, edition(), DateTime.utc(2099, 1, 20));
    expect(find.textContaining('copie du 10/01/2099'), findsOneWidget);
    expect(find.textContaining('1 avis'), findsOneWidget);
    expect(find.textContaining('ne les compare pas'), findsOneWidget);
    expect(find.textContaining('un rappel peut concerner'), findsOneWidget);
    expect(find.textContaining('plus de 30 jours'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Copie périmée signalée avec sa date', (tester) async {
    await openGuide(tester, edition(), DateTime.utc(2099, 6));
    expect(find.textContaining('copie du 10/01/2099'), findsOneWidget);
    expect(find.textContaining('plus de 30 jours'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Copie illisible, le guide et les liens restent utilisables', (
    tester,
  ) async {
    for (final asset in [null, edition(notices: [])]) {
      await openGuide(tester, asset, DateTime.utc(2099, 1, 20));
      expect(find.textContaining('copie du'), findsNothing);
      expect(find.textContaining('indisponible'), findsOneWidget);
      expect(find.textContaining('un rappel peut concerner'), findsOneWidget);
      expect(find.text('RappelConso'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
