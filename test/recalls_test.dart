import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/car.dart';
import 'package:opencarhistory/main.dart';
import 'package:opencarhistory/public_link.dart';

import 'car_test.dart' show openCatalog, sample;

Future<void> tap(WidgetTester tester, String label) async {
  final item = find.text(label);
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();
  await tester.tap(item);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Renvoi sans candidat, liens fixes et retour à la recherche', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await openCatalog(tester, [sample]);
    await tester.enterText(find.byType(TextField), 'introuvable');
    await tester.pumpAndSettle();
    expect(find.text('Aucune version trouvée'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Vérifier les rappels'),
      150,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tap(tester, 'Vérifier les rappels');
    expect(find.text('Repères du catalogue'), findsNothing);
    expect(find.textContaining('un rappel peut concerner'), findsOneWidget);
    for (final entry in const {
      'RappelConso': 'https://rappel.conso.gouv.fr/',
      'Safety Gate': 'https://ec.europa.eu/safety-gate/screen/home',
    }.entries) {
      expect(find.text(entry.value), findsNothing);
      await tap(tester, entry.key);
      expect(find.text('Ouvrir un site externe ?'), findsOneWidget);
      expect(find.text(entry.value), findsOneWidget);
      await tap(tester, 'Annuler');
      expect(find.text(entry.value), findsNothing);
    }
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('introuvable'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Homonymes sans date de fabrication, édition ancienne à 360 px', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final cars = march2015.decode(
      '[["Fictive","Étoile","AB","","","","","","","","A"],'
      '["Fictive","Étoile","CD","","","","","","","","B"]]',
    );
    for (final selection in [
      [cars.first],
      cars,
    ]) {
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: TechnicalSheet(selection))),
      );
      await tap(tester, 'Vérifier les rappels');
      expect(
        find.textContaining('Fictive Étoile · Variante A'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Fictive Étoile · Variante B'),
        selection.length == 2 ? findsOneWidget : findsNothing,
      );
      expect(
        find.textContaining('Aucune campagne n’est chargée'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Demande la date de fabrication'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Un avis public ne prouve pas'),
        findsOneWidget,
      );
      expect(find.byType(PublicLink), findsNWidgets(2));
      await tap(tester, 'Safety Gate');
      await tap(tester, 'Annuler');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Vérifier les rappels'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
