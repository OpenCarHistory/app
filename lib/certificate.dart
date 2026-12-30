import 'car.dart';
import 'filters.dart' show isPlate;

/// The certificate fields that match a catalogue column, worded as in annex III
/// of the order of 9 February 2009 (see docs/RECHERCHE.md). The examples are
/// fictional. Never add the holder, the address, the VIN or the plate here.
enum CertificateField {
  make('D.1', 'Marque', 'MARQUE-EXEMPLE'),
  type('D.2', 'Type, variante et version', 'TYPE/VARIANTE/VERSION'),
  cnit(
    'D.2.1',
    'Code national d’identification du type (CNIT)',
    'CNIT-EXEMPLE',
  ),
  name('D.3', 'Dénomination commerciale', 'MODELE-EXEMPLE'),
  power('P.2', 'Puissance nette maximale en kW', '00'),
  fuel('P.3', 'Type de carburant ou source d’énergie', 'XX');

  const CertificateField(this.code, this.label, this.example);
  final String code;
  final String label;
  final String example;

  /// From the field that says the most about the version to the least.
  static const byPrecision = [cnit, type, name, power, fuel, make];
}

/// How one field compares with one catalogue row.
enum Fit {
  agrees,

  /// Some of the words, or one of the two fuels.
  partly,
  differs,

  /// The catalogue row has no value.
  missing,

  /// A fuel code nobody has mapped, on either side.
  unread,
}

/// Reads P.2 or a power typed by hand, null if it is not a number.
double? parsePower(String text) {
  final value = text.trim().replaceFirst(',', '.');
  return RegExp(r'^\d+(\.\d+)?$').hasMatch(value)
      ? double.tryParse(value)
      : null;
}

/// The P.3 codes of annex VI of the order of 9 February 2009, in the version in
/// force since 30 June 2024 (see docs/RECHERCHE.md). The catalogue uses some of
/// them, alone or in pairs.
final _fuelCodes = {
  ...'ES EG EN EE ER EM EH EQ EP FE FG FN FL FH FR FQ FM FP'.split(' '),
  ...'B1 BL BH GO GL GH GF 1A G2 GM GQ GP PE PH GN NE NH EL ET'.split(' '),
  ...'GA GZ GG GE PL AC H2 HE HH'.split(' '),
};

/// Petrol with LPG or natural gas: one code there, two in the catalogue.
const _dualFuels = {
  'EG': {'ES', 'GP'},
  'EN': {'ES', 'GN'},
};

/// Before 22 April 2012, EE and GL also meant a hybrid that is not
/// rechargeable. The catalogue has a separate code for those.
const _plainHybrid = {'EE': 'EH', 'GL': 'GH'};

Set<String> _fuels(String code) => {
  for (final part in code.toUpperCase().split('/'))
    if (part.trim().isNotEmpty) ...(_dualFuels[part.trim()] ?? {part.trim()}),
};

/// Whether every part of a P.3 or catalogue code is in the official list.
bool isKnownFuel(String code) {
  final fuels = _fuels(code);
  return fuels.isNotEmpty && _fuelCodes.containsAll(fuels);
}

String _compact(String text) => normalize(text).replaceAll(' ', '');
Set<String> _words(String text) => {...normalize(text).split(' ')}..remove('');

/// Whether [run] is one or more whole words of [text], read without spaces.
bool _hasRun(String text, String run) {
  final words = normalize(text).split(' ');
  for (var start = 0; start < words.length; start++) {
    var joined = '';
    for (var i = start; i < words.length && joined.length < run.length; i++) {
      joined += words[i];
      if (joined == run) return true;
    }
  }
  return false;
}

/// What the buyer copied, prepared once for the whole catalogue.
class CertificateQuery {
  CertificateQuery(Map<CertificateField, String> typed)
    : typed = {
        for (final MapEntry(:key, :value) in typed.entries)
          if (normalize(value).isNotEmpty) key: value,
      };

  final Map<CertificateField, String> typed;
  bool get isEmpty => typed.isEmpty;

  late final Map<CertificateField, Fit Function(Car)> _tests = {
    for (final MapEntry(:key, :value) in typed.entries)
      key: switch (key) {
        CertificateField.make => _make(value),
        CertificateField.type => _type(value),
        CertificateField.cnit => _cnit(value),
        CertificateField.name => _name(value),
        CertificateField.power => _power(value),
        CertificateField.fuel => _fuel(value),
      },
  };

  Map<CertificateField, Fit> fits(Car car) => {
    for (final MapEntry(:key, :value) in _tests.entries) key: value(car),
  };

  /// Editions spell a make differently: MERCEDES, then MERCEDES BENZ.
  static Fit Function(Car) _make(String value) {
    final typed = _words(value);
    final known = <String, Fit>{};
    return (car) => known[car.make] ??= () {
      final make = _words(car.make);
      return make.containsAll(typed) || typed.containsAll(make)
          ? Fit.agrees
          : Fit.differs;
    }();
  }

  static Fit Function(Car) _type(String value) {
    final typed = _compact(value);
    return (car) => car.tvv.isEmpty
        ? Fit.missing
        : _compact(car.tvv).contains(typed)
        ? Fit.agrees
        : Fit.differs;
  }

  /// The same rule as the CNIT search, which also refuses a plate.
  static Fit Function(Car) _cnit(String value) {
    final typed = _compact(value);
    final plate = isPlate(value);
    return (car) =>
        !plate && car.code.contains(typed) ? Fit.agrees : Fit.differs;
  }

  static Fit Function(Car) _name(String value) {
    // "CLASSE A" is one term with a space: no catalogue name spells it out.
    final terms = searchTerms(value);
    final families = [...terms.where((term) => term.contains(' '))];
    final typed = _words(terms.where((term) => !term.contains(' ')).join(' '));
    final compact = _compact(value);
    return (car) {
      if (families.isNotEmpty && car.rank(families) == null) return Fit.differs;
      final name = _words(car.name);
      final own = typed.difference(_words(car.make));
      if (name.containsAll(own) || _hasRun(car.name, compact)) {
        return Fit.agrees;
      }
      return families.isNotEmpty ||
              own.any((word) => word.length > 1 && name.contains(word))
          ? Fit.partly
          : Fit.differs;
    };
  }

  /// One document may round what the other gives with a decimal.
  static Fit Function(Car) _power(String value) {
    final typed = parsePower(value);
    return (car) {
      final kw = car.kw;
      if (typed == null) return Fit.unread;
      if (kw == null) return Fit.missing;
      return (kw - typed).abs() < 1 ? Fit.agrees : Fit.differs;
    };
  }

  static Fit Function(Car) _fuel(String value) {
    final typed = _fuels(value);
    final known = <String, Fit>{};
    return (car) => known[car.energyCode] ??= () {
      final fuels = _fuels(car.energyCode);
      if (fuels.isEmpty) return Fit.missing;
      if (fuels.length == typed.length && fuels.containsAll(typed)) {
        return Fit.agrees;
      }
      if (!isKnownFuel(value) || !isKnownFuel(car.energyCode)) {
        return Fit.unread;
      }
      return fuels.any(typed.contains) ||
              typed.any((code) => fuels.contains(_plainHybrid[code]))
          ? Fit.partly
          : Fit.differs;
    }();
  }
}

class CertificateMatch {
  CertificateMatch(this.car, this.fits, {required this.sameCode});
  final Car car;
  final Map<CertificateField, Fit> fits;

  /// The whole D.2.1 code, not just a part of it.
  final bool sameCode;

  int _count(Fit fit) => fits.values.where((value) => value == fit).length;
  late final int _differs = _count(Fit.differs);
  late final int _partly = _count(Fit.partly);
  late final bool _related = _partly > 0 || _count(Fit.agrees) > 0;

  /// Agreement on a precise field outweighs all the vaguer ones together.
  late final int _weight = [
    for (final field in CertificateField.byPrecision)
      fits[field] == Fit.agrees ? 1 : 0,
  ].fold(0, (sum, agrees) => sum * 2 + agrees);

  /// Negative if this one fits better. A missing value costs nothing.
  int _compareFit(CertificateMatch other) => _differs != other._differs
      ? _differs - other._differs
      : _partly - other._partly;

  int _compareRank(CertificateMatch other) {
    if (sameCode != other.sameCode) return sameCode ? -1 : 1;
    final fit = _compareFit(other);
    return fit != 0 ? fit : other._weight - _weight;
  }
}

enum Outcome {
  /// No typed field differs, and at least one agrees.
  agreement,

  /// Only rows that hold none of the typed fields are left.
  unconfirmed,

  /// Every row differs somewhere. The closest ones are listed.
  contradiction,

  /// No row has anything in common with the typed fields.
  nothing,
}

/// The versions left by the certificate, never reduced to one by choice.
class CertificateSearch {
  factory CertificateSearch(
    List<Car> cars,
    Map<CertificateField, String> typed,
  ) {
    final query = CertificateQuery(typed);
    final code = _compact(query.typed[CertificateField.cnit] ?? '');
    final sameCode = <CertificateMatch>[];
    var best = <CertificateMatch>[];
    for (final car in query.isEmpty ? const <Car>[] : cars) {
      final match = CertificateMatch(
        car,
        query.fits(car),
        sameCode: car.code == code,
      );
      // Sharing nothing is only acceptable when nothing differs either.
      if (match._differs > 0 && !match._related) continue;
      if (match.fits.values.every((fit) => fit == Fit.unread)) continue;
      if (match.sameCode) sameCode.add(match);
      final order = best.isEmpty ? 0 : match._compareFit(best.first);
      if (order < 0) best = [];
      if (order <= 0) best.add(match);
    }
    final outcome = best.isEmpty
        ? Outcome.nothing
        : best.first._differs > 0
        ? Outcome.contradiction
        : best.any((match) => match._related)
        ? Outcome.agreement
        : Outcome.unconfirmed;
    // Every row of a shared code stays listed, even one that fits less well.
    final kept = [
      ...best,
      for (final match in sameCode)
        if (match._compareFit(best.first) > 0) match,
    ];
    final order = {for (final (i, match) in kept.indexed) match: i};
    kept.sort((a, b) {
      final rank = a._compareRank(b);
      return rank != 0 ? rank : order[a]! - order[b]!;
    });
    return CertificateSearch._(
      outcome,
      List.unmodifiable(kept),
      _next(best, query.typed.keys.toSet()),
    );
  }

  const CertificateSearch._(this.outcome, this.matches, this.next);

  final Outcome outcome;
  final List<CertificateMatch> matches;

  /// What to ask the seller next, best first: the second one is for a
  /// certificate where the first is empty. A typed D.2.1 comes back here when
  /// it is only part of a code. Empty if no field separates the versions.
  final List<CertificateField> next;

  /// The typed fields that rule out at least one of the closest versions.
  Set<CertificateField> get conflicts => {
    for (final field in CertificateField.values)
      if (matches.any((match) => match.fits[field] == Fit.differs)) field,
  };

  static List<CertificateField> _next(
    List<CertificateMatch> best,
    Set<CertificateField> typed,
  ) {
    final cars = [for (final match in best) match.car];
    bool separates(CertificateField field) =>
        cars.skip(1).any((car) => _differ(field, cars.first, car));
    final manyCodes = separates(CertificateField.cnit);
    return [
      for (final field in const [
        CertificateField.cnit,
        CertificateField.type,
        CertificateField.power,
        CertificateField.fuel,
        CertificateField.name,
        CertificateField.make,
      ])
        if (field == CertificateField.cnit
            ? manyCodes
            : !typed.contains(field) &&
                  // Within one code, names only change with the edition.
                  (manyCodes ||
                      (field != CertificateField.name &&
                          field != CertificateField.make)) &&
                  separates(field))
          field,
    ].take(2).toList();
  }

  static bool _differ(CertificateField field, Car a, Car b) {
    bool distinct(String a, String b) => a.isNotEmpty && b.isNotEmpty && a != b;
    switch (field) {
      case CertificateField.cnit:
        return a.code != b.code;
      case CertificateField.type:
        return distinct(_compact(a.tvv), _compact(b.tvv));
      case CertificateField.power:
        final left = a.kw, right = b.kw;
        // The two rows of a dual-fuel type give one power for each fuel.
        final otherFuel =
            a.energyCode != b.energyCode &&
            !_differ(CertificateField.fuel, a, b);
        return left != null &&
            right != null &&
            !otherFuel &&
            (left - right).abs() >= 1;
      case CertificateField.fuel:
        return distinct(_fuelKey(a.energyCode), _fuelKey(b.energyCode));
      case CertificateField.name:
        return distinct(normalize(a.name), normalize(b.name));
      case CertificateField.make:
        return distinct(normalize(a.make), normalize(b.make));
    }
  }

  static String _fuelKey(String code) =>
      (_fuels(code).toList()..sort()).join('/');
}
