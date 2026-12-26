import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/history.dart';
import 'package:opencarhistory/inspection.dart';
import 'package:opencarhistory/purchase.dart';
import 'package:opencarhistory/timeline.dart';
import 'package:opencarhistory/timeline_ui.dart';

void main() {
  test('Dates partielles et lectures contradictoires restent distinctes', () {
    final session = PurchaseSession();
    final file = session.current;
    final date = DateTime.utc(2024, 3, 11);
    file.mileage = '144000';
    file.inspections.entries.add(
      Inspection(
        source: InspectionSource.report,
        day: date,
        reading: 147200,
        unit: ReadingUnit.km,
      ),
    );
    file.history.add(
      HistoryFact(
        kind: HistoryKind.transfer,
        day: DateTime.utc(2021),
        consulted: date,
        confirmed: false,
      ),
    );
    file.services.addAll([
      ServiceRecord(
        source: ServiceSource.invoice,
        date: '11/03/2024',
        confirmed: true,
        reading: 140000,
        unit: ReadingUnit.km,
      ),
      ServiceRecord(
        source: ServiceSource.book,
        date: '03/2024',
        confirmed: false,
      ),
    ]);
    final data = file.timeline();
    expect(data.days, [DateTime.utc(2021), date]);
    expect(data.byDay[date]!.map((e) => e.reading), [147200, 140000]);
    expect(data.byDay[date]!.map((e) => e.duplicateKey).toSet(), hasLength(2));
    expect(data.byDay[data.days.first]!.single.consulted, date);
    expect(data.undated.map((e) => e.when), ['Date inconnue', '03/2024']);
    file.services.removeAt(0);
    expect(file.timeline().byDay[date], hasLength(1));
    session.active = 1;
    expect(session.current.timeline().events, isEmpty);
    session.clear(all: true);
    expect(session.current.timeline().events, isEmpty);
    expect(validateEventDate('2022'), isNull);
    expect(validateEventDate('13/2024'), isNotNull);
    expect(validateEventDate('31/02/2022'), isNotNull);
  });

  testWidgets(
    '360 px · ajouter, confirmer un regroupement, séparer, corriger et supprimer',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final file = PurchaseFile('Voiture A');
      await tester.pumpWidget(
        MaterialApp(
          home: VisitPage(alias: file.alias, read: file.timeline),
        ),
      );
      Future<void> tap(String text) async {
        final target = find.text(text).last;
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      expect(find.textContaining('Aucun fait saisi'), findsOneWidget);
      for (var i = 0; i < 2; i++) {
        await tap('Ajouter un entretien');
        await tester.enterText(find.byType(TextFormField).first, '11/03/2024');
        await tap('J’ai vérifié ces données sur la pièce');
        await tap('Enregistrer le relevé');
      }
      expect(find.text('Entretien'), findsNWidgets(2));
      await tap('Doublon possible · regrouper (2)');
      await tap('Annuler');
      expect(find.text('Entretien'), findsNWidgets(2));
      await tap('Doublon possible · regrouper (2)');
      await tap('Regrouper');
      expect(find.text('Entretien'), findsOneWidget);
      expect(file.services, hasLength(2));
      await tap('Séparer les 2 mentions');
      await tap('Modifier');
      await tester.enterText(find.byType(TextFormField).first, '2023');
      await tap('Enregistrer le relevé');
      expect(find.text('Sans date précise'), findsOneWidget);
      expect(file.services.last.confirmed, isFalse);
      await tap('Supprimer');
      await tap('Supprimer');
      expect(file.services, hasLength(1));
    },
  );

  testWidgets(
    'Entretien · refuser un groupe incomplet puis accepter une espace fine',
    (tester) async {
      final file = PurchaseFile('A');
      await tester.pumpWidget(
        MaterialApp(
          home: VisitPage(alias: file.alias, read: file.timeline),
        ),
      );
      Future<void> tap(String label) async {
        final target = find.text(label);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap('Ajouter un entretien');
      final reading = find.byType(TextFormField).last;
      await tester.enterText(reading, '12 34');
      await tap('Enregistrer le relevé');
      expect(file.services, isEmpty);
      expect(find.textContaining('1 à 7 chiffres'), findsOneWidget);
      await tester.enterText(reading, '147\u202f200');
      await tap('Enregistrer le relevé');
      expect(file.services.single.reading, 147200);
      expect(file.services.single.confirmed, isFalse);
    },
  );
}
