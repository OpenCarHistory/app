import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/car.dart';
import 'package:opencarhistory/filters.dart';

import 'car_test.dart' show sample, openCatalog;

void main() {
  test(
    'CNIT exact avant les préfixes, filtre par édition et valeurs manquantes',
    () {
      const other = CatalogEdition(
        sourceId: 'test',
        editionId: 'autre',
        label: 'Essai',
        asset: 'test',
        schemaVersion: 1,
      );
      final cars = [
        ...march2015.decode(
          jsonEncode([
            [...sample]..[2] = 'ABCD',
            sample,
            [...sample]..[4] = '',
          ]),
        ),
        ...other.decode(jsonEncode([sample])),
      ];
      expect(
        candidates(
          cars,
          ' ab-c ',
          SearchMode.cnit,
          const Filters(),
        ).map((c) => c.cnit),
        ['ABC', 'ABC', 'ABC', 'ABCD'],
      );
      expect(
        candidates(
          cars,
          'Mégane DCI',
          SearchMode.model,
          const Filters(),
        ).length,
        4,
      );
      expect(
        candidates(cars, 'Megane', SearchMode.cnit, const Filters()),
        isEmpty,
      );
      expect(
        candidates(cars, 'ab', SearchMode.cnit, Filters(edition: other.id)),
        [cars.last],
      );
      expect(
        candidates(
          cars,
          '',
          SearchMode.model,
          const Filters(energy: 'GO', gearbox: 'M 6', minKw: 81, maxKw: 81),
        ),
        [cars.first, cars[1], cars.last],
      );
      expect(
        candidates(cars, '', SearchMode.model, const Filters(gearbox: 'A 4')),
        isEmpty,
      );
      expect(
        candidates(cars, '', SearchMode.model, const Filters(maxKw: 0)),
        isEmpty,
      );
      expect(normalize('Citroën · ÉTOILE'), 'citroen etoile');
    },
  );

  testWidgets(
    '360 px · mode CNIT, plage impossible, filtre vide et sélection conservée',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await openCatalog(tester, [
        sample,
        [...sample]..[4] = '100',
      ]);
      Future<void> tap(Finder item) async {
        await tester.ensureVisible(item);
        await tester.pumpAndSettle();
        await tester.tap(item);
        await tester.pumpAndSettle();
      }

      await tap(find.text('CNIT (D.2.1)'));
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pumpAndSettle();
      await tap(find.byType(CheckboxListTile).first);
      await tap(find.byTooltip('Filtres'));
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, '110');
      await tester.enterText(fields.last, '90');
      await tap(find.text('Appliquer les filtres'));
      expect(find.text('Maximum inférieur au minimum'), findsOneWidget);
      await tester.enterText(fields.last, '125,5');
      await tap(find.text('Appliquer les filtres'));
      expect(find.text('Aucune version trouvée'), findsOneWidget);
      expect(find.text('Voir la fiche'), findsOneWidget);
      await tap(find.byTooltip('Réinitialiser les filtres'));
      expect(find.byType(CheckboxListTile), findsNWidgets(2));
      await tap(find.byType(CheckboxListTile).last);
      expect(find.text('Comparer les 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
