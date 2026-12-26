import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/history.dart';
import 'package:opencarhistory/history_ui.dart';
import 'package:opencarhistory/purchase.dart';

void main() {
  test('Le nombre explicitement indiqué reste séparé des changements', () {
    final session = PurchaseSession();
    final list = session.current.history;
    list.addAll([
      const HistoryFact(kind: HistoryKind.transfer, confirmed: false),
      const HistoryFact(kind: HistoryKind.transfer, confirmed: true),
      const HistoryFact(kind: HistoryKind.owners, owners: 5, confirmed: true),
    ]);
    list.removeAt(0);
    expect(list.first.owners, isNull);
    expect(list.last.owners, 5);
    expect(list.last.provenance, contains('HistoVec'));
    expect(list.first.dates, contains('inconnue'));
    session.active = 1;
    expect(session.current.history, isEmpty);
    session.current.history.add(
      const HistoryFact(kind: HistoryKind.damage, confirmed: false),
    );
    session.clear(all: false);
    expect(session.current.history, isEmpty);
    session.active = 0;
    expect(session.current.history, hasLength(2));
    session.clear(all: true);
    expect(session.current.history, isEmpty);
  });

  testWidgets(
    'Rapport partiel, confirmation, correction et suppression à 360 px',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final facts = <HistoryFact>[];
      await tester.pumpWidget(MaterialApp(home: HistoryPage(facts: facts)));
      Future<void> tap(String text, {bool menu = false}) async {
        final target = find.text(text).last;
        if (!menu) await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      expect(find.textContaining('Aucun relevé'), findsOneWidget);
      expect(find.textContaining('exclure un accident'), findsOneWidget);
      await tap('Ajouter un relevé');
      await tap(HistoryKind.consultation.label);
      await tap(HistoryKind.damage.label, menu: true);
      final dates = find.byType(TextFormField);
      await tester.enterText(dates.last, '04/05/2024');
      await tap('Enregistrer le relevé');
      expect(facts.single.day, isNull);
      expect(facts.single.confirmed, isFalse);
      expect(facts.single.kind, HistoryKind.damage);
      expect(facts.single.consulted, DateTime.utc(2024, 5, 4));
      expect(find.textContaining('HistoVec · À vérifier'), findsOneWidget);
      await tap('Modifier');
      await tester.enterText(dates.first, '05/05/2024');
      await tap('Enregistrer le relevé');
      expect(find.textContaining('antérieure'), findsOneWidget);
      expect(facts.single.day, isNull);
      await tester.enterText(dates.first, '03/05/2024');
      await tap('J’ai vérifié la transcription sur le rapport');
      await tap('Enregistrer le relevé');
      expect(facts.single.confirmed, isTrue);
      expect(facts.single.day, DateTime.utc(2024, 5, 3));
      await tap('Modifier');
      await tester.enterText(dates.first, '01/05/2024');
      await tap('Enregistrer le relevé');
      expect(facts.single.confirmed, isFalse);
      await tap('Supprimer');
      await tap('Annuler');
      expect(facts, hasLength(1));
      await tap('Supprimer');
      await tap('Supprimer', menu: true);
      expect(facts, isEmpty);
      expect(find.textContaining('Aucun relevé'), findsOneWidget);
    },
  );

  testWidgets(
    'Situation datée et changement de rubrique sans valeur résiduelle',
    (tester) async {
      final facts = <HistoryFact>[];
      await tester.pumpWidget(MaterialApp(home: HistoryPage(facts: facts)));
      Future<void> tap(String label) async {
        final item = find.text(label).last;
        await tester.tap(item);
        await tester.pumpAndSettle();
      }

      await tap('Ajouter un relevé');
      await tap(HistoryKind.consultation.label);
      await tap(HistoryKind.situation.label);
      await tap(AdministrativeNote.unknown.label);
      await tap(AdministrativeNote.pledge.label);
      await tester.enterText(find.byType(TextFormField).first, '10/09/2023');
      await tap('Enregistrer le relevé');
      expect(facts.single.situation, AdministrativeNote.pledge);
      expect(facts.single.day, DateTime.utc(2023, 9, 10));
      await tap('Modifier');
      await tap(HistoryKind.situation.label);
      await tap(HistoryKind.owners.label);
      await tester.enterText(find.byType(TextFormField).first, '4');
      await tap('Enregistrer le relevé');
      expect(facts.single.situation, AdministrativeNote.unknown);
      expect(facts.single.day, isNull);
      expect(facts.single.owners, 4);
    },
  );
}
