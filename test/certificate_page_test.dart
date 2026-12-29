import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/certificate.dart';
import 'package:opencarhistory/registration_guide.dart';

import 'car_test.dart' show openCatalog, sample;

final petrol = [...sample]
  ..[1] = 'CLIO'
  ..[2] = 'XYZ'
  ..[3] = 'ES'
  ..[4] = '66'
  ..[10] = 'VarianteY';
final unknownPower = [...sample]
  ..[2] = 'PQR'
  ..[4] = '';

void main() {
  Finder field(CertificateField field) =>
      find.byType(TextFormField).at(field.index);

  Future<void> tap(WidgetTester tester, String label) async {
    final target = find.text(label);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  /// Opens the form the way a buyer who only has a plate would.
  Future<void> openForm(
    WidgetTester tester,
    List<Object> rows, {
    List<Object>? earlier,
  }) async {
    await openCatalog(tester, rows, earlier: earlier);
    await tester.enterText(find.byType(TextField), 'SS-000-SS');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Remplir les cases'),
      80,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tap(tester, 'Remplir les cases');
    expect(find.text('Carte grise'), findsOneWidget);
  }

  Future<void> search(
    WidgetTester tester,
    Map<CertificateField, String> typed,
  ) async {
    for (final MapEntry(:key, :value) in typed.entries) {
      await tester.enterText(field(key), value);
      // Let the page scroll to the field before the next step scrolls it.
      await tester.pumpAndSettle();
    }
    await tap(tester, 'Chercher les versions');
  }

  testWidgets('The form asks for the six fields and nothing personal', (
    tester,
  ) async {
    await openForm(tester, [sample]);
    expect(find.byType(TextFormField), findsNWidgets(6));
    for (final entry in CertificateField.values) {
      final label = '${entry.code} · ${entry.label}';
      expect(find.text(label), findsOneWidget);
      final data = tester.getSemantics(field(entry)).getSemanticsData();
      expect(data.label, contains(label));
      expect(data.flagsCollection.isTextField, isTrue);
    }
    expect(find.textContaining('ni VIN, ni plaque'), findsOneWidget);
    for (final input in tester.widgetList<TextField>(find.byType(TextField))) {
      expect(input.autofillHints, isNull);
      expect(input.enableSuggestions, isFalse);
      expect(input.autocorrect, isFalse);
      expect(input.enableIMEPersonalizedLearning, isFalse);
    }
  });

  testWidgets('An empty form, a wrong power and a plate are explained', (
    tester,
  ) async {
    await openForm(tester, [sample]);
    await search(tester, {});
    expect(find.text('Remplis au moins une case.'), findsOneWidget);
    await search(tester, {
      CertificateField.power: '81 kW',
      CertificateField.cnit: 'SS-000-SS',
    });
    expect(find.text('Nombre positif ou nul attendu'), findsOneWidget);
    expect(
      find.textContaining('Une plaque ne permet pas de retrouver une version'),
      findsOneWidget,
    );
    expect(find.text('Versions possibles'), findsNothing);
    await tap(tester, 'Effacer les cases');
    expect(find.text('SS-000-SS'), findsNothing);
    expect(find.text('Nombre positif ou nul attendu'), findsNothing);
  });

  testWidgets('Results say what agrees, is missing, and what to ask next', (
    tester,
  ) async {
    await openForm(tester, [unknownPower, petrol, sample]);
    await search(tester, {
      CertificateField.make: 'Renault',
      CertificateField.name: 'Mégane',
      CertificateField.power: '81',
    });
    expect(find.text('2 fiches possibles'), findsOneWidget);
    expect(find.text('Version à confirmer'), findsOneWidget);
    expect(find.textContaining('CLIO'), findsNothing);
    expect(find.textContaining('Correspond · D.1, D.3, P.2'), findsOneWidget);
    expect(
      find.textContaining('Correspond · D.1, D.3\nAbsent du catalogue · P.2'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Demande maintenant la case D.2.1 · Code'),
      findsOneWidget,
    );
    expect(find.text('Recherche dans ADEME · Mars 2015.'), findsOneWidget);
    for (final tile in tester.widgetList<CheckboxListTile>(
      find.byType(CheckboxListTile),
    )) {
      expect(tile.value, isFalse);
    }
  });

  testWidgets('An unknown fuel code is explained and rules nothing out', (
    tester,
  ) async {
    await openForm(tester, [sample, petrol]);
    await search(tester, {
      CertificateField.cnit: 'ABC',
      CertificateField.fuel: 'ZZ',
    });
    expect(find.textContaining('n’est pas reconnu'), findsOneWidget);
    expect(find.text('1 fiche possible'), findsOneWidget);
    expect(find.textContaining('Code non comparé · P.3'), findsOneWidget);
  });

  testWidgets('A single version is still to be confirmed and never ticked', (
    tester,
  ) async {
    await openForm(tester, [sample, petrol]);
    await search(tester, {CertificateField.cnit: 'abc'});
    expect(find.text('1 fiche possible'), findsOneWidget);
    expect(find.text('Version à confirmer'), findsOneWidget);
    expect(find.text('Voir la fiche'), findsNothing);
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isFalse,
    );
  });

  testWidgets('Contradictory fields name the conflict and keep the versions', (
    tester,
  ) async {
    await openForm(tester, [sample, petrol]);
    await search(tester, {
      CertificateField.cnit: 'ABC',
      CertificateField.power: '66',
    });
    expect(
      find.textContaining('Relis D.2.1 et P.2 sur la carte grise'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Diffère du catalogue · P.2 (81 kW)'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Diffère du catalogue · D.2.1 (XYZ)'),
      findsOneWidget,
    );
  });

  testWidgets('No match names both editions and leads on without a record', (
    tester,
  ) async {
    await openForm(tester, [sample], earlier: [petrol]);
    await search(tester, {CertificateField.cnit: 'INTROUVABLE'});
    expect(find.text('Aucune version trouvée'), findsOneWidget);
    expect(
      find.text('Recherche dans ADEME · Mars 2015 et ADEME · Mars 2014.'),
      findsOneWidget,
    );
    // The value typed is not repeated on the results.
    expect(find.textContaining('INTROUVABLE'), findsNothing);
    await tap(tester, 'Continuer sans fiche');
    expect(find.text('Relire la synthèse'), findsOneWidget);
  });

  testWidgets('A ticked version is the one ticked in the catalogue', (
    tester,
  ) async {
    await openForm(tester, [sample, petrol]);
    await search(tester, {CertificateField.make: 'RENAULT'});
    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.pumpAndSettle();
    await tap(tester, 'Voir la fiche');
    expect(find.text('Fiche technique'), findsOneWidget);
    // The form is already open underneath, so its guide does not offer it.
    await tap(tester, 'Carte grise ou plaque seule ?');
    expect(find.text('Chercher avec ces cases'), findsNothing);
    await tap(tester, 'Fermer le guide');
    await tap(tester, 'Fermer');
    await tap(tester, 'Modifier les cases');
    expect(find.text('RENAULT'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Voir la fiche'), findsOneWidget);

    // Closing the form forgets what was typed.
    await tap(tester, 'Remplir les cases');
    expect(find.text('RENAULT'), findsNothing);
  });

  testWidgets('The guide opens the form, also from a record', (tester) async {
    await openCatalog(tester, [sample]);
    await tap(tester, 'Carte grise ou plaque seule ?');
    await tap(tester, 'Chercher avec ces cases');
    expect(find.byType(TextFormField), findsNWidgets(6));
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'ABC');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tap(tester, 'Voir la fiche');
    await tap(tester, 'Carte grise ou plaque seule ?');
    await tap(tester, 'Chercher avec ces cases');
    expect(find.byType(TextFormField), findsNWidgets(6));
    // The record was closed, not left open below the form.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Fiche technique'), findsNothing);
    expect(find.byType(RegistrationGuideButton), findsNothing);
    expect(find.text('Voir la fiche'), findsOneWidget);
  });

  testWidgets('320 px and 200% text · readable, announced, keyboard only', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openForm(tester, [sample, petrol]);
    for (final entry in CertificateField.values) {
      final label = find.text('${entry.code} · ${entry.label}');
      await tester.ensureVisible(label);
      await tester.pumpAndSettle();
      final box = tester.getRect(label);
      expect(box.left, greaterThanOrEqualTo(0));
      expect(box.right, lessThanOrEqualTo(320));
    }

    // From the first field, Tab goes through the six fields to the button.
    await tester.enterText(field(CertificateField.make), 'PEUGEOT');
    await tester.pumpAndSettle();
    await tester.enterText(field(CertificateField.cnit), 'ABC');
    await tester.pumpAndSettle();
    for (var i = CertificateField.cnit.index; i < 6; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    final summary = find.textContaining('Relis D.1 sur la carte grise');
    expect(summary, findsOneWidget);
    expect(
      tester
          .getSemantics(summary)
          .getSemanticsData()
          .flagsCollection
          .isLiveRegion,
      isTrue,
    );
    final note = find.textContaining('Diffère du catalogue · D.1 (RENAULT)');
    await tester.scrollUntilVisible(
      note,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.getRect(note).right, lessThanOrEqualTo(320));
    expect(
      tester.getSemantics(find.byType(CheckboxListTile).first).label,
      contains('Diffère du catalogue · D.1 (RENAULT)'),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(tester.takeException(), isNull);
  });
}
