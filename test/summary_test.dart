import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/car.dart';
import 'package:opencarhistory/checklist.dart';
import 'package:opencarhistory/history.dart';
import 'package:opencarhistory/inspection.dart';
import 'package:opencarhistory/mileage.dart';
import 'package:opencarhistory/purchase.dart';
import 'package:opencarhistory/summary.dart';
import 'package:opencarhistory/summary_ui.dart';
import 'package:opencarhistory/timeline.dart';

final today = DateTime(2026, 6, 15);
final car = march2015
    .decode(
      '[["Fictive","Étoile","TYPEEXCLU","ES","90","1100","","","","M 5","VARIANTEEXCLUE"]]',
    )
    .single;

String read(PurchaseSummary summary) => [
  summary.date,
  summary.model,
  for (final section in summary.sections) ...[
    section.heading,
    for (final line in section.lines) ...[line.title, line.detail],
  ],
].join('\n');

void main() {
  test('La synthèse signale les mentions HistoVec divergentes et suit la correction', () {
    final file = PurchaseFile('A');
    HistoryFact fact(AdministrativeNote note) => HistoryFact(
      kind: HistoryKind.situation,
      confirmed: true,
      situation: note,
      day: DateTime.utc(2024, 4, 5),
    );
    file.history.addAll([
      fact(AdministrativeNote.clear),
      fact(AdministrativeNote.opposition),
    ]);
    final before = file.summary(today);
    expect(read(before), contains('1 écart à clarifier'));
    expect(read(before), contains(HistoryFact.situationWarning));
    expect(read(before), contains('Mentions différentes le même jour'));
    file.history.removeAt(0);
    final after = read(file.summary(today));
    expect(after, contains('0 écart à clarifier'));
    expect(after, contains('situation actualisée'));
    expect(after, isNot(contains('Aucun gage')));
    expect(read(before), contains('Aucun gage'));
    expect(
      read(PurchaseFile('B').summary(today)),
      isNot(contains('Opposition')),
    );
  });

  test(
    'Dossier vide, source et projection sans texte libre ni codes de type',
    () {
      final file = PurchaseFile('ALIASPRIVE');
      final empty = read(file.summary(today));
      expect(empty, contains('Aucune fiche associée'));
      expect(empty, contains('Aucun justificatif confirmé'));
      expect(empty, contains('partager le rapport HistoVec'));
      file
        ..model = 'ANNONCEPRIVEE'
        ..mileage = '143800'
        ..candidate = car;
      file.services.add(
        ServiceRecord(
          source: ServiceSource.invoice,
          date: 'DATEPRIVEE',
          confirmed: true,
          reading: 141100,
        ),
      );
      final text = read(file.summary(today));
      for (final excluded in [
        'ALIASPRIVE',
        'ANNONCEPRIVEE',
        'DATEPRIVEE',
        'TYPEEXCLU',
        'VARIANTEEXCLUE',
        'ligne 1',
      ]) {
        expect(text, isNot(contains(excluded)));
      }
      for (final value in [
        '15/06/2026',
        'Fictive Étoile',
        '90 kW',
        'ADEME · Mars 2015',
        'Licence Ouverte',
        '143 800 km annoncés',
        'Date inconnue · Facture',
      ]) {
        expect(text, contains(value));
      }
    },
  );

  test(
    'Les calculs suivent les corrections sans modifier la vue déjà préparée',
    () {
      final file = PurchaseFile('A');
      Inspection report(int year, int amount) => Inspection(
        day: DateTime.utc(year, 3, 9),
        source: InspectionSource.report,
        verdict: Verdict.favorable,
        reading: amount,
        unit: ReadingUnit.km,
      );
      file.inspections.entries.addAll([
        report(2024, 147200),
        report(2026, 143800),
      ]);
      final first = file.summary(today);
      file.inspections.entries.last = report(2026, 148300);
      expect(read(first), contains('Baisse de compteur'));
      expect(read(first), contains('09/03/2024 · PV consulté · 147 200 km'));
      expect(read(first), contains('−3 400 km'));
      final second = read(file.summary(today));
      expect(second, isNot(contains('Baisse de compteur')));
      expect(second, contains('+1 100 km'));
      expect(second, contains('partager le rapport HistoVec'));
    },
  );

  testWidgets(
    'Associer, relire, retirer et effacer une fiche sans toucher à B',
    (tester) async {
      final session = PurchaseSession();
      await tester.pumpWidget(
        MaterialApp(
          home: PurchasePage(session: session, candidates: [car]),
        ),
      );
      Future<void> tap(Finder item) async {
        await tester.ensureVisible(item);
        await tester.pumpAndSettle();
        await tester.tap(item);
        await tester.pumpAndSettle();
      }

      expect(session.current.candidate, isNull);
      await tap(find.text('Associer une fiche'));
      await tap(find.text('Annuler'));
      expect(session.current.candidate, isNull);
      await tap(find.text('Associer une fiche'));
      await tap(find.textContaining('Fictive Étoile'));
      await tap(find.text('Relire la synthèse'));
      expect(find.text('Fictive Étoile'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(find.text('Voiture B'));
      expect(session.current.candidate, isNull);
      await tap(find.text('Voiture A'));
      expect(session.current.candidate, car);
      await tap(find.text('Retirer la fiche'));
      expect(session.current.candidate, isNull);
      await tap(find.text('Associer une fiche'));
      await tap(find.textContaining('Fictive Étoile'));
      await tap(find.text('Effacer ce dossier'));
      await tap(find.text('Confirmer l’effacement'));
      expect(session.current.candidate, isNull);
    },
  );

  for (final width in [320.0, 360.0, 390.0]) {
    testWidgets('Deux lignes du même type à ${width.toInt()} px et 200 %', (
      tester,
    ) async {
      final size = Size(width, width * 2);
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final cars = march2015.decode(
        '[["Fictive","Étoile","TYPEEXCLU","ES/GP","90","1100","","","","M 5","VARIANTEEXCLUE"],'
        '["Fictive","Étoile","TYPEEXCLU","GP/ES","90","1100","","","","M 5","VARIANTEEXCLUE"]]',
      );
      final session = PurchaseSession();
      await tester.pumpWidget(
        MaterialApp(
          home: PurchasePage(session: session, candidates: cars),
        ),
      );
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        expect(target.hitTestable(), findsOneWidget);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Associer une fiche'));
      final options = find.byType(SimpleDialogOption);
      expect(options, findsNWidgets(2));
      for (final (index, item) in cars.indexed) {
        final line = find.textContaining('ligne ${item.rowNumber}');
        await tester.ensureVisible(line);
        await tester.pumpAndSettle();
        final label = tester
            .getSemantics(options.at(index))
            .getSemanticsData()
            .label;
        expect(label, contains(item.energyCode));
        expect(label, contains('CNIT TYPEEXCLU'));
        expect(label, contains('ligne ${item.rowNumber}'));
      }
      await tap(find.textContaining('ligne 2'));
      expect(session.current.candidate, same(cars.last));
      expect(find.textContaining('Énergie GP/ES'), findsOneWidget);
      expect(find.textContaining('ligne 1'), findsNothing);
      expect(find.textContaining('Version à confirmer'), findsOneWidget);
      final summary = read(session.current.summary(today));
      expect(summary, contains('GP/ES'));
      for (final hidden in ['TYPEEXCLU', 'VARIANTEEXCLUE', 'ligne 2']) {
        expect(summary, isNot(contains(hidden)));
      }

      await tap(find.text('Changer de fiche'));
      await tester.binding.setSurfaceSize(size.flipped);
      await tester.pumpAndSettle();
      await tap(find.text('Annuler'));
      expect(session.current.candidate, same(cars.last));
      await tap(find.text('Changer de fiche'));
      await tap(find.textContaining('ligne 1').last);
      expect(session.current.candidate, same(cars.first));
      await tester.binding.setSurfaceSize(size);
      await tester.pumpAndSettle();
      await tap(find.text('Voiture B'));
      expect(session.current.candidate, isNull);
      expect(find.textContaining('TYPEEXCLU'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('320 px · le rappel reste visible après une longue chronologie', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final file = PurchaseFile('A')..model = 'NE PAS AFFICHER';
    for (var year = 1990; year < 2026; year++) {
      file.services.add(
        ServiceRecord(
          source: ServiceSource.book,
          date: '01/01/$year',
          confirmed: true,
        ),
      );
    }
    await tester.pumpWidget(
      MaterialApp(home: SummaryPage(file.summary(today))),
    );
    expect(find.text('Aucune fiche associée'), findsOneWidget);
    expect(find.text(PurchaseSummary.warning).hitTestable(), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Calculs du compteur'), 380);
    await tester.pumpAndSettle();
    expect(find.text(PurchaseSummary.warning).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('La synthèse conserve les questions de la visite sans reprendre le texte de l’annonce', () {
    final file = PurchaseFile('A')..model = 'TEXTEPRIVE';
    for (final seller in [true, false]) {
      file.fromSeller = seller;
      for (final input in [
        '144000',
        '144 000',
        '144\u00a0000',
        '144\u202f000',
        '0',
      ]) {
        file.mileage = input;
        final data = file.timeline();
        final report = MileageReport(data);
        final visit = Checklist(data, report).groups[Category.request]!;
        final summary = file.summary(today);
        final questions = summary.sections.singleWhere(
          (s) => s.heading == Category.request.label,
        );
        expect(
          questions.lines.map((e) => (e.title, e.detail)),
          visit.map((e) => (e.reason, e.action)),
        );
        final text = read(summary);
        final source = seller ? 'Vendeur' : 'Annonce';
        final km = input == '0' ? '0' : '144 000';
        expect(text, contains('Date inconnue · $source · $km km'));
        expect(text, contains('$km km annoncés · hors calcul'));
        expect(text, contains('${visit.length} demandes'));
        expect(text, isNot(contains('TEXTEPRIVE')));
        expect(report.changes, isEmpty);
        expect(report.excluded.single.$1.confirmed, isFalse);
        expect(
          summary.sections
              .singleWhere((s) => s.heading.startsWith('Déclarations'))
              .lines,
          hasLength(1),
        );
      }
    }
    file.mileage = '';
    expect(read(file.summary(today)), isNot(contains('Date à préciser')));
  });

  test('Une saisie ambiguë ne produit ni lecture ni demande chiffrée', () {
    final file = PurchaseFile('A');
    for (final input in [
      '-42000',
      '+123',
      '12 34',
      '144000,5',
      '144.000',
      '12450000',
      '0xFF',
      '132000 km',
    ]) {
      file.mileage = input;
      expect(file.timeline().events, isEmpty, reason: input);
      final text = read(file.summary(today));
      expect(text, isNot(contains(input)));
      expect(text, isNot(contains('km annoncés')));
    }
  });
}
