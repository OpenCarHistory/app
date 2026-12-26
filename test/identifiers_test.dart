import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/identifiers.dart';
import 'package:opencarhistory/purchase.dart';

void main() {
  const vin = 'ZZZTEST0000000000';
  test('Comparaison typée, séparateurs et caractères ambigus', () {
    expect(
      Identifier.vin.compare(vin, 'zzz-test 0000000000'),
      MatchResult.same,
    );
    expect(
      Identifier.vin.compare(vin, 'ZZZTEST0000000001'),
      MatchResult.different,
    );
    for (final bad in [
      '',
      'x',
      'ZZZTEST000000000O',
      'ZZZTEST000000000I',
      'ZZZTEST000000000Q',
      'ZZZTEST0000000000/',
      'ßZTEST0000000000',
    ]) {
      expect(Identifier.vin.compare(bad, bad), MatchResult.unknown);
      expect(Identifier.vin.compare(vin, bad), MatchResult.unknown);
    }
    const plate = Identifier.plate;
    expect(plate.compare('ss 000 ss', 'SS-000-SS'), MatchResult.same);
    expect(plate.compare('ss 000 ss', 'SS-000-XX'), MatchResult.different);
    expect(plate.compare('SS-0O0-SS', 'SS000SS'), MatchResult.unknown);
    expect(plate.compare('SS-000-US', 'SS000US'), MatchResult.unknown);
    expect(plate.compare(vin, vin), MatchResult.unknown);
  });

  testWidgets('320 px · saisie masquée, annulation, remplacement et retrait', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final session = PurchaseSession();
    await tester.pumpWidget(MaterialApp(home: PurchasePage(session: session)));
    await tester.pumpAndSettle();

    Future<void> tap(String title) async {
      final item = find.text(title).last;
      await tester.ensureVisible(item);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    Future<void> open() async {
      await tap('Comparer · VIN');
      final fields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      expect(fields, findsNWidgets(2));
      for (final input in tester.widgetList<TextField>(fields)) {
        expect(input.obscureText, isTrue);
        expect(input.controller!.text, isEmpty);
      }
      await tester.enterText(fields.first, vin);
      await tester.enterText(fields.last, vin);
    }

    await open();
    await tap('Comparer');
    expect(find.textContaining('Concordance'), findsOneWidget);
    expect(find.textContaining(vin), findsNothing);
    await open();
    await tap('Annuler');
    expect(session.current.matches, {Identifier.vin: MatchResult.same});
    await tap('Voiture B');
    expect(session.current.matches, isEmpty);
    await tap('Voiture A');
    await tap('Comparer · VIN');
    await tap('Comparer');
    expect(find.textContaining('Comparaison impossible'), findsOneWidget);
    await tap('Retirer le résultat · VIN');
    expect(session.current.matches, isEmpty);
    await open();
    await tap('Comparer');
    await tap('Effacer ce dossier');
    await tap('Confirmer l’effacement');
    expect(session.current.matches, isEmpty);
    expect(find.textContaining('Concordance'), findsNothing);
  });
}
