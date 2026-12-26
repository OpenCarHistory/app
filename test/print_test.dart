import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/car.dart';
import 'package:opencarhistory/print_button.dart';
import 'package:opencarhistory/purchase.dart';

void main() {
  testWidgets(
    'Impression volontaire, données filtrées et retrait de la copie temporaire',
    (tester) async {
      final file = PurchaseFile('ALIASPRIVE')
        ..candidate = march2015
            .decode(
              '[["Fictive","Étoile","TYPEEXCLU","GP/ES","90","1100","","","","M 5","VARIANTEEXCLUE"]]',
            )
            .single
        ..model = 'ANNONCEPRIVEE'
        ..mileage = '143800';
      final calls = <String?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PrintButton(
              file.summary(DateTime(2026, 6, 15)),
              output: calls.add,
            ),
          ),
        ),
      );
      Future<void> tap(Finder target) async {
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap(find.byTooltip('Enregistrer en PDF'));
      expect(
        find.textContaining('après effacement du dossier'),
        findsOneWidget,
      );
      await tap(find.text('Annuler'));
      expect(calls, isEmpty);
      await tap(find.byTooltip('Enregistrer en PDF'));
      await tap(find.text('Ouvrir l’impression'));
      final payload = calls.single!;
      expect(jsonDecode(payload)['date'], '15/06/2026');
      expect(payload, contains('143 800 km'));
      expect(payload, isNot(contains('ANNONCEPRIVEE')));
      expect(payload, isNot(contains('ALIASPRIVE')));
      expect(payload, contains('GP/ES'));
      for (final hidden in ['TYPEEXCLU', 'VARIANTEEXCLUE', 'ligne 1']) {
        expect(payload, isNot(contains(hidden)));
      }
      await tester.pumpWidget(const SizedBox());
      expect(calls, [payload, null]);
    },
  );

  testWidgets('Impression indisponible à 320 px, la vue reste en place', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PrintButton(PurchaseFile('A').summary(DateTime(2026))),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Enregistrer en PDF'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ouvrir l’impression'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Impression indisponible'), findsOneWidget);
    expect(find.byType(PrintButton), findsOneWidget);
  });
}
