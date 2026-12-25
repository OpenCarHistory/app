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
  test('Un conflit interrompt la série, deux lectures identiques ne la doublent pas', () {
    add(2020, 100);
    add(2021, 200);
    add(2021, 200);
    add(2022, 250);
    expect(report().changes, hasLength(2));
    add(2021, 300);
    expect(report().conflicts.single, hasLength(3));
    expect(report().changes, isEmpty);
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
