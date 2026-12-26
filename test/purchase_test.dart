import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/purchase.dart';

void main() {
  test('Nouvelle session sans reprise des déclarations', () {
    final session = PurchaseSession();
    session.current.model = 'Modèle fictif';
    session.current.mileage = '80000';
    session.current.fromSeller = true;
    final other = PurchaseSession();
    expect(other.current.alias, 'Voiture A');
    expect(other.current.model, isEmpty);
    expect(other.current.mileage, isEmpty);
    expect(other.current.fromSeller, isFalse);
  });

  testWidgets('Deux dossiers indépendants à 360 px, annulation et effacement', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final session = PurchaseSession();
    await tester.pumpWidget(MaterialApp(home: PurchasePage(session: session)));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    Future<void> tap(String label) async {
      final item = find.text(label).last;
      await tester.ensureVisible(item);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    Future<void> fill(String name, String mileage) async {
      await tester.enterText(fields.first, name);
      await tester.enterText(fields.last, mileage);
      await tester.pumpAndSettle();
    }

    void check(String model, String mileage) {
      final inputs = tester.widgetList<EditableText>(find.byType(EditableText));
      expect(inputs.map((e) => e.controller.text), [model, '', mileage]);
      expect(session.current.model, model);
      expect(session.current.mileage, mileage);
    }

    expect(find.textContaining('Recharger la page'), findsOneWidget);
    await tap('Annonce');
    await tap('Vendeur');
    await fill('Fictive A', '12345');
    await tap('Voiture B');
    check('', '');
    expect(session.current.fromSeller, isFalse);
    await fill('Fictive B', '96000');
    await tap('Voiture A');
    check('Fictive A', '12345');
    expect(session.current.fromSeller, isTrue);
    await tap('Effacer ce dossier');
    await tap('Annuler');
    check('Fictive A', '12345');
    await tap('Effacer ce dossier');
    await tap('Confirmer l’effacement');
    check('', '');
    expect(session.current.fromSeller, isFalse);
    expect(find.text('Annonce'), findsOneWidget);
    await fill('Autre version', '50000');
    await tap('Voiture B');
    check('Fictive B', '96000');
    await tap('Effacer les deux dossiers');
    await tap('Annuler');
    check('Fictive B', '96000');
    await tap('Effacer les deux dossiers');
    await tap('Confirmer l’effacement');
    expect(session.active, 0);
    check('', '');
    await tap('Voiture B');
    check('', '');
  });

  testWidgets(
    'Un collage invalide reste à corriger sans changer le kilométrage',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final session = PurchaseSession();
      await tester.pumpWidget(
        MaterialApp(home: PurchasePage(session: session)),
      );
      final field = find.byType(TextFormField).last;
      Future<void> input(String text) async {
        await tester.ensureVisible(field);
        await tester.enterText(field, text);
        await tester.pumpAndSettle();
        expect(session.current.mileage, text);
      }

      for (final raw in ['144 000,5', '12500000', '-300', '12 34']) {
        await input(raw);
        expect(find.textContaining('1 à 7 chiffres'), findsOneWidget);
        expect(session.current.timeline().events, isEmpty);
      }
      await input('144 000');
      expect(find.textContaining('1 à 7 chiffres'), findsNothing);
      expect(session.current.timeline().events.single.reading, 144000);
      await input('');
      expect(find.textContaining('1 à 7 chiffres'), findsNothing);
      expect(session.current.timeline().events, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
}
