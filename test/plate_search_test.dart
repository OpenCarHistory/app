import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/car.dart';
import 'package:opencarhistory/filters.dart';
import 'package:opencarhistory/registration_guide.dart';

import 'car_test.dart' show openCatalog, sample;

// Every plate and VIN here is made up. The SS series is never issued.
const plates = [
  'SS-000-SS',
  'SS 150 ES',
  'SS150ES',
  'ss-150-es',
  ' Ss - 150 – eS ',
];
const refusal = 'Recherche par plaque impossible';
const hint = 'ancienne plaque ou un VIN';

/// Holds every piece of the plates above, so a split search would list it.
final lookalike = [...sample]..[1] = 'SS 000 150 ES';

void main() {
  late List<Car> catalog;
  setUpAll(() {
    catalog = [
      for (final edition in catalogEditions)
        ...edition.decode(File(edition.asset).readAsStringSync()),
    ];
  });

  test('A complete current plate gives no result in either mode', () {
    for (final plate in plates) {
      expect(isPlate(plate), isTrue, reason: plate);
      for (final mode in SearchMode.values) {
        expect(
          candidates(catalog, plate, mode, const Filters()),
          isEmpty,
          reason: '$plate, $mode',
        );
        expect(
          candidates(catalog, plate, mode, const Filters(energy: 'ES')),
          isEmpty,
        );
      }
    }
  });

  test('Part of a plate, or letters never issued, stay a normal search', () {
    for (final text in [
      '',
      'SS',
      'SS-150',
      'SS-150-E',
      'SS-150-ESS',
      'IQ 100 CH',
      'S&S 110ch',
      'Golf SS-150-ES',
    ]) {
      expect(isPlate(text), isFalse, reason: text);
    }
  });

  test('No catalogue name or code is taken for a plate', () {
    for (final car in catalog) {
      for (final text in [car.make, car.name, car.cnit, car.tvv]) {
        expect(isPlate(text), isFalse, reason: text);
      }
    }
  });

  test('An older plate or a VIN is only suspected', () {
    for (final text in [
      '123 ABC 75',
      '123-abc-75',
      '123ABC75',
      '1234 AB 2A',
      '12 A 974',
      'ZZZ00000000000000',
      'zzz 000000 00000000',
    ]) {
      expect(mayBeOlderPlateOrVin(text), isTrue, reason: text);
      expect(isPlate(text), isFalse, reason: text);
    }
    for (final text in [
      '',
      'Golf',
      'Mégane dCi',
      'M10ALFVP000G340',
      '000G349',
      'ZZZ0000000000000',
      'ZZZ000000000000000',
      'ZZZ0000000000000O',
    ]) {
      expect(mayBeOlderPlateOrVin(text), isFalse, reason: text);
    }
  });

  test('A valid search shaped like an older plate keeps its results', () {
    for (final text in ['308 SW 110', '208 GTI 200', '320 D 163']) {
      expect(
        candidates(catalog, text, SearchMode.model, const Filters()),
        isNotEmpty,
        reason: text,
      );
    }
  });

  testWidgets('The plate message replaces the results in both modes', (
    tester,
  ) async {
    await openCatalog(tester, [lookalike]);
    await tester.enterText(find.byType(TextField), 'ss 150');
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsOneWidget);
    for (final mode in ['Marque et modèle', 'CNIT (D.2.1)']) {
      await tester.tap(find.text(mode));
      await tester.pumpAndSettle();
      for (final plate in plates) {
        await tester.enterText(find.byType(TextField), plate);
        await tester.pumpAndSettle();
        expect(find.text(refusal), findsOneWidget, reason: '$mode $plate');
        expect(find.byType(CheckboxListTile), findsNothing);
        expect(find.byType(RegistrationGuideButton), findsOneWidget);
        expect(find.text('Aucune version trouvée'), findsNothing);
        expect(find.textContaining('0 candidat'), findsNothing);
        // Only the input still holds what was typed.
        expect(find.textContaining(plate.trim()), findsOneWidget);
      }
    }
    await tester.tap(find.byTooltip('Effacer'));
    await tester.pumpAndSettle();
    expect(find.text(refusal), findsNothing);
    expect(find.text('Comparer deux versions'), findsOneWidget);
  });

  testWidgets('An older plate or a VIN gets a hint only without a result', (
    tester,
  ) async {
    await openCatalog(tester, [
      [...sample]..[1] = '308 SW 110',
    ]);
    Future<void> type(String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pumpAndSettle();
    }

    for (final text in ['123 ABC 75', 'ZZZ00000000000000']) {
      await type(text);
      expect(find.text('Aucune version trouvée'), findsOneWidget);
      expect(find.textContaining(hint), findsOneWidget);
      expect(find.text(refusal), findsNothing);
    }
    await type('Introuvable');
    expect(find.textContaining(hint), findsNothing);
    await type('308 SW 110');
    expect(find.byType(CheckboxListTile), findsOneWidget);
    expect(find.textContaining(hint), findsNothing);

    // A filter that hides the car does not turn its name into a plate.
    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '900');
    await tester.tap(find.text('Appliquer les filtres'));
    await tester.pumpAndSettle();
    expect(find.text('Aucune version trouvée'), findsOneWidget);
    expect(find.textContaining(hint), findsNothing);
  });

  testWidgets('320 px and 200% text · readable, announced, guide reachable', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openCatalog(tester, [lookalike]);
    final list = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;

    await tester.enterText(find.byType(TextField), 'SS-150-ES');
    await tester.pumpAndSettle();
    for (final message in [refusal, 'à partir de sa plaque']) {
      final text = find.textContaining(message);
      await tester.scrollUntilVisible(text, 80, scrollable: list);
      final box = tester.getRect(text);
      expect(box.left, greaterThanOrEqualTo(0));
      expect(box.right, lessThanOrEqualTo(320));
    }
    final data = tester
        .getSemantics(find.textContaining('à partir de sa plaque'))
        .getSemanticsData();
    expect(data.flagsCollection.isLiveRegion, isTrue);
    expect(data.label, contains(refusal));
    expect(data.label, contains('à partir de sa plaque'));
    expect(data.label, isNot(contains('150')));

    final guide = find.byType(RegistrationGuideButton);
    await tester.scrollUntilVisible(guide, 80, scrollable: list);
    await tester.pumpAndSettle();
    await tester.tap(guide);
    await tester.pumpAndSettle();
    expect(find.text('Tu as seulement la plaque ?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('The hint for an older plate or a VIN is announced', (
    tester,
  ) async {
    await openCatalog(tester, [sample]);
    await tester.enterText(find.byType(TextField), '123 ABC 75');
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(find.textContaining(hint))
          .getSemanticsData()
          .flagsCollection
          .isLiveRegion,
      isTrue,
    );
  });
}
