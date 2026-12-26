import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/checklist.dart';
import 'package:opencarhistory/history.dart';
import 'package:opencarhistory/mileage.dart';
import 'package:opencarhistory/purchase.dart';
import 'package:opencarhistory/timeline_ui.dart';

void main() {
  final seen = DateTime.utc(2024, 4, 8);
  final event = DateTime.utc(2024, 4, 5);
  const review = 'Transcription à vérifier';
  const repair = 'justificatifs de réparation';
  final report = HistoryFact(
    kind: HistoryKind.consultation,
    confirmed: true,
    day: seen,
  );
  final damage = HistoryFact(
    kind: HistoryKind.damage,
    confirmed: false,
    day: event,
    consulted: seen,
  );
  late PurchaseFile file;
  setUp(() => file = PurchaseFile('Voiture A'));

  List<Check> checks(Category category) {
    final data = file.timeline();
    return Checklist(data, MileageReport(data)).groups[category]!;
  }

  String summary() => [
    for (final section in file.summary(seen).sections)
      for (final line in section.lines) '${line.title} ${line.detail}',
  ].join('\n');

  test('Le rapport confirmé ne masque pas un sinistre à relire', () {
    for (final order in [
      [report, damage],
      [damage, report],
    ]) {
      file.history
        ..clear()
        ..addAll(order);
      final requests = checks(Category.request);
      final pending = requests.singleWhere((c) => c.reason.contains(review));
      expect(pending.reason, contains(damage.title));
      expect(pending.reason, contains('Date de l’événement · 05/04/2024'));
      expect(pending.reason, contains('Consultation · 08/04/2024'));
      expect(
        requests.any((c) => c.action.contains('partager le rapport')),
        isFalse,
      );
      expect(checks(Category.documented).single.reason, contains(report.title));
      expect(checks(Category.conflict), isEmpty);
      final text = summary();
      expect(text, contains(pending.reason));
      expect(text, contains(pending.action));
      expect(text, isNot(contains(repair)));
      expect(text, contains('Relevés documentés · 1'));
    }
  });

  test(
    'Une relecture par mention en attente et une seule demande du rapport',
    () {
      for (final kind in HistoryKind.values) {
        file.history.add(
          HistoryFact(kind: kind, confirmed: false, consulted: seen),
        );
      }
      final requests = checks(Category.request);
      final pending = requests.where((c) => c.reason.contains(review));
      expect(pending, hasLength(HistoryKind.values.length));
      for (final fact in file.history) {
        final reason = pending
            .singleWhere((c) => c.reason.contains(fact.title))
            .reason;
        expect(reason, contains('${fact.kind.dateLabel} · inconnue'));
        expect(reason, contains('Consultation · 08/04/2024'));
      }
      expect(
        requests.where((c) => c.action.contains('partager le rapport')),
        hasLength(1),
      );
      expect(checks(Category.documented), isEmpty);
      expect(checks(Category.conflict), isEmpty);
      expect(file.timeline().days, isEmpty);
    },
  );

  test('Confirmation, correction puis retrait ne modifient pas les autres demandes', () {
    file.history.addAll([
      report,
      damage,
      const HistoryFact(kind: HistoryKind.transfer, confirmed: false),
    ]);
    expect(review.allMatches(summary()), hasLength(2));
    file.history[1] = HistoryFact(
      kind: HistoryKind.damage,
      day: event,
      consulted: seen,
      confirmed: true,
    );
    final confirmed = summary();
    expect(review.allMatches(confirmed), hasLength(1));
    expect(repair.allMatches(confirmed), hasLength(1));
    expect(checks(Category.documented), hasLength(2));
    file.history[1] = damage;
    expect(summary(), isNot(contains(repair)));
    file.history.removeAt(1);
    expect(summary(), isNot(contains(damage.title)));
    expect(summary(), contains(HistoryKind.transfer.label));
    expect(summary(), contains('fournir le dernier PV'));
    file.history.remove(report);
    expect(summary(), contains('partager le rapport'));
    file.history.clear();
    expect(summary(), isNot(contains(review)));
    expect(summary(), contains('HistoVec · aucun relevé'));
  });

  testWidgets('À 320 px, les questions distinguent le sinistre à relire', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    file.history.addAll([report, damage]);
    await tester.pumpWidget(
      MaterialApp(
        home: VisitPage(alias: file.alias, read: file.timeline),
      ),
    );
    await tester.tap(find.text('Questions'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('$review · HistoVec · ${damage.title}'),
      findsOneWidget,
    );
    expect(find.textContaining(repair), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
