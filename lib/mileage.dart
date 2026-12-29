import 'inspection.dart';
import 'timeline.dart';

String number(int value) => value.toString().replaceAllMapped(
  RegExp(r'\d(?=(\d{3})+$)'),
  (m) => '${m[0]} ',
);

String evidence(Observation e) {
  final reading = e.reading;
  final amount = reading == null ? '' : ' · ${number(reading)} ${e.unit.label}';
  return '${e.when} · ${e.source}$amount';
}

class MileageChange {
  MileageChange(this.before, this.after);
  final Observation before;
  final Observation after;
  int get difference => after.reading! - before.reading!;
  String get label {
    final sign = difference < 0
        ? '−'
        : difference > 0
        ? '+'
        : '';
    return '$sign${number(difference.abs())} ${after.unit.label}';
  }

  int? get annual {
    final days = after.day!.difference(before.day!).inDays;
    if (days <= 0 || difference < 0) return null;
    return (difference * 365.25 / days).round();
  }
}

class MileageReport {
  final changes = <MileageChange>[];
  final excluded = <(Observation, String)>[];
  final conflicts = <List<Observation>>[];
  final replacements = <Observation>[];

  /// A stated mileage below an earlier reliable reading. Kept apart from
  /// [changes], because a statement never enters the calculation.
  MileageChange? announcedBelow;

  MileageReport(Timeline data) {
    final previous = <ReadingUnit, Observation>{};
    final reliable = <Observation>[];
    for (final item in data.events) {
      if (item.replacement) {
        replacements.add(item);
      } else if (item.reading != null && item.day == null) {
        excluded.add((item, 'Date à préciser'));
      }
    }
    for (final day in data.days) {
      final readings = <ReadingUnit, List<Observation>>{};
      for (final item in data.byDay[day]!) {
        if (item.reading == null || item.replacement) continue;
        if (!item.confirmed) {
          excluded.add((item, 'Lecture non confirmée'));
        } else if (item.unit == ReadingUnit.unknown) {
          excluded.add((item, 'Unité à préciser'));
        } else {
          (readings[item.unit] ??= []).add(item);
        }
      }
      for (final group in readings.entries) {
        final unit = group.key;
        final items = group.value;
        if (items.map((v) => v.reading).toSet().length > 1) {
          // No value of the day can be trusted: keep the last reliable reading
          // as the reference, so that a later drop is not hidden.
          conflicts.add(items);
          continue;
        }
        final next = items.first;
        if (_crossesReplacement(day, day)) {
          excluded.add((next, 'Période de remplacement du compteur'));
          previous.remove(unit);
          continue;
        }
        final last = previous[unit];
        if (last != null && !_crossesReplacement(last.day!, day)) {
          changes.add(MileageChange(last, next));
        }
        previous[unit] = next;
        reliable.add(next);
      }
    }
    for (final item in data.events) {
      if (item.announced) announcedBelow = _below(item, reliable);
    }
  }

  // The highest earlier reading shows the widest gap to clarify. Without a
  // full date, nothing proves that the statement came after the reading.
  MileageChange? _below(Observation stated, List<Observation> reliable) {
    final day = stated.day;
    final value = stated.reading;
    if (day == null || value == null) return null;
    Observation? highest;
    for (final item in reliable) {
      if (item.unit != stated.unit ||
          !item.day!.isBefore(day) ||
          item.reading! <= value ||
          _crossesReplacement(item.day!, day)) {
        continue;
      }
      if (highest == null || item.reading! >= highest.reading!) highest = item;
    }
    return highest == null ? null : MileageChange(highest, stated);
  }

  // Une période imprécise bloque les intervalles qui la croisent.
  // Sans aucune date, impossible de rattacher les relevés au même compteur.
  bool _crossesReplacement(DateTime start, DateTime end) =>
      replacements.any((event) {
        if (event.date.isEmpty) return true;
        final day = event.day;
        if (day != null) return !day.isBefore(start) && !day.isAfter(end);
        final parts = event.date.split('/');
        final year = int.parse(parts.last);
        if (parts.length == 1) return start.year <= year && year <= end.year;
        final month = int.parse(parts.first);
        return !DateTime.utc(year, month).isAfter(end) &&
            DateTime.utc(year, month + 1).isAfter(start);
      });
}
