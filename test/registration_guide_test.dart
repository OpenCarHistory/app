import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/car.dart';
import 'package:opencarhistory/certificate.dart';
import 'package:opencarhistory/main.dart';
import 'package:opencarhistory/registration_guide.dart';

import 'car_test.dart' show openCatalog, readCar, sample;

void main() {
  test('La question demande seulement une différence exploitable', () {
    final car = readCar(sample);
    String question(int index, String value) =>
        versionQuestion(car, readCar([...sample]..[index] = value));

    expect(question(2, 'XYZ'), contains('D.2.1'));
    expect(question(10, 'VarianteY'), contains('case D.2.'));
    expect(question(4, '110'), contains('en kW, case P.2'));
    expect(question(3, 'ES'), contains('case P.3'));
    for (final (field, value) in [
      (2, 'A BC'),
      (10, ''),
      (4, '81,00'),
      (4, ''),
      (3, ''),
    ]) {
      expect(question(field, value), contains('ne permettent pas de trancher'));
    }
  });

  test('Les 61 paires du catalogue conservent leurs deux hypothèses', () {
    final groups = <String, List<Car>>{};
    for (final car in march2015.decode(
      File(march2015.asset).readAsStringSync(),
    )) {
      (groups[car.cnit] ??= []).add(car);
    }
    final pairs = groups.values.where((rows) => rows.length > 1);
    expect(pairs, hasLength(61));
    final questions = <String>[];
    for (final pair in pairs) {
      expect(pair, hasLength(2));
      final hint = versionQuestion(pair.first, pair.last);
      expect(hint, versionQuestion(pair.last, pair.first));
      questions.add(hint);
    }
    expect(
      questions.where((q) => q.contains('ordre différent')),
      hasLength(57),
    );
    expect(questions.where((q) => q.contains('en kW')), hasLength(18));
    expect(questions.where((q) => q.contains('présentation')), hasLength(3));
    expect(
      questions.where((q) => q.contains('Relis les caractères')),
      hasLength(1),
    );
  });

  testWidgets(
    '320 px · plaque seule, schéma lisible à 200 % et retour à la recherche',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await openCatalog(tester, [sample]);
      await tester.enterText(find.byType(TextField), 'sans résultat');
      await tester.pumpAndSettle();
      final button = find.byType(RegistrationGuideButton);
      await tester.scrollUntilVisible(
        button,
        120,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(find.textContaining('Ne la saisis pas'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(TextField),
        ),
        findsNothing,
      );
      expect(CertificateField.values.map((field) => field.code), [
        'D.1',
        'D.2',
        'D.2.1',
        'D.3',
        'P.2',
        'P.3',
      ]);
      for (final field in CertificateField.values) {
        final legend = find.text('${field.code} · ${field.label}');
        await tester.ensureVisible(legend);
        await tester.pumpAndSettle();
        final box = tester.getRect(legend);
        expect(box.left, greaterThanOrEqualTo(0));
        expect(box.right, lessThanOrEqualTo(320));
        // Code, meaning and example are announced together.
        expect(
          tester.getSemantics(legend).label,
          [
            '${field.code} · ${field.label}',
            field.example,
            if (field.code == 'D.2.1') 'À demander en premier',
          ].join('\n'),
        );
      }
      final close = find.text('Fermer le guide');
      await tester.ensureVisible(close);
      await tester.pumpAndSettle();
      expect(close.hitTestable(), findsOneWidget);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      await tester.pumpAndSettle();
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(find.text('sans résultat'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Une fiche isolée ne confirme pas la version', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: TechnicalSheet([readCar(sample)]))),
    );
    expect(find.text('Version à confirmer'), findsOneWidget);
    expect(find.byType(RegistrationGuideButton), findsOneWidget);
    expect(find.textContaining('Les CNIT diffèrent'), findsNothing);
  });

  testWidgets('Le guide du comparatif garde les deux fiches et leur ordre', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TechnicalSheet([
            readCar(sample),
            readCar([...sample]..[2] = 'XYZ'),
          ]),
        ),
      ),
    );
    expect(find.text('Version à confirmer'), findsOneWidget);
    expect(find.textContaining('Les CNIT diffèrent'), findsOneWidget);
    await tester.tap(find.text('Inverser les colonnes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(RegistrationGuideButton));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Fermer le guide'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fermer le guide'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('XYZ')).dx,
      lessThan(tester.getTopLeft(find.text('ABC')).dx),
    );
  });
}
