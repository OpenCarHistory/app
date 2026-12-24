import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/inspection.dart';
import 'package:opencarhistory/observation_date.dart';
import 'package:opencarhistory/inspection_ui.dart';
import 'package:opencarhistory/purchase.dart';

void main() {
  final old = DateTime.utc(2022, 3, 12);
  final recent = DateTime.utc(2024, 3, 11);
  Inspection report(
    DateTime? day,
    Verdict result, {
    FollowUp followUp = FollowUp.unspecified,
  }) => Inspection(
    day: day,
    source: InspectionSource.report,
    verdict: result,
    followUp: followUp,
  );

  test('Les dates impossibles ne sont pas normalisées', () {
    expect(validatePastDay('01/01/9999'), isNotNull);
    expect(validatePastDay(''), isNull);
    expect(parseDay('29/02/2024'), DateTime.utc(2024, 2, 29));
    for (final day in [
      '29/02/2023',
      '31/04/2024',
      '2024',
      '01/15/2024',
      '',
      '01/01/0000',
    ]) {
      expect(parseDay(day), isNull);
    }
  });

  test('CT annoncé sans PV, résultat illisible ou date inconnue', () {
    final log = InspectionLog();
    expect(log.requireFavorable, isFalse);
    log.entries.add(
      Inspection(
        source: InspectionSource.declaration,
        day: recent,
        verdict: Verdict.favorable,
      ),
    );
    expect(log.status, InspectionStatus.missing);
    log.entries.add(report(recent, Verdict.unknown));
    expect(log.status, InspectionStatus.incomplete);
    log.entries.add(report(null, Verdict.favorable));
    expect(log.status, InspectionStatus.uncertain);
  });

  test(
    'Un PV plus récent prime, indépendamment de la saisie et du compteur',
    () {
      final log = InspectionLog();
      final last = report(
        recent,
        Verdict.favorable,
        followUp: FollowUp.completed,
      );
      log.entries.addAll([
        last,
        report(old, Verdict.major, followUp: FollowUp.required),
      ]);
      expect(log.latestReports.single, last);
      expect(last.reading, isNull);
      expect(log.status, InspectionStatus.satisfied);
      log.entries.remove(last);
      expect(log.status, InspectionStatus.pending);
      log.entries[0] = report(old, Verdict.critical);
      expect(log.status, InspectionStatus.negative);
    },
  );

  test('Contre-visite en attente et contradictions non résolues', () {
    final log = InspectionLog();
    log.entries.add(
      report(recent, Verdict.favorable, followUp: FollowUp.required),
    );
    expect(log.status, InspectionStatus.pending);
    log.entries.add(report(recent, Verdict.unfavorable));
    expect(log.latestReports, hasLength(2));
    expect(log.status, InspectionStatus.uncertain);
    log.entries[0] = report(recent, Verdict.favorable);
    log.entries[1] = Inspection(
      source: InspectionSource.declaration,
      day: recent,
      verdict: Verdict.major,
    );
    expect(log.status, InspectionStatus.uncertain);
    log.entries[1] = Inspection(
      source: InspectionSource.declaration,
      day: DateTime.utc(2025),
    );
    expect(log.status, InspectionStatus.uncertain);
    log.entries.removeLast();
    expect(log.status, InspectionStatus.satisfied);
  });

  test('Dossiers et effacement isolent les contrôles et le critère', () {
    final session = PurchaseSession();
    session.current.inspections.requireFavorable = true;
    session.current.inspections.entries.add(report(old, Verdict.favorable));
    session.active = 1;
    expect(session.current.inspections.entries, isEmpty);
    session.current.inspections.entries.add(report(recent, Verdict.major));
    session.active = 0;
    session.clear(all: false);
    expect(session.current.inspections.entries, isEmpty);
    expect(session.current.inspections.requireFavorable, isFalse);
    session.active = 1;
    expect(session.current.inspections.status, InspectionStatus.negative);
    session.clear(all: true);
    session.active = 1;
    expect(session.current.inspections.entries, isEmpty);
  });

  testWidgets('320 px · saisie, correction, abandon et suppression du PV', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final log = InspectionLog();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: InspectionSection(log: log)),
        ),
      ),
    );
    Future<void> tap(String text, {bool menu = false}) async {
      final item = find.text(text).last;
      if (!menu) await tester.ensureVisible(item);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    await tap('CT favorable documenté avant déplacement');
    expect(find.text(InspectionStatus.missing.label), findsOneWidget);
    await tap('Ajouter un contrôle');
    await tap('Déclaration');
    await tap('PV consulté', menu: true);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, '31/02/2024');
    await tester.enterText(fields.last, '-12.3');
    await tap('Enregistrer le contrôle');
    expect(log.entries, isEmpty);
    expect(find.textContaining('Date attendue'), findsOneWidget);
    expect(find.textContaining('nombre entier'), findsOneWidget);
    await tester.enterText(fields.first, '11/03/2024');
    await tester.enterText(fields.last, '147 200');
    await tap('Non renseigné');
    await tap('Favorable', menu: true);
    await tap('unité inconnue');
    await tap('km', menu: true);
    await tap('Enregistrer le contrôle');
    expect(log.entries.single.reading, 147200);
    expect(log.entries.single.unit, ReadingUnit.km);
    expect(find.textContaining('Dernier PV consulté'), findsOneWidget);
    expect(find.text(InspectionStatus.satisfied.label), findsOneWidget);
    await tap('Modifier');
    await tester.enterText(fields.last, '0');
    await tap('Annuler');
    expect(log.entries.single.reading, 147200);
    await tap('Modifier');
    await tester.enterText(fields.last, '148300');
    await tap('Enregistrer le contrôle');
    expect(log.entries.single.reading, 148300);
    await tap('Supprimer');
    await tap('Annuler');
    expect(log.entries, hasLength(1));
    await tap('Supprimer');
    await tap('Supprimer', menu: true);
    expect(log.entries, isEmpty);
    expect(find.text(InspectionStatus.missing.label), findsOneWidget);
  });
}
