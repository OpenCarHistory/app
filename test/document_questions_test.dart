import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/identifiers.dart';
import 'package:opencarhistory/purchase.dart';
import 'package:opencarhistory/summary.dart';

void main() {
  final today = DateTime.utc(2026, 1, 15);
  const mismatch = 'VIN · les deux saisies diffèrent';
  const unknown = 'Plaque · comparaison impossible';

  String report(PurchaseSummary summary) => [
    for (final section in summary.sections)
      for (final line in section.lines) '${line.title} ${line.detail}',
  ].join('\n');

  test('Comparer les pièces ne crée ni événement ni preuve d’identité', () {
    final file = PurchaseFile('Voiture A');
    final empty = report(file.summary(today));
    for (final type in Identifier.values) {
      file.matches[type] = MatchResult.same;
    }
    expect(file.timeline().events, isEmpty);
    expect(report(file.summary(today)), empty);
  });

  test(
    'Écart et format inconnu restent distincts, sans valeur dans le rapport',
    () {
      final file = PurchaseFile('Voiture A');
      final empty = report(file.summary(today));
      const first = 'ZZZTEST0000000000';
      const second = 'ZZZTEST0000000001';
      file.matches[Identifier.vin] = Identifier.vin.compare(first, second);
      file.matches[Identifier.plate] = Identifier.plate.compare(
        'SS-000-SS',
        '',
      );
      final snapshot = file.summary(today);
      final text = report(snapshot);
      expect(text, contains('1 écart à clarifier · 4 demandes'));
      expect(text, contains(mismatch));
      expect(text, contains(unknown));
      expect(text, contains('erreur de saisie'));
      expect(text, contains('format'));
      expect(text, isNot(contains('ZZZTEST')));
      expect(text, isNot(contains('SS-000-SS')));
      expect(text, contains('partager le rapport HistoVec'));
      expect(text, contains('fournir le dernier PV'));
      expect(file.timeline().events, isEmpty);

      file.matches[Identifier.vin] = Identifier.vin.compare(first, first);
      expect(report(file.summary(today)), isNot(contains(mismatch)));
      expect(report(file.summary(today)), contains(unknown));
      file.matches.remove(Identifier.plate);
      expect(report(file.summary(today)), empty);
      expect(report(snapshot), text);
    },
  );

  test('Deux écarts restent indépendants par type et par voiture', () {
    final session = PurchaseSession();
    final empty = report(session.current.summary(today));
    session.current.matches.addAll({
      Identifier.plate: MatchResult.different,
      Identifier.vin: MatchResult.different,
    });
    final text = report(session.current.summary(today));
    expect(text, contains('2 écarts à clarifier'));
    expect(text, contains('Plaque · les deux saisies diffèrent'));
    expect(text, contains(mismatch));
    session.active = 1;
    expect(report(session.current.summary(today)), empty);
    session.current.matches[Identifier.vin] = MatchResult.unknown;
    expect(
      report(session.current.summary(today)),
      contains('VIN · comparaison impossible'),
    );
    session.active = 0;
    session.clear(all: false);
    expect(report(session.current.summary(today)), empty);
    session.active = 1;
    expect(
      report(session.current.summary(today)),
      contains('VIN · comparaison impossible'),
    );
    session.clear(all: true);
    expect(report(session.current.summary(today)), empty);
  });

  testWidgets('320 px · relire les questions après retrait du résultat', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final session = PurchaseSession();
    session.current.matches[Identifier.vin] = MatchResult.different;
    await tester.pumpWidget(MaterialApp(home: PurchasePage(session: session)));

    Future<void> tap(String title) async {
      final item = find.text(title);
      await tester.ensureVisible(item);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    await tap('Préparer ma visite');
    await tap('Questions');
    expect(find.text('Écart à clarifier'), findsOneWidget);
    expect(find.text(mismatch), findsOneWidget);
    expect(find.textContaining('erreur de saisie'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap('Retirer le résultat · VIN');
    await tap('Préparer ma visite');
    await tap('Questions');
    expect(find.text('Écart à clarifier'), findsNothing);
    expect(find.text(mismatch), findsNothing);
    expect(find.textContaining('fournir le dernier PV'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
