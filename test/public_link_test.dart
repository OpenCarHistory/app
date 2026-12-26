import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opencarhistory/public_link.dart';
import 'package:opencarhistory/car.dart';
import 'package:opencarhistory/main.dart';

void main() {
  testWidgets(
    '360 px · ouverture volontaire, texte agrandi et lien sans saisie',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final calls = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: PublicLink(PublicPage.ademe, open: calls.add)),
        ),
      );
      Future<void> tap(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await tap('Notice ADEME');
      expect(find.text(PublicPage.ademe.url), findsOneWidget);
      await tap('Annuler');
      expect(calls, isEmpty);
      await tap('Notice ADEME');
      await tap('Ouvrir le site');
      expect(calls, [PublicPage.ademe.url]);
      expect(Uri.parse(calls.single).query, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Deux éditions d’un modèle à 360 px, texte agrandi', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const other = CatalogEdition(
      sourceId: 'test',
      editionId: 'b',
      label: 'Essai · Mai 2011',
      asset: 'test',
      schemaVersion: 1,
    );
    const rows =
        '[["Fictive","Étoile","AB","ES","90","1300","","","0","A 5","X"]]';
    final first = march2015.decode(rows).single;
    for (final cars in [
      [first],
      [first, other.decode(rows).single],
    ]) {
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: TechnicalSheet(cars))),
      );
      await tester.pumpAndSettle();
      expect(find.text('Notice ADEME'), findsOneWidget);
      expect(find.text(march2015.label), findsOneWidget);
      expect(
        find.text(other.label),
        cars.length == 2 ? findsOneWidget : findsNothing,
      );
      expect(find.text('Non renseigné'), findsNWidgets(cars.length));
      expect(find.textContaining('l’année d’immatriculation'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
