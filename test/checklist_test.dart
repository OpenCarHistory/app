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
