import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/checklist.dart';
import 'package:opencarhistory/history.dart';
import 'package:opencarhistory/inspection.dart';
import 'package:opencarhistory/mileage.dart';
import 'package:opencarhistory/purchase.dart';
import 'package:opencarhistory/timeline_ui.dart';

void main() {
  late PurchaseFile file;
  setUp(() => file = PurchaseFile('Voiture A'));
  String lines(Category c) {
    final t = file.timeline();
    return Checklist(
      t,
      MileageReport(t),
    ).groups[c]!.map((e) => '${e.reason} ${e.action}').join('\n');
  }

  void record(int year, int km) {
    file.inspections.entries.add(
      Inspection(
        source: InspectionSource.report,
        day: DateTime.utc(year, 3, 9),
        reading: km,
        unit: ReadingUnit.km,
        verdict: Verdict.favorable,
      ),
    );
  }

  HistoryFact situation(
    AdministrativeNote note, {
    int? day = 5,
    int consulted = 8,
    bool confirmed = true,
  }) => HistoryFact(
    kind: HistoryKind.situation,
    confirmed: confirmed,
    situation: note,
    day: day == null ? null : DateTime.utc(2024, 4, day),
    consulted: DateTime.utc(2024, 4, consulted),
  );

  test('Constats différents le même jour, puis correction et retrait', () {
    final opposition = situation(AdministrativeNote.opposition);
    final clear = situation(AdministrativeNote.clear, consulted: 6);
    for (final pair in [
      [opposition, clear],
      [clear, opposition],
    ]) {
      file.history
        ..clear()
        ..addAll(pair);
      final conflict = lines(Category.conflict);
      expect(conflict, contains('Mentions différentes le même jour'));
      expect(conflict, contains('Opposition mentionnée'));
      expect(conflict, contains('Aucun gage ni opposition signalé'));
      expect(conflict, contains('Date du constat · 05/04/2024'));
      expect(conflict, contains('Consultation · 06/04/2024'));
      expect(conflict, contains('Consultation · 08/04/2024'));
      expect(lines(Category.request), isNot(contains('situation actualisée')));
    }
    file.history.last = clear;
    expect(lines(Category.conflict), isEmpty);
    expect(lines(Category.documented), contains('05/04/2024'));
    file.history.clear();
    expect(lines(Category.request), contains('partager le rapport'));
  });

  test(
    'Dernier constat connu, sans déduire de levée ni compter les doublons',
    () {
      for (final note in [
        AdministrativeNote.pledge,
        AdministrativeNote.opposition,
        AdministrativeNote.both,
      ]) {
        final fact = situation(note);
        file.history
          ..clear()
          ..addAll([fact, fact, situation(AdministrativeNote.clear, day: 4)]);
        final requests = lines(Category.request);
        expect(requests, contains(note.label));
        expect('situation actualisée'.allMatches(requests), hasLength(1));
        expect(lines(Category.conflict), isEmpty);
        file.history.insert(0, situation(AdministrativeNote.clear, day: 6));
        expect(
          lines(Category.request),
          isNot(contains('situation actualisée')),
        );
        expect(lines(Category.documented), contains(note.label));
        expect(lines(Category.conflict), isEmpty);
      }
    },
  );

  test('Consultation, saisie à vérifier et information manquante restent distinctes', () {
    file.history.addAll([
      situation(AdministrativeNote.clear),
      situation(AdministrativeNote.pledge, confirmed: false),
      situation(AdministrativeNote.opposition, day: null),
      situation(AdministrativeNote.unknown),
    ]);
    expect(lines(Category.conflict), isEmpty);
    final requests = lines(Category.request);
    expect(requests, contains('Transcription à vérifier'));
    expect(requests, contains('Date du constat · inconnue'));
    expect(requests, contains('Non renseignée'));
    expect(lines(Category.documented), isNot(contains('Gage mentionné')));
  });

  testWidgets('320 px · retrouver les deux constats dans les questions', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    file.history.addAll([
      situation(AdministrativeNote.clear),
      situation(AdministrativeNote.pledge),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: VisitPage(alias: file.alias, read: file.timeline),
      ),
    );
    await tester.tap(find.text('Questions'));
    await tester.pumpAndSettle();
    expect(find.text('Écart à clarifier'), findsOneWidget);
    final card = find.textContaining('Mentions différentes le même jour');
    expect(card, findsOneWidget);
    expect(tester.widget<Text>(card).data, contains('Gage mentionné'));
    expect(tester.widget<Text>(card).data, contains('Aucun gage'));
    expect(tester.takeException(), isNull);
  });

  test('Dossier vide puis déclaration et HistoVec partiel', () {
    expect(lines(Category.documented), isEmpty);
    expect(lines(Category.request), contains('dernier PV'));
    file.inspections.entries.add(
      const Inspection(source: InspectionSource.declaration),
    );
    file.history.add(
      const HistoryFact(kind: HistoryKind.consultation, confirmed: false),
    );
    expect(lines(Category.request), contains('sans PV'));
    expect(lines(Category.request), contains('partager le rapport'));
    file.history[0] = const HistoryFact(
      kind: HistoryKind.damage,
      confirmed: true,
    );
    expect(lines(Category.request), isNot(contains('partager le rapport')));
    expect(lines(Category.request), contains('justificatifs de réparation'));
    expect(lines(Category.documented), contains('HistoVec'));
  });
  test(
    'Dernier PV favorable, baisse, correction puis conflit de même date',
    () {
      file.inspections.requireFavorable = true;
      record(2024, 147200);
      record(2026, 143800);
      expect(lines(Category.documented), contains('Critère satisfait'));
      expect(lines(Category.conflict), contains('−3 400 km'));
      file.inspections.entries.removeLast();
      record(2026, 148300);
      expect(lines(Category.conflict), isEmpty);
      expect(lines(Category.request), contains('HistoVec'));
      record(2026, 148500);
      expect(lines(Category.conflict), contains('même jour'));
      expect(lines(Category.conflict), isNot(contains('Baisse')));
    },
  );
  test('Une baisse reste signalée malgré un jour de lectures différentes', () {
    record(2019, 150000);
    record(2021, 160000);
    record(2021, 165000);
    record(2023, 90000);
    final reasons = lines(Category.conflict);
    expect(reasons, contains('Baisse de compteur · −60 000 km'));
    expect(reasons, contains('/2019 · PV consulté · 150 000 km'));
    expect(reasons, contains('/2023 · PV consulté · 90 000 km'));
    expect(reasons, contains('Lectures différentes le même jour'));
    expect(reasons, contains('Pouvez-vous vérifier ces deux lectures'));
    expect(reasons.toLowerCase(), isNot(contains('fraude')));
  });
  test('Une annonce sous un relevé antérieur demande une vérification', () {
    record(2025, 148321);
    file
      ..mileage = '90 000'
      ..declarationDate = '01/06/2026';
    final reasons = lines(Category.conflict);
    expect(reasons, contains('Kilométrage annoncé inférieur'));
    expect(reasons, contains('09/03/2025 · PV consulté · 148 321 km'));
    expect(reasons, contains('01/06/2026 · Annonce · 90 000 km'));
    expect(reasons, contains('Pouvez-vous vérifier ces deux valeurs'));
    expect(reasons.toLowerCase(), isNot(contains('fraude')));
    expect(lines(Category.request), contains('justificatif du kilométrage'));
    file.mileage = '149 000';
    expect(lines(Category.conflict), isEmpty);
  });
  testWidgets('320 px · passer des faits aux écarts et à la question', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    record(2024, 147200);
    record(2026, 143800);
    await tester.pumpWidget(
      MaterialApp(
        home: VisitPage(alias: file.alias, read: file.timeline),
      ),
    );
    await tester.tap(find.text('Compteur'));
    await tester.pumpAndSettle();
    expect(find.text('−3 400 km'), findsOneWidget);
    await tester.tap(find.text('Questions'));
    await tester.pumpAndSettle();
    expect(find.text('Écart à clarifier'), findsOneWidget);
    expect(find.textContaining('vérifier ces deux lectures'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
