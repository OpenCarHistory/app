import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/main.dart';
import 'package:opencarhistory/purchase.dart';

import 'car_test.dart' show openCatalog, sample, readCar;

void main() {
  for (final width in [320.0, 360.0, 390.0]) {
    testWidgets('Rotation, clavier et texte agrandi à ${width.toInt()} px', (
      tester,
    ) async {
      final portrait = Size(width, width * 2);
      tester.view.physicalSize = portrait * tester.view.devicePixelRatio;
      addTearDown(tester.view.resetPhysicalSize);
      await openCatalog(tester, [
        [...sample]..[1] = 'MEGANE ' * 12,
      ]);
      await tester.enterText(find.byType(TextField), 'ABC');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      tester.view.physicalSize =
          portrait.flipped * tester.view.devicePixelRatio;
      await tester.pumpAndSettle();
      final menu = find.byIcon(Icons.manage_search);
      expect(menu.hitTestable(), findsOneWidget);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('CNIT (D.2.1)'));
      await tester.pumpAndSettle();
      expect(find.text('Code D.2.1'), findsOneWidget);
      expect(find.text('Voir la fiche').hitTestable(), findsOneWidget);
      tester.view.physicalSize = portrait * tester.view.devicePixelRatio;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.viewInsets = FakeViewPadding(
        bottom: 310 * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'ABC');
      await tester.pumpAndSettle();
      expect(find.byTooltip('Effacer').hitTestable(), findsOneWidget);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Voir la fiche'));
      await tester.pumpAndSettle();
      expect(find.text('Fiche technique'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Mes dossiers').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Confirmer l’effacement à 200 % sur ${width.toInt()} px et en paysage',
      (tester) async {
        final size = Size(width, width * 2);
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final session = PurchaseSession();
        session.current.model = 'Fictive A';
        session.active = 1;
        session.current.model = 'Fictive B';
        await tester.pumpWidget(
          MaterialApp(home: PurchasePage(session: session)),
        );
        Future<void> tap(String label) async {
          final target = find.text(label);
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          expect(target.hitTestable(), findsOneWidget);
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        await tap('Effacer ce dossier');
        expect(find.text('Effacer le dossier « Voiture B » ?'), findsOneWidget);
        await tester.binding.setSurfaceSize(size.flipped);
        await tester.pumpAndSettle();
        await tap('Annuler');
        expect(session.current.model, 'Fictive B');
        await tap('Effacer ce dossier');
        await tap('Confirmer l’effacement');
        expect(session.current.model, isEmpty);
        await tester.binding.setSurfaceSize(size);
        await tester.pumpAndSettle();
        await tap('Voiture A');
        expect(session.current.model, 'Fictive A');
        await tap('Effacer les deux dossiers');
        expect(find.text('Effacer les deux dossiers ?'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(session.current.model, 'Fictive A');
        await tap('Effacer les deux dossiers');
        tester.view.viewInsets = FakeViewPadding(
          bottom: 310 * tester.view.devicePixelRatio,
        );
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(find.text('Annuler').hitTestable(), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(session.current.model, 'Fictive A');
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        await tap('Effacer les deux dossiers');
        await tap('Confirmer l’effacement');
        expect(session.current.model, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Les valeurs annoncent le champ et le côté, y compris après inversion',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TechnicalSheet([
              readCar(sample),
              readCar([...sample]..[2] = 'XYZ'),
            ]),
          ),
        ),
      );
      expect(find.bySemanticsLabel('CNIT · gauche · ABC'), findsOneWidget);
      await tester.tap(find.text('Inverser les colonnes'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('CNIT · droite · ABC'), findsOneWidget);
    },
  );

  testWidgets(
    'Catalogue en erreur, ouvrir le dossier puis revenir au clavier',
    (tester) async {
      await openCatalog(tester, [
        ['incomplet'],
      ]);
      final error = find.textContaining('Catalogue indisponible');
      expect(
        tester
            .getSemantics(error)
            .getSemanticsData()
            .flagsCollection
            .isLiveRegion,
        isTrue,
      );
      await tester.tap(find.text('Mes dossiers'));
      await tester.pumpAndSettle();
      expect(find.text('Relire la synthèse'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(error, findsOneWidget);
    },
  );
}
