import 'dart:convert';

const recallAsset = 'assets/recalls.json';

typedef ProductionPeriod = ({DateTime first, DateTime last});

/// RappelConso notices bundled by tools/recalls.py, whose FIELDS set the order.
class RecallEdition {
  RecallEdition._(this.retrieved, this.notices);

  /// Day the notices were copied from the source.
  final DateTime retrieved;
  final List<RecallNotice> notices;

  /// The source changes every day and may withdraw a notice without a trace.
  static const freshDays = 30;

  factory RecallEdition.decode(String json) {
    final data = jsonDecode(json);
    if (data is! Map || data['schema'] != 1) {
      throw const FormatException('Unknown recall schema');
    }
    final rows = data['notices'];
    if (rows is! List || rows.isEmpty) {
      throw const FormatException('No recall notice');
    }
    return RecallEdition._(
      _day(data['retrieved']),
      List.unmodifiable(rows.map(RecallNotice._read)),
    );
  }

  bool isOutdated(DateTime today) {
    final age = DateTime.utc(
      today.year,
      today.month,
      today.day,
    ).difference(retrieved).inDays;
    // One day early is only a time zone. More means the clock is wrong.
    return age < -1 || age > freshDays;
  }
}

class RecallNotice {
  RecallNotice._({
    required this.reference,
    required this.published,
    required this.make,
    required this.model,
    required this.risks,
    required this.approvals,
    required this.periods,
    required this.url,
  });

  static final _url = RegExp(
    r'^https://rappel\.conso\.gouv\.fr/fiche-rappel/[0-9]+/rapex$',
  );

  factory RecallNotice._read(Object? row) {
    if (row
        case [
          final String reference,
          final Object? published,
          final String make,
          final String model,
          final String risk,
          final List<Object?> approvals,
          final List<Object?> periods,
          final String url,
        ]
        when reference.isNotEmpty && model.isNotEmpty && _url.hasMatch(url)) {
      return RecallNotice._(
        reference: reference,
        published: _day(published),
        make: make,
        model: model,
        risks: List.unmodifiable(risk.split('|')),
        approvals: List.unmodifiable([
          for (final approval in approvals)
            if (approval is String) approval else throw _invalid,
        ]),
        periods: List.unmodifiable([
          for (final period in periods)
            if (period case [final first, final last])
              (first: _day(first), last: _day(last))
            else
              throw _invalid,
        ]),
        url: url,
      );
    }
    throw _invalid;
  }

  final String reference;
  final DateTime published;

  /// Empty when the notice names no make.
  final String make;
  final String model;
  final List<String> risks;

  /// EU type-approval numbers without their extension.
  final List<String> approvals;

  /// Empty when the notice does not give every range as two full dates.
  final List<ProductionPeriod> periods;
  final String url;
}

const _invalid = FormatException('Invalid recall notice');

DateTime _day(Object? value) {
  final day = value is String ? DateTime.tryParse('${value}T00:00:00Z') : null;
  // DateTime turns 31 February into a day of March instead of rejecting it.
  if (day == null || day.toIso8601String().split('T').first != value) {
    throw _invalid;
  }
  return day;
}
