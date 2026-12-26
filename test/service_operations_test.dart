import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/checklist.dart';
import 'package:opencarhistory/inspection.dart';
import 'package:opencarhistory/mileage.dart';
import 'package:opencarhistory/purchase.dart';
import 'package:opencarhistory/timeline.dart';
import 'package:opencarhistory/timeline_ui.dart';

void main() {
  const oil = ServiceOperation.oil;
  const filters = ServiceOperation.filters;
  const brakes = ServiceOperation.brakes;
  late PurchaseFile file;
  setUp(() => file = PurchaseFile('A'));

  ServiceRecord invoice(Set<ServiceOperation> operations) => ServiceRecord(
    source: ServiceSource.invoice,
    date: '15/03/2024',
    confirmed: true,
    operations: operations,
    reading: 65000,
    unit: ReadingUnit.km,
  );

  List<Check> checks(Category category) {
    final data = file.timeline();
    return Checklist(data, MileageReport(data)).groups[category]!;
  }

  String report() => [
    for (final section in file.summary(DateTime.utc(2025)).sections)
      for (final line in section.lines) '${line.title} ${line.detail}',
  ].join('\n');

  test('Même jour et lecture, seules les mêmes opérations se regroupent', () {
    final choices = {filters, oil};
    final first = invoice(choices);
    choices.clear();
    expect(first.operations, {oil, filters});
    file.services.addAll([
      first,
      invoice({oil, filters}),
      invoice({brakes}),
      invoice({}),
    ]);
    final events = file.timeline().events;
    expect(events.first.title, 'Entretien · Vidange, Filtres');
    expect(events[0].duplicateKey, events[1].duplicateKey);
    expect(events.map((e) => e.duplicateKey).toSet(), hasLength(3));
    expect(events.last.title, 'Entretien');
    expect(
      checks(Category.documented).map((c) => c.reason).join(),
      contains('Freins'),
    );
    expect(report(), contains('Vidange, Filtres'));
    expect(report(), contains('Entretien · Freins'));
    expect(MileageReport(file.timeline()).conflicts, isEmpty);
  });

  test('Travaux déclarés, question unique et aucune preuve ni calcul', () {
    file.services.add(
      ServiceRecord(
        source: ServiceSource.seller,
        confirmed: true,
        date: '03/2024',
        operations: {brakes},
        reading: 65000,
      ),
    );
    expect(checks(Category.documented), isEmpty);
    final request = checks(Category.request)
        .singleWhere((c) => c.reason.contains('65 000'));
    expect(request.reason, contains('Freins · 03/2024 · Vendeur'));
    expect(request.action, contains('lecture et l’unité'));
    expect(
      report(),
      contains('Entretien · Freins · 65 000 unité inconnue · À vérifier'),
    );
    expect(MileageReport(file.timeline()).changes, isEmpty);
    file.services.clear();
    expect(report(), isNot(contains('Freins')));
  });

  test('Carnet sans lecture puis remplacement, aucune date inventée', () {
    file.services.add(
      ServiceRecord(
        source: ServiceSource.book,
        date: '',
        confirmed: false,
        operations: {oil},
      ),
    );
    final request = checks(Category.request)
        .singleWhere((c) => c.reason.contains('Vidange'));
    expect(request.action, isNot(contains('compteur')));
    expect(file.timeline().days, isEmpty);
    file.services.addAll([
      invoice({brakes}),
      ServiceRecord(
        source: ServiceSource.invoice,
        date: '04/2024',
        confirmed: true,
        replacement: true,
        operations: {filters},
      ),
      ServiceRecord(
        source: ServiceSource.book,
        date: '01/05/2024',
        confirmed: true,
        reading: 200,
        unit: ReadingUnit.km,
      ),
    ]);
    expect(MileageReport(file.timeline()).changes, isEmpty);
    expect(report(), contains('Remplacement du compteur · Filtres'));
    expect(report(), contains('avant et après'));
  });

  testWidgets(
    '320 px à 200 % · plusieurs choix, correction, annulation et retrait',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          home: VisitPage(alias: file.alias, read: file.timeline),
        ),
      );
      Future<void> tap(String label) async {
        if (label == 'Modifier') {
          await tester.scrollUntilVisible(
            find.text(label),
            200,
            scrollable: find
                .descendant(
                  of: find.byType(ListView).first,
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.pumpAndSettle();
        }
        final target = find.text(label).last;
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        expect(target.hitTestable(), findsOneWidget, reason: label);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      const verify = 'J’ai vérifié ces données sur la pièce';
      const save = 'Enregistrer le relevé';
      await tap('Ajouter un entretien');
      await tap('Opérations');
      await tap('Filtres');
      await tap('Vidange');
      await tap('Opérations');
      await tap(verify);
      await tap(save);
      expect(file.services.single.confirmed, isTrue);
      expect(file.services.single.operations, {oil, filters});
      await tap('Modifier');
      await tap('Opérations');
      await tap('Freins');
      await tap('Annuler');
      expect(file.services.single.operations, {oil, filters});
      await tap('Modifier');
      await tap(verify);
      await tap('Opérations');
      await tap('Filtres');
      await tap('Opérations');
      await tap(save);
      expect(file.services.single.operations, {oil});
      expect(file.services.single.confirmed, isFalse);
      await tap('Modifier');
      await tap('Opérations');
      await tap('Vidange');
      await tap(save);
      expect(file.services.single.operations, isEmpty);
      expect(report(), isNot(contains('Vidange')));
      expect(tester.takeException(), isNull);
    },
  );
}
