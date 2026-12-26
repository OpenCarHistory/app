import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/checklist.dart';
import 'package:opencarhistory/inspection.dart';
import 'package:opencarhistory/mileage.dart';
import 'package:opencarhistory/purchase.dart';
import 'package:opencarhistory/timeline.dart';

void main() {
  late PurchaseFile file;
  setUp(() => file = PurchaseFile('Voiture A')..mileage = '144 000');

  String summary() => [
    for (final section in file.summary(DateTime.utc(2025, 1, 10)).sections)
      for (final line in section.lines) '${line.title} ${line.detail}',
  ].join('\n');

  test(
    'La date classe la déclaration sans en faire une preuve de kilométrage',
    () {
      final day = DateTime.utc(2024, 4, 5);
      file.inspections.entries.addAll([
        Inspection(
          source: InspectionSource.report,
          day: DateTime.utc(2024, 3, 1),
          reading: 147200,
          unit: ReadingUnit.km,
        ),
        Inspection(
          source: InspectionSource.report,
          day: day,
          reading: 143800,
          unit: ReadingUnit.km,
        ),
      ]);
      for (final seller in [false, true]) {
        file
          ..fromSeller = seller
          ..declarationDate = ' 05/04/2024 '
          ..model = 'EXEMPLEPRIVE';
        final t = file.timeline();
        expect(t.byDay[day], hasLength(2));
        expect(t.undated, isEmpty);
        final report = MileageReport(t);
        expect(report.conflicts, isEmpty);
        expect(report.changes.single.difference, -3400);
        expect(report.excluded.single.$1.announced, isTrue);
        expect(report.excluded.single.$1.confirmed, isFalse);
        final source = seller ? 'Vendeur' : 'Annonce';
        final question = Checklist(t, report).groups[Category.request]!
            .singleWhere((q) => q.reason.contains('144 000'));
        expect(question.reason, contains('05/04/2024 · $source · 144 000 km'));
        expect(question.action, contains('kilométrage annoncé'));
        final text = summary();
        expect(text, contains(question.reason));
        expect(text, contains(question.action));
        expect(text, contains('144 000 km annoncés · hors calcul'));
        expect(text, isNot(contains('EXEMPLEPRIVE')));
        expect(text, contains('−3 400 km'));
        expect(text, contains('partager le rapport HistoVec'));
      }
    },
  );

  test('Mois, année et date inconnue ne créent pas de jour artificiel', () {
    for (final value in ['04/2024', '2024', '']) {
      file.declarationDate = value;
      final t = file.timeline();
      expect(t.days, isEmpty);
      expect(t.undated.single.date, value);
      expect(
        summary(),
        contains(
          'Date à préciser · ${value.isEmpty ? "Date inconnue" : value} · Annonce',
        ),
      );
    }
  });

  test('Date invalide ou future ignorée dans les questions et le rapport', () {
    for (final value in [
      'DATEPRIVEE',
      '31/02/2024',
      '13/2024',
      '9999',
      '05/04/2024 texte',
    ]) {
      file.declarationDate = value;
      expect(file.timeline().undated.single.date, isEmpty);
      expect(summary(), isNot(contains(value)));
      expect(summary(), contains('Date inconnue · Annonce · 144 000 km'));
    }
    file
      ..declarationDate = '05/04/2024'
      ..mileage = '';
    expect(file.timeline().events, isEmpty);
    file.model = 'EXEMPLEPRIVE';
    expect(file.timeline().days.single, DateTime.utc(2024, 4, 5));
    expect(summary(), isNot(contains('05/04/2024')));
    expect(summary(), isNot(contains('EXEMPLEPRIVE')));
  });

  test('Un titre libre ne confond pas un entretien avec une déclaration', () {
    file
      ..fromSeller = true
      ..model = 'Entretien'
      ..declarationDate = '05/04/2024';
    file.services.add(
      ServiceRecord(
        source: ServiceSource.seller,
        date: '05/04/2024',
        reading: 144000,
        unit: ReadingUnit.km,
        confirmed: false,
      ),
    );
    final events = file.timeline().byDay.values.single;
    expect(events, hasLength(2));
    expect(events.first.duplicateKey, isNot(events.last.duplicateKey));
  });

  testWidgets(
    'Déclaration à 320 px et 200 %, correction et effacement par dossier',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final session = PurchaseSession();
      session.current.mileage = '144000';
      await tester.pumpWidget(
        MaterialApp(home: PurchasePage(session: session)),
      );
      final field = find.widgetWithText(TextFormField, 'Date de déclaration');
      Future<void> tap(String label) async {
        final target = find.text(label).last;
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Future<void> input(String value) async {
        await tester.ensureVisible(field);
        await tester.enterText(field, value);
        await tester.pumpAndSettle();
      }

      await input('31/02/2024');
      expect(find.textContaining('Date invalide'), findsOneWidget);
      expect(session.current.timeline().days, isEmpty);
      await input('29/02/2024');
      expect(find.textContaining('Date invalide'), findsNothing);
      expect(session.current.timeline().days.single, DateTime.utc(2024, 2, 29));
      await tap('Voiture B');
      expect(session.current.declarationDate, isEmpty);
      await input('2023');
      await tap('Voiture A');
      expect(find.text('29/02/2024'), findsOneWidget);
      await tap('Effacer ce dossier');
      await tap('Confirmer l’effacement');
      expect(session.current.declarationDate, isEmpty);
      expect(find.text('29/02/2024'), findsNothing);
      await tap('Voiture B');
      expect(find.text('2023'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
