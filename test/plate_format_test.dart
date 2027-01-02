import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/car.dart';
import 'package:opencarhistory/filters.dart';

import 'car_test.dart' show openCatalog, sample;

// Every plate here is made up. The SS series is never issued.
const current = 'Format actuel';
const provisional = 'Numéro provisoire';
const older = 'ancien format';
const unrecognised = 'Format de plaque non reconnu';

void main() {
  test('Each format is told from the shape of the text alone', () {
    for (final (text, format) in [
      ('SS-000-SS', PlateFormat.current),
      ('ss 150 es', PlateFormat.current),
      ('WW-000-SS', PlateFormat.provisional),
      ('ww150es', PlateFormat.provisional),
      ('123 ABC 75', PlateFormat.older),
      ('1234-ab-2a', PlateFormat.older),
      ('12 A 974', PlateFormat.older),
      ('SI-000-SS', PlateFormat.unrecognised),
      ('ss000so', PlateFormat.unrecognised),
      ('US 000 SS', PlateFormat.unrecognised),
    ]) {
      expect(plateFormat(text), format, reason: text);
    }
  });

  test('Anything else is not called a plate', () {
    for (final text in [
      '',
      'Golf',
      'SS-150',
      'SS-150-ESS',
      'ZZZ00000000000000',
      'M10ALFVP000G340',
      'Golf SS-150-ES',
    ]) {
      expect(plateFormat(text), isNull, reason: text);
    }
  });

  test('No catalogue name or code has the shape of a current plate', () {
    for (final edition in catalogEditions) {
      for (final car in edition.decode(
        File(edition.asset).readAsStringSync(),
      )) {
        for (final text in [car.make, car.name, car.cnit, car.tvv]) {
          expect(
            plateFormat(text),
            isNot(anyOf(PlateFormat.current, PlateFormat.unrecognised)),
            reason: text,
          );
        }
      }
    }
  });

  testWidgets('The format appears with the reason why no car is listed', (
    tester,
  ) async {
    await openCatalog(tester, [
      [...sample]..[1] = 'iQ 100 CH',
    ]);
    Future<void> type(String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pumpAndSettle();
    }

    void shows(String? format) {
      for (final text in [current, provisional, older, unrecognised]) {
        expect(
          find.textContaining(text),
          text == format ? findsOneWidget : findsNothing,
          reason: text,
        );
      }
    }

    for (final mode in ['Marque et modèle', 'CNIT (D.2.1)']) {
      await tester.tap(find.text(mode));
      await tester.pumpAndSettle();
      shows(null);
      await type('SS-150-ES');
      shows(current);
      expect(find.text('Recherche par plaque impossible'), findsOneWidget);
      await type('WW-150-ES');
      shows(provisional);
      expect(find.text('Recherche par plaque impossible'), findsOneWidget);
      await type('123 ABC 75');
      shows(older);
      await type('SI-150-ES');
      shows(unrecognised);
      await type('ZZZ00000000000000');
      shows(null);
      await type('Introuvable');
      shows(null);
    }

    // A search that finds a car is never called a plate.
    await tester.tap(find.text('Marque et modèle'));
    await tester.pumpAndSettle();
    await type('iq 100 ch');
    expect(find.byType(CheckboxListTile), findsOneWidget);
    shows(null);
  });

  test('No message dates the car or suggests a fault', () {
    for (final format in PlateFormat.values) {
      final text = format.message.toLowerCase();
      expect(text, isNot(matches('fraude|suspect|anormal|faux')));
      if (format != PlateFormat.unrecognised) {
        expect(text, contains('pas l’âge de la voiture'));
      }
    }
  });

  testWidgets('The plate dates neither the car nor a fault', (tester) async {
    await openCatalog(tester, [sample]);
    await tester.enterText(find.byType(TextField), 'SS-150-ES');
    await tester.pumpAndSettle();
    final text = tester.widget<Text>(find.textContaining(current)).data!;
    expect(text, contains('pas l’âge de la voiture'));
    expect(text, contains('case B'));
    expect(text.toLowerCase(), isNot(contains('fraude')));
    // Only the input still holds what was typed.
    expect(find.textContaining('150'), findsOneWidget);
  });

  testWidgets('320 px and 200% text · each format is readable and announced', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openCatalog(tester, [sample]);
    final list = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    for (final (plate, format) in [
      ('SS-150-ES', current),
      ('WW-150-ES', provisional),
      ('123 ABC 75', older),
      ('SI-150-ES', unrecognised),
    ]) {
      await tester.enterText(find.byType(TextField), plate);
      await tester.pumpAndSettle();
      final text = find.textContaining(format);
      await tester.scrollUntilVisible(text, 80, scrollable: list);
      final box = tester.getRect(text);
      expect(box.left, greaterThanOrEqualTo(0));
      expect(box.right, lessThanOrEqualTo(320));
      final data = tester.getSemantics(text).getSemanticsData();
      expect(data.flagsCollection.isLiveRegion, isTrue, reason: plate);
      expect(data.label, contains(format));
      expect(data.label, isNot(contains('150')));
      expect(tester.takeException(), isNull);
    }
  });
}
