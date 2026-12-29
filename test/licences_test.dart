import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/car.dart';
import 'package:opencarhistory/licences.dart';
import 'package:opencarhistory/public_link.dart';

import 'car_test.dart' show openCatalog, sample;

const entry = 'Licence et code source';

/// Synthetic notices. The test binding registers none of the real ones.
void useNotices([Stream<LicenseEntry> Function()? notices]) {
  LicenseRegistry.reset();
  addTearDown(LicenseRegistry.reset);
  LicenseRegistry.addLicense(
    notices ??
        () => Stream.fromIterable(const [
          LicenseEntryWithLineBreaks(['opencarhistory'], 'Texte AGPL fictif'),
          LicenseEntryWithLineBreaks(['zeta', 'Alpha'], 'Mention commune'),
          LicenseEntryWithLineBreaks(['zeta'], 'Seconde mention'),
        ]),
  );
}

Future<void> small(WidgetTester tester, [Size size = const Size(320, 640)]) {
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  return tester.binding.setSurfaceSize(size);
}

Future<void> tap(WidgetTester tester, String label) async {
  final item = find.text(label);
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();
  expect(item.hitTestable(), findsOneWidget);
  await tester.tap(item);
  await tester.pumpAndSettle();
}

/// Moves the focus with Tab only, as a keyboard user would.
Future<void> focus(WidgetTester tester, String label) async {
  bool focused() {
    final target = find.text(label).evaluate().firstOrNull;
    return target != null && Focus.maybeOf(target)?.hasPrimaryFocus == true;
  }

  for (var i = 0; i < 30 && !focused(); i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
  }
  expect(focused(), isTrue, reason: 'Tab does not reach $label');
  expect(find.text(label).hitTestable(), findsOneWidget);
}

Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('320 px et 200 % · licence, garantie et données depuis '
      'l’accueil', (tester) async {
    await small(tester);
    useNotices();
    await openCatalog(tester, [sample]);
    await tester.scrollUntilVisible(
      find.text(entry),
      150,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tap(tester, entry);
    expect(find.textContaining('AGPL-3.0-only'), findsOneWidget);
    expect(find.textContaining('sans aucune garantie'), findsOneWidget);
    expect(
      find.textContaining('sous Licence Ouverte. Ces données'),
      findsOneWidget,
    );
    expect(find.textContaining('DGCCRF, RappelConso V2'), findsOneWidget);
    expect(find.textContaining('pas couvertes par l’AGPL'), findsOneWidget);
    for (final text in [march2015.label, march2014.label, 'bruit d’arrondi']) {
      expect(find.textContaining(text), findsOneWidget);
    }
    await tester.binding.setSurfaceSize(const Size(640, 320));
    await tester.pumpAndSettle();
    await tap(tester, 'Voir les mentions');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(entry), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('L’entrée reste disponible si le catalogue ne charge pas', (
    tester,
  ) async {
    await openCatalog(tester, [
      ['incomplet'],
    ]);
    await tap(tester, entry);
    expect(find.textContaining('AGPL-3.0-only'), findsOneWidget);
  });

  testWidgets('320 px et 200 % · avertir avant d’ouvrir le dépôt, sans donnée '
      'dans le lien', (tester) async {
    await small(tester);
    final calls = <String>[];
    await tester.pumpWidget(MaterialApp(home: AboutPage(open: calls.add)));
    await tap(tester, 'Code source sur GitHub');
    expect(find.text('Ouvrir un site externe ?'), findsOneWidget);
    await tap(tester, 'Annuler');
    expect(calls, isEmpty);
    await tap(tester, 'Code source sur GitHub');
    await tap(tester, 'Ouvrir le site');
    expect(calls, ['https://github.com/OpenCarHistory/app']);
    await tap(tester, 'Notice ADEME');
    await tap(tester, 'Ouvrir le site');
    expect(calls.last, PublicPage.ademe.url);
    await tap(tester, 'RappelConso');
    await tap(tester, 'Ouvrir le site');
    expect(calls.last, PublicPage.rappelConso.url);
    for (final url in calls.map(Uri.parse)) {
      expect((url.hasQuery, url.hasFragment), (false, false));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('320 px et 200 % · séparer la licence du projet et les mentions '
      'des composants', (tester) async {
    await small(tester);
    useNotices();
    await tester.pumpWidget(const MaterialApp(home: AboutPage()));
    await tap(tester, 'Lire la licence');
    expect(find.text('Texte AGPL fictif'), findsOneWidget);
    expect(find.text('Mention commune'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tap(tester, 'Voir les mentions');
    expect(find.text('opencarhistory'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Alpha')).dy,
      lessThan(tester.getTopLeft(find.text('zeta')).dy),
    );
    await tap(tester, 'zeta');
    expect(find.text('Mention commune'), findsOneWidget);
    expect(find.text('Seconde mention'), findsOneWidget);
    expect(find.text('Texte AGPL fictif'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mentions indisponibles · message annoncé puis nouvel essai', (
    tester,
  ) async {
    await small(tester);
    var attempts = 0;
    // Flutter's own loader never closes its stream when the file is missing.
    useNotices(
      () => attempts++ == 0
          ? StreamController<LicenseEntry>().stream
          : Stream.value(
              const LicenseEntryWithLineBreaks(['Alpha'], 'Mention'),
            ),
    );
    await tester.pumpWidget(const MaterialApp(home: NoticesPage()));
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    final error = find.textContaining('Mentions indisponibles');
    expect(
      tester
          .getSemantics(error)
          .getSemanticsData()
          .flagsCollection
          .isLiveRegion,
      isTrue,
    );
    await tap(tester, 'Réessayer');
    expect(error, findsNothing);
    expect(find.text('Alpha'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Licence du projet absente du build · ne pas afficher une page '
      'vide', (tester) async {
    useNotices(() => const Stream.empty());
    await tester.pumpWidget(
      const MaterialApp(home: NoticesPage(project: true)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Mentions indisponibles'), findsOneWidget);
  });

  testWidgets(
    '320 px et 200 % · parcours au clavier et noms accessibles',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await small(tester);
      useNotices(
        () => Stream.value(
          LicenseEntryWithLineBreaks(const [
            'Alpha',
          ], List.generate(80, (i) => 'Paragraphe $i').join('\n\n')),
        ),
      );
      await tester.pumpWidget(const MaterialApp(home: AboutPage()));
      await focus(tester, 'Lire la licence');
      await focus(tester, 'Code source sur GitHub');
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Ouvrir un site externe ?'), findsOneWidget);
      await press(tester, LogicalKeyboardKey.escape);
      expect(find.text('Ouvrir un site externe ?'), findsNothing);
      await focus(tester, 'Notice ADEME');
      await focus(tester, 'RappelConso');
      await focus(tester, 'Voir les mentions');
      for (final label in [
        'Code source sur GitHub',
        'Notice ADEME',
        'Voir les mentions',
      ]) {
        final node = tester.getSemantics(find.text(label)).getSemanticsData();
        expect(node.label, label);
        expect(node.flagsCollection.isButton, isTrue);
      }
      await press(tester, LogicalKeyboardKey.enter);
      await focus(tester, 'Alpha');
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Paragraphe 0'), findsOneWidget);
      // Nothing to focus in the text itself: the keys must still scroll it.
      await press(tester, LogicalKeyboardKey.pageDown);
      await press(tester, LogicalKeyboardKey.pageDown);
      expect(find.text('Paragraphe 0'), findsNothing);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
    // Desktop lists do not take the keyboard scroll by default.
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.linux,
    }),
  );
}
