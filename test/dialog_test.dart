import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/identifiers.dart';
import 'package:opencarhistory/offline.dart';
import 'package:opencarhistory/print_button.dart';
import 'package:opencarhistory/public_link.dart';
import 'package:opencarhistory/purchase.dart';

void main() {
  Future<void> tap(WidgetTester tester, Finder item) async {
    await tester.ensureVisible(item);
    await tester.pumpAndSettle();
    expect(item.hitTestable(), findsOneWidget);
    await tester.tap(item);
    await tester.pumpAndSettle();
  }

  Future<void> start(WidgetTester tester, Widget home, double width) async {
    await tester.binding.setSurfaceSize(Size(width, width * 2));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(home: home));
    await tester.pumpAndSettle();
  }

  for (final width in [320.0, 360.0, 390.0]) {
    testWidgets(
      'Comparaison masquée à 200 % avec clavier en paysage · $width',
      (tester) async {
        final results = <Identifier, MatchResult>{};
        await start(
          tester,
          Scaffold(
            body: SingleChildScrollView(
              child: IdentifierSection(
                results: results,
                onChange: (type, value) => results[type] = value!,
              ),
            ),
          ),
          width,
        );
        addTearDown(tester.view.resetViewInsets);
        for (final label in ['Annuler', 'Comparer']) {
          await tap(tester, find.text('Comparer · VIN'));
          await tester.binding.setSurfaceSize(Size(width * 2, width));
          tester.view.viewInsets = FakeViewPadding(
            bottom: 180 * tester.view.devicePixelRatio,
          );
          await tester.pumpAndSettle();
          final fields = find.byType(TextField);
          for (final field in [fields.first, fields.last]) {
            await tester.ensureVisible(field);
            await tester.pumpAndSettle();
            expect(field.hitTestable(), findsOneWidget);
            expect(tester.widget<TextField>(field).obscureText, isTrue);
            await tester.enterText(field, 'ZZZTEST0000000000');
            await tester.pumpAndSettle();
          }
          await tap(tester, find.text(label));
          expect(find.byType(TextField), findsNothing);
          if (label == 'Annuler') expect(results, isEmpty);
          tester.view.resetViewInsets();
          await tester.binding.setSurfaceSize(Size(width, width * 2));
          await tester.pumpAndSettle();
        }
        expect(results, {Identifier.vin: MatchResult.same});
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Le clavier conserve le focus et le champ masqué pendant le changement de disposition',
    (tester) async {
      await start(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: IdentifierSection(
              results: const {},
              onChange: (_, _) => fail('Comparaison inattendue'),
            ),
          ),
        ),
        360,
      );
      tester.platformDispatcher.textScaleFactorTestValue = 1;
      await tester.pumpAndSettle();
      await tap(tester, find.text('Comparer · Plaque'));
      final input = find.byType(TextField).first;
      await tester.enterText(input, 'SS-000-SS');
      await tester.pumpAndSettle();
      final editor = find.byType(EditableText).first;
      final focus = tester.widget<EditableText>(editor).focusNode;
      expect(focus.hasFocus, isTrue);
      addTearDown(tester.view.resetViewInsets);
      tester.view.viewInsets = FakeViewPadding(
        bottom: 310 * tester.view.devicePixelRatio,
      );
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isTrue);
      expect(tester.widget<TextField>(input).controller!.text, 'SS-000-SS');
      expect(tester.widget<TextField>(input).obscureText, isTrue);
      await tap(tester, find.text('Annuler'));
      expect(find.byType(TextField), findsNothing);
    },
  );

  for (final action in ['Ouvrir l’impression', 'Supprimer', 'Ouvrir le site']) {
    testWidgets('Consentement à 200 % en fenêtre réduite · $action', (
      tester,
    ) async {
      final calls = <String>[];
      final (home, opener) = switch (action) {
        'Ouvrir l’impression' => (
          Scaffold(
            body: PrintButton(
              PurchaseFile('A').summary(DateTime(2024)),
              output: (data) {
                if (data != null) calls.add(action);
              },
            ),
          ),
          find.byTooltip('Enregistrer en PDF'),
        ),
        'Supprimer' => (
          OfflinePage(
            run: (command) async {
              if (command == 'purge') calls.add(action);
              return 'ready';
            },
          ),
          find.text('Supprimer la copie publique'),
        ),
        _ => (
          Scaffold(
            body: PublicLink(PublicPage.ademe, open: (_) => calls.add(action)),
          ),
          find.text('Notice ADEME'),
        ),
      };
      await start(tester, home, 320);
      for (final label in ['Annuler', action]) {
        await tap(tester, opener);
        await tester.binding.setSurfaceSize(const Size(320, 260));
        await tester.pumpAndSettle();
        expect(calls, isEmpty);
        await tap(tester, find.text(label));
        expect(find.byType(AlertDialog), findsNothing);
        await tester.binding.setSurfaceSize(const Size(320, 640));
        await tester.pumpAndSettle();
      }
      expect(calls, [action]);
      expect(tester.takeException(), isNull);
    });
  }
}
