import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/history.dart';
import 'package:opencarhistory/identifiers.dart';
import 'package:opencarhistory/inspection.dart';
import 'package:opencarhistory/purchase.dart';
import 'package:opencarhistory/saved_format.dart';
import 'package:opencarhistory/saving.dart';
import 'package:opencarhistory/saving_ui.dart';
import 'package:opencarhistory/timeline.dart';

import 'car_test.dart' show readCar, sample;

class FakeStore implements FileStore {
  FakeStore([this.text]);
  String? text;
  bool full = false;
  int writes = 0;

  @override
  String? read() => text;

  @override
  void write(String? value) {
    if (full) throw StateError('Quota');
    writes++;
    text = value;
  }
}

/// One entry of every kind, each with its optional values.
void fill(PurchaseFile file) {
  file
    ..candidate = readCar(sample)
    ..model = 'Fictive « Été »\n2'
    ..mileage = '12 34'
    ..declarationDate = '31/02/2024'
    ..fromSeller = true;
  file.matches[Identifier.vin] = MatchResult.different;
  file.matches[Identifier.plate] = MatchResult.same;
  file.inspections.requireFavorable = true;
  file.inspections.entries.addAll([
    const Inspection(source: InspectionSource.declaration),
    Inspection(
      source: InspectionSource.report,
      day: DateTime.utc(2024, 4, 18),
      verdict: Verdict.major,
      followUp: FollowUp.required,
      reading: 123456789,
      unit: ReadingUnit.miles,
    ),
  ]);
  file.history.addAll([
    const HistoryFact(kind: HistoryKind.damage, confirmed: false),
    HistoryFact(
      kind: HistoryKind.owners,
      confirmed: true,
      day: DateTime.utc(2020, 2, 29),
      consulted: DateTime.utc(2025, 6, 15),
      owners: 0,
    ),
    const HistoryFact(
      kind: HistoryKind.situation,
      confirmed: true,
      situation: AdministrativeNote.both,
    ),
  ]);
  file.services.addAll([
    ServiceRecord(source: ServiceSource.seller, date: '', confirmed: false),
    for (final date in ['2021', '03/2022', '09/03/2023'])
      ServiceRecord(
        source: ServiceSource.invoice,
        date: date,
        confirmed: true,
        consulted: DateTime.utc(2025),
        reading: 0,
        unit: ReadingUnit.km,
        replacement: true,
        operations: {ServiceOperation.battery, ServiceOperation.oil},
      ),
  ]);
}

void main() {
  test('Every entry comes back, in its own file', () {
    final store = FakeStore();
    final first = PurchaseSession(store: store)..active = 1;
    fill(first.current);
    first.changed();

    final second = PurchaseSession(store: store);
    expect(second.saving.state, SavingState.on);
    expect(second.files.first.hasData, isFalse);
    final file = second.files.last;
    expect(file.alias, 'Voiture B');
    expect(file.model, 'Fictive « Été »\n2');
    expect(file.mileage, '12 34');
    expect(file.declarationDate, '31/02/2024');
    expect(file.fromSeller, isTrue);
    expect(file.matches, first.current.matches);
    expect(file.inspections.requireFavorable, isTrue);
    final report = file.inspections.entries.last;
    expect(report.day, DateTime.utc(2024, 4, 18));
    expect(
      (report.verdict, report.followUp),
      (Verdict.major, FollowUp.required),
    );
    expect(report.readingLabel, '123456789 miles');
    expect(file.history.map((fact) => fact.title), [
      for (final fact in first.current.history) fact.title,
    ]);
    expect(file.history.map((fact) => fact.dates), [
      for (final fact in first.current.history) fact.dates,
    ]);
    expect(file.history.map((fact) => fact.confirmed), [false, true, true]);
    expect(file.services.map((item) => item.date), [
      '', '2021', '03/2022', '09/03/2023', //
    ]);
    expect(file.services.last.title, first.current.services.last.title);
    expect(file.services.last.consulted, DateTime.utc(2025));
    expect(store.text, allOf(contains('"2023-03-09"'), contains('"2022-03"')));
    // Covers whatever the lines above do not name.
    expect(encodeFiles(second.files), store.text);
  });

  test('Only a reference to the catalogue row is saved, then linked again', () {
    final car = readCar(sample);
    final store = FakeStore();
    PurchaseSession(store: store)
      ..current.associate(car)
      ..changed();
    expect(store.text, isNot(contains(car.name)));

    final session = PurchaseSession(store: store);
    expect(session.current.candidate, isNull);
    expect(session.current.hasData, isTrue);
    session.changed();
    session.resolve(const []);
    expect(session.current.unresolved, isNotNull);
    var refreshed = 0;
    session.addListener(() => refreshed++);
    session.resolve([car]);
    expect(session.current.candidate, same(car));
    expect(session.current.unresolved, isNull);
    expect(refreshed, 1);
    session.changed();
    expect(store.writes, 1, reason: 'the same text is not written again');
  });

  test('A row with another code stays unresolved', () {
    final car = readCar(sample);
    final session = PurchaseSession();
    session.current.unresolved = (
      edition: car.edition.id,
      row: car.rowNumber,
      cnit: 'AUTRE',
    );
    session.resolve([car]);
    expect(session.current.candidate, isNull);
    expect(session.current.unresolved, isNotNull);
  });

  test('Damaged or newer text is refused', () {
    final session = PurchaseSession();
    fill(session.current);
    final valid = encodeFiles(session.files);
    Map<String, Object?> copy() => jsonDecode(valid) as Map<String, Object?>;
    Map<String, Object?> file(Map<String, Object?> root) =>
        (root['files']! as List).first as Map<String, Object?>;
    Map<String, Object?> item(Map<String, Object?> root, String list) =>
        (file(root)[list]! as List).last as Map<String, Object?>;

    final changes = <String, void Function(Map<String, Object?>)>{
      'format': (root) => root['format'] = 'other',
      'version': (root) => root['version'] = 2,
      'extra root field': (root) => root['new'] = 1,
      'one file': (root) => (root['files']! as List).removeLast(),
      'extra file field': (root) => file(root)['new'] = 1,
      'model type': (root) => file(root)['model'] = 3,
      'flag type': (root) => file(root)['fromSeller'] = 'yes',
      'car without row': (root) => (file(root)['car']! as Map).remove('row'),
      'comparison': (root) => (file(root)['matches']! as Map)['vin'] = 'x',
      'verdict': (root) => item(root, 'inspections')['verdict'] = 'x',
      'missing verdict': (root) => item(root, 'inspections').remove('verdict'),
      'day': (root) => item(root, 'inspections')['day'] = '2024-02-31',
      'negative reading': (root) => item(root, 'inspections')['reading'] = -1,
      'long reading': (root) => item(root, 'services')['reading'] = 12345678,
      'service date': (root) => item(root, 'services')['date'] = '2024-13',
      'date order': (root) => item(root, 'services')['date'] = '09-03-2023',
      'partial day': (root) => item(root, 'inspections')['day'] = '2024-04',
      'operation': (root) => item(root, 'services')['operations'] = ['x'],
      'extra entry field': (root) => item(root, 'history')['new'] = 1,
    };
    expect(decodeFiles(jsonEncode(copy())), hasLength(2));
    for (final MapEntry(key: name, value: apply) in changes.entries) {
      final root = copy();
      apply(root);
      expect(
        () => decodeFiles(jsonEncode(root)),
        throwsFormatException,
        reason: name,
      );
    }
    for (final text in [
      '',
      '[]',
      'null',
      '{',
      '{"format":"$valid"}'.substring(0, 9),
    ]) {
      expect(() => decodeFiles(text), throwsFormatException, reason: text);
    }
  });

  test('Erasing also erases the saved text', () {
    final store = FakeStore();
    final session = PurchaseSession(store: store);
    session.changed();
    expect(store.writes, 0, reason: 'nothing to save');
    session.current.model = 'Fictive A';
    session.active = 1;
    session.current.model = 'Fictive B';
    session.changed();
    session.clear(all: false);
    expect(
      store.text,
      allOf(contains('Fictive A'), isNot(contains('Fictive B'))),
    );
    session.clear(all: true);
    expect(store.text, isNull);
  });

  test('Saving turned off keeps nothing but this choice', () {
    final store = FakeStore();
    final session = PurchaseSession(store: store);
    session.current.model = 'Fictive';
    session.changed();
    expect(session.saving.wouldLose, isFalse);
    session.saving.turnOff();
    session.changed();
    expect(store.text, 'off');
    expect(session.saving.wouldLose, isTrue);

    final next = PurchaseSession(store: store);
    expect(next.saving.state, SavingState.off);
    expect(next.hasData, isFalse);
    next.clear(all: true);
    expect(store.text, 'off');
    session.saving.turnOn();
    expect(store.text, contains('Fictive'));
    expect(session.saving.wouldLose, isFalse);
  });

  test('Another tab is never overwritten without a choice', () {
    final store = FakeStore();
    final one = PurchaseSession(store: store);
    final two = PurchaseSession(store: store);
    one.current.model = 'Fictive un';
    one.changed();
    two.changed();
    expect(two.saving.state, SavingState.on, reason: 'nothing to save here');
    two.current.model = 'Fictive deux';
    two.changed();
    expect(two.saving.state, SavingState.conflict);
    expect(two.saving.wouldLose, isTrue);
    expect(store.text, contains('Fictive un'));

    two.saving.restore();
    expect(two.saving.state, SavingState.on);
    expect(two.current.model, 'Fictive un');
    two.current.model = 'Fictive deux';
    two.changed();
    one.current.model = 'Fictive trois';
    one.changed();
    expect(one.saving.state, SavingState.conflict);
    one.saving.replace();
    expect(one.saving.state, SavingState.on);
    expect(store.text, contains('Fictive trois'));

    // Erasing everything removes the other tab's text too.
    two.current.model = 'Fictive quatre';
    two.changed();
    expect(two.saving.state, SavingState.conflict);
    two.clear(all: true);
    expect(store.text, isNull);

    // Turning saving off in one tab applies to the other.
    one.saving.turnOff();
    two.current.model = 'Fictive cinq';
    two.changed();
    expect(two.saving.state, SavingState.off);
    expect(store.text, 'off');
  });

  test('Unreadable text stays intact until the user replaces it', () {
    final store = FakeStore('{"version":2}');
    final session = PurchaseSession(store: store);
    expect(session.saving.state, SavingState.unreadable);
    session.current.model = 'Fictive';
    session.changed();
    session.clear(all: false);
    expect(store.text, '{"version":2}');
    session.saving.replace();
    expect(store.text, isNull);
    expect(session.saving.state, SavingState.on);
  });

  test('A full storage is reported, then used again', () {
    final store = FakeStore()..full = true;
    final session = PurchaseSession(store: store);
    session.current.model = 'Fictive';
    session.changed();
    expect(session.saving.state, SavingState.unavailable);
    expect(session.saving.wouldLose, isTrue);
    store.full = false;
    session.changed();
    expect(session.saving.state, SavingState.on);
    expect(store.text, contains('Fictive'));
    expect(PurchaseSession().saving.state, SavingState.unavailable);
  });

  group('Interface', () {
    late PurchaseSession session;
    late FakeStore store;

    Future<void> open(WidgetTester tester, Widget page) async {
      await tester.binding.setSurfaceSize(const Size(320, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(MaterialApp(home: page));
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, String label) async {
      final item = find.text(label).last;
      await tester.ensureVisible(item);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    testWidgets('Entries are saved as they are made, and the switch stops it', (
      tester,
    ) async {
      store = FakeStore();
      session = PurchaseSession(store: store);
      await open(tester, PurchasePage(session: session));
      final field = find.byType(TextFormField).first;
      await tester.ensureVisible(field);
      await tester.enterText(field, 'Fictive');
      await tester.pumpAndSettle();
      expect(store.text, contains('"model":"Fictive"'));
      await tap(tester, 'CT favorable documenté avant déplacement');
      expect(store.text, contains('requireFavorable'));
      await tap(tester, 'Garder mes dossiers sur cet appareil');
      expect(store.text, 'off');
      expect(session.current.model, 'Fictive');
      expect(find.textContaining('Rien n’est enregistré'), findsOneWidget);
      await tap(tester, 'Garder mes dossiers sur cet appareil');
      expect(store.text, contains('Fictive'));
    });

    testWidgets('A conflict offers both versions', (tester) async {
      store = FakeStore();
      final other = PurchaseSession(store: store);
      session = PurchaseSession(store: store);
      other.current.model = 'Fictive ailleurs';
      other.changed();
      await open(tester, PurchasePage(session: session));
      await tester.ensureVisible(find.byType(TextFormField).first);
      await tester.enterText(find.byType(TextFormField).first, 'Fictive ici');
      await tester.pumpAndSettle();
      expect(find.textContaining('dans un autre onglet'), findsOneWidget);
      await tap(tester, 'Garder les dossiers affichés');
      await tap(tester, 'Annuler');
      expect(store.text, contains('ailleurs'));
      await tap(tester, 'Reprendre les dossiers enregistrés');
      await tap(tester, 'Reprendre');
      expect(session.current.model, 'Fictive ailleurs');
      expect(find.text('Fictive ailleurs'), findsOneWidget);
      expect(find.textContaining('dans un autre onglet'), findsNothing);
    });

    testWidgets('A copy is saved, refused when invalid, then opened', (
      tester,
    ) async {
      store = FakeStore();
      session = PurchaseSession(store: store);
      session.current.model = 'Fictive copiée';
      session.changed();
      String? copy;
      var chosen = '{}';
      await open(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: CopySection(
              session,
              save: (text) async {
                copy = text;
                return true;
              },
              open: () async => chosen,
            ),
          ),
        ),
      );
      await tap(tester, 'Enregistrer une copie');
      await tap(tester, 'Annuler');
      expect(copy, isNull);
      await tap(tester, 'Enregistrer une copie');
      await tap(tester, 'Enregistrer');
      expect(copy, store.text);
      expect(find.textContaining('Copie transmise'), findsOneWidget);

      session.current.model = 'Fictive actuelle';
      session.changed();
      await tap(tester, 'Ouvrir une copie');
      expect(find.textContaining('Rien n’a changé'), findsOneWidget);
      expect(session.current.model, 'Fictive actuelle');
      chosen = copy!;
      await tap(tester, 'Ouvrir une copie');
      await tap(tester, 'Annuler');
      expect(session.current.model, 'Fictive actuelle');
      await tap(tester, 'Ouvrir une copie');
      await tap(tester, 'Remplacer les dossiers');
      expect(session.current.model, 'Fictive copiée');
      expect(store.text, contains('Fictive copiée'));
    });
  });
}
