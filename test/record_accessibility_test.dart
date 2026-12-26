import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/history.dart';
import 'package:opencarhistory/history_ui.dart';
import 'package:opencarhistory/inspection.dart';
import 'package:opencarhistory/inspection_ui.dart';
import 'package:opencarhistory/service_form.dart';
import 'package:opencarhistory/timeline.dart';

Future<void> open(WidgetTester tester, double width, Widget child) async {
  final size = Size(width, width * 2);
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(tester.view.resetViewInsets);
  await tester.pumpWidget(MaterialApp(home: child));
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String text) async {
  await tester.pumpAndSettle();
  final target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget, reason: text);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void readable(WidgetTester tester, String text) {
  final label = find.text(text);
  expect(label, findsOneWidget);
  final paragraph = tester.renderObject<RenderParagraph>(label);
  expect(paragraph.didExceedMaxLines, isFalse, reason: text);
  expect(
    paragraph.size.height + 0.1,
    greaterThanOrEqualTo(paragraph.getMaxIntrinsicHeight(paragraph.size.width)),
    reason: text,
  );
}

void visibleError(WidgetTester tester, String message) {
  readable(tester, message);
  final rect = tester.getRect(find.text(message));
  final area = tester.getRect(find.byType(SingleChildScrollView).last);
  expect(rect.top, greaterThanOrEqualTo(area.top), reason: message);
  expect(rect.bottom, lessThanOrEqualTo(area.bottom), reason: message);
}

void main() {
  for (final width in [320.0, 360.0, 390.0]) {
    testWidgets('Entretien à 200 % sur $width px, correction après rotation', (
      tester,
    ) async {
      final item = ServiceRecord(
        source: ServiceSource.book,
        date: '03/2024',
        confirmed: false,
      );
      ServiceRecord? saved;
      await open(
        tester,
        width,
        Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () async {
                saved = await Navigator.of(context).push<ServiceRecord>(
                  MaterialPageRoute(builder: (_) => ServiceForm(item)),
                );
              },
              child: const Text('Modifier'),
            ),
          ),
        ),
      );
      await tap(tester, 'Modifier');
      readable(tester, ServiceSource.book.label);
      readable(tester, ReadingUnit.unknown.label);
      readable(tester, 'JJ/MM/AAAA, MM/AAAA ou AAAA');
      final dates = find.byType(TextFormField);
      await tester.enterText(dates.at(1), '01/01/2024');
      await tap(tester, 'Enregistrer le relevé');
      visibleError(tester, 'Consultation antérieure au fait');
      tester.view.physicalSize =
          Size(2 * width, width) * tester.view.devicePixelRatio;
      tester.view.viewInsets = FakeViewPadding(
        bottom: 150 * tester.view.devicePixelRatio,
      );
      await tester.pumpAndSettle();
      await tester.enterText(dates.at(1), '03/04/2024');
      await tester.pumpAndSettle();
      expect(find.text('03/2024'), findsOneWidget);
      await tap(tester, 'Enregistrer le relevé');
      expect(saved?.consulted, DateTime.utc(2024, 4, 3));
      expect(saved?.source, ServiceSource.book);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Contrôle à 200 % sur $width px, résultat complet après correction',
      (tester) async {
        final log = InspectionLog()
          ..entries.add(
            const Inspection(
              source: InspectionSource.report,
              verdict: Verdict.critical,
            ),
          );
        await open(
          tester,
          width,
          Scaffold(
            body: SingleChildScrollView(child: InspectionSection(log: log)),
          ),
        );
        await tap(tester, 'Modifier');
        readable(tester, Verdict.critical.label);
        final date = find.byType(TextFormField).first;
        await tester.enterText(date, '31/02/2024');
        await tap(tester, 'Enregistrer le contrôle');
        visibleError(tester, 'Date attendue au format JJ/MM/AAAA');
        await tester.enterText(date, '29/02/2024');
        await tap(tester, 'Enregistrer le contrôle');
        expect(log.entries.single.day, DateTime.utc(2024, 2, 29));
        expect(log.entries.single.verdict, Verdict.critical);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('HistoVec à 200 % sur $width px, mention et dates lisibles', (
      tester,
    ) async {
      final facts = [
        HistoryFact(
          kind: HistoryKind.situation,
          confirmed: true,
          day: DateTime.utc(2024, 4, 5),
          situation: AdministrativeNote.clear,
        ),
      ];
      await open(tester, width, HistoryPage(facts: facts));
      await tester.scrollUntilVisible(find.text('Modifier'), 300);
      await tap(tester, 'Modifier');
      readable(tester, HistoryKind.situation.label);
      readable(tester, AdministrativeNote.clear.label);
      final consultation = find.byType(TextFormField).last;
      await tester.enterText(consultation, '03/04/2024');
      await tap(tester, 'Enregistrer le relevé');
      visibleError(
        tester,
        'Consultation antérieure au fait. Vérifie les dates.',
      );
      await tester.enterText(consultation, '08/04/2024');
      await tap(tester, 'Enregistrer le relevé');
      expect(facts.single.consulted, DateTime.utc(2024, 4, 8));
      expect(facts.single.confirmed, isFalse);
      expect(tester.takeException(), isNull);
    });
  }
}
