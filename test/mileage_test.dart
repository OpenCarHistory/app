import 'package:flutter_test/flutter_test.dart';
import 'package:opencarhistory/inspection.dart';
import 'package:opencarhistory/mileage.dart';
import 'package:opencarhistory/purchase.dart';
import 'package:opencarhistory/timeline.dart';

void main() {
  late PurchaseFile file;
  setUp(() => file = PurchaseFile('A'));
  MileageReport report() => MileageReport(file.timeline());
  void add(
    int year,
    int? reading, {
    ReadingUnit unit = ReadingUnit.km,
    bool confirmed = true,
  }) {
    file.inspections.entries.add(
      Inspection(
        day: DateTime.utc(year, 3, 11),
        reading: reading,
        unit: unit,
        source: confirmed
            ? InspectionSource.report
            : InspectionSource.declaration,
      ),
    );
  }

  test('Même lecture des séparateurs, plafond propre à chaque formulaire', () {
    for (final field in ReadingInput.values) {
      for (final input in [
        '144000',
        '144 000',
        '144\u00a0000',
        '144\u202f000',
      ]) {
        expect(field.parse(input), 144000);
        expect(field.validate(input), isNull);
      }
      expect(field.validate(''), isNull);
      expect(field.parse(''), isNull);
      expect(field.parse('0'), 0);
      expect(field.parse('9 999 999'), 9999999);
      for (final input in [
        '12 34',
        '144,5',
        '-10',
        '1.5',
        '12 km',
        '1000000000',
      ]) {
        expect(field.validate(input), isNotNull);
        expect(field.parse(input), isNull);
      }
    }
    expect(ReadingInput.inspection.parse('123 456 789'), 123456789);
    expect(ReadingInput.announcement.parse('12 345 678'), isNull);
    expect(ReadingInput.service.parse('12 345 678'), isNull);
  });

  test('Exemple acheteur, correction et égalité', () {
    file.mileage = '144000';
    add(2024, 147200);
    expect(report().changes, isEmpty);
    add(2022, 121400);
    add(2026, 143800);
    final result = report();
    expect(result.excluded.single.$1.source, 'Annonce');
    expect(result.changes.first.difference, 25800);
    expect(result.changes.first.annual, isPositive);
    expect(result.changes.last.label, '−3 400 km');
    expect(result.changes.last.annual, isNull);
    file.inspections.entries.removeLast();
    add(2026, 148300);
    expect(report().changes.last.label, '+1 100 km');
    add(2025, 147200);
    expect(report().changes[1].annual, 0);
  });
  test('Unités séparées, inconnues, déclarations et absence de compteur', () {
    add(2020, 0);
    add(2021, 20, unit: ReadingUnit.miles);
    add(2022, 30, unit: ReadingUnit.unknown);
    add(2023, 40, confirmed: false);
    add(2024, null);
    expect(report().changes, isEmpty);
    expect(report().excluded, hasLength(2));
    add(2025, 15, unit: ReadingUnit.miles);
    expect(report().changes.single.label, '−5 miles');
  });
  test('Deux lectures identiques le même jour ne comptent qu’une fois', () {
    add(2020, 100);
    add(2021, 200);
    add(2021, 200);
    add(2022, 250);
    expect(report().conflicts, isEmpty);
    expect(report().changes, hasLength(2));
  });
  test('Après un conflit, comparaison avec le dernier relevé fiable', () {
    add(2019, 150000);
    add(2021, 160000);
    add(2021, 165000);
    expect(report().changes, isEmpty);
    add(2023, 90000);
    final result = report();
    expect(result.conflicts.single, hasLength(2));
    final change = result.changes.single;
    expect(change.before.date, '11/03/2019');
    expect(change.after.date, '11/03/2023');
    expect(change.label, '−60 000 km');
    expect(change.annual, isNull);
  });
  test('Plusieurs jours en conflit gardent le même relevé de référence', () {
    add(2019, 150000);
    for (final year in [2020, 2021]) {
      add(year, 160000);
      add(year, 165000);
    }
    add(2023, 170000);
    add(2024, 171000);
    final result = report();
    expect(result.conflicts, hasLength(2));
    expect(result.changes.map((e) => e.difference), [20000, 1000]);
  });
  test(
    'Un conflit sans relevé fiable antérieur ne crée aucune comparaison',
    () {
      add(2021, 160000);
      add(2021, 165000);
      add(2023, 90000);
      expect(report().conflicts, hasLength(1));
      expect(report().changes, isEmpty);
    },
  );
  test('Un conflit ne rapproche pas des unités différentes', () {
    add(2019, 150000);
    add(2021, 160000);
    add(2021, 165000);
    add(2023, 90000, unit: ReadingUnit.miles);
    expect(report().changes, isEmpty);
  });
  test('Un changement de compteur sépare les périodes malgré un conflit', () {
    add(2019, 150000);
    add(2021, 160000);
    add(2021, 165000);
    add(2023, 90000);
    add(2024, 95000);
    for (final date in ['01/06/2020', '11/03/2021', '2021', '01/06/2022', '']) {
      file.services
        ..clear()
        ..add(
          ServiceRecord(
            source: ServiceSource.invoice,
            date: date,
            confirmed: true,
            replacement: true,
          ),
        );
      final result = report();
      expect(result.conflicts, hasLength(1), reason: date);
      expect(
        result.changes.map((e) => e.difference),
        date.isEmpty ? isEmpty : [5000],
        reason: date,
      );
    }
  });
  test('Changement de compteur déclaré, année seule, date inconnue', () {
    add(2020, 100);
    add(2022, 50);
    add(2023, 60);
    for (final date in ['01/06/2021', '06/2021', '2021', '11/03/2020', '']) {
      file.services
        ..clear()
        ..add(
          ServiceRecord(
            source: ServiceSource.seller,
            date: date,
            confirmed: false,
            replacement: true,
          ),
        );
      final changes = report().changes;
      if (date.isEmpty) {
        expect(changes, isEmpty);
      } else {
        expect(changes.single.difference, 10);
      }
    }
    file.services.clear();
    expect(report().changes.first.difference, -50);
  });
}
