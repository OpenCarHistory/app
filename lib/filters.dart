import 'package:material_ui/material_ui.dart';

import 'car.dart';

enum SearchMode { model, cnit }

class Filters {
  const Filters({
    this.energy,
    this.gearbox,
    this.edition,
    this.minKw,
    this.maxKw,
  });
  final String? energy;
  final String? gearbox;
  final String? edition;
  final double? minKw;
  final double? maxKw;

  bool get empty =>
      energy == null &&
      gearbox == null &&
      edition == null &&
      minKw == null &&
      maxKw == null;

  bool accepts(Car car) {
    if (energy != null && car.energyCode != energy) return false;
    if (gearbox != null && car.gearbox != gearbox) return false;
    if (edition != null && car.edition.id != edition) return false;
    if (minKw == null && maxKw == null) return true;
    final kw = car.kw;
    return kw != null &&
        (minKw == null || kw >= minKw!) &&
        (maxKw == null || kw <= maxKw!);
  }

  String summary(List<Car> cars) => [
    if (energy != null) cars.firstWhere((c) => c.energyCode == energy).fuel,
    if (gearbox != null) gearbox,
    if (minKw != null) '≥ ${formatPower(minKw)} kW',
    if (maxKw != null) '≤ ${formatPower(maxKw)} kW',
    if (edition != null)
      cars.firstWhere((c) => c.edition.id == edition).edition.label,
  ].join(' · ');
}

String formatPower(double? power) => power == null
    ? ''
    : power.toString().replaceFirst(RegExp(r'\.0$'), '').replaceFirst('.', ',');

// Plates never use the letters I, O and U, and a VIN never uses I, O and Q.
const _plateLetter = '[a-hj-np-tv-z]';
const _vinCharacter = '[a-hj-npr-z0-9]';
final _plate = RegExp('^$_plateLetter{2} ?[0-9]{3} ?$_plateLetter{2}\$');
final _olderPlate = RegExp(
  '^[1-9][0-9]{0,3} ?$_plateLetter{1,3} ?([0-9]{2,3}|2[ab])\$',
);
final _vin = RegExp(
  '^$_vinCharacter{3} ?$_vinCharacter{6} ?$_vinCharacter{8}\$',
);

/// A complete plate in the current French format, such as `SS-000-SS`.
bool isPlate(String query) => _plate.hasMatch(normalize(query));

/// What a plate says by itself. It dates neither the plate nor the car: no
/// table of series dates was found with a licence (see docs/SOURCES.md).
enum PlateFormat {
  current(
    'Format actuel, attribué en France depuis avril 2009. La plaque ne donne pas l’âge de la voiture : une voiture importée ou plus ancienne a pu recevoir ce numéro après coup. Demande au vendeur la date de première immatriculation, case B de la carte grise.',
  ),
  provisional(
    'Numéro provisoire, à cause des lettres WW. La plaque ne donne pas l’âge de la voiture. Demande au vendeur pourquoi elle n’a pas encore son numéro définitif, par exemple après un import, et sa date de première immatriculation, case B de la carte grise.',
  ),
  older(
    'Si c’est une plaque, elle suit l’ancien format français, remplacé en 2009. Elle ne donne pas l’âge de la voiture.',
  ),
  unrecognised(
    'Format de plaque non reconnu. Les plaques françaises actuelles n’utilisent jamais les lettres I, O et U. Relis ce que tu as saisi.',
  );

  const PlateFormat(this.message);
  final String message;
}

final _plateShape = RegExp(r'^[a-z]{2} ?[0-9]{3} ?[a-z]{2}$');

/// The format [query] has the shape of, or null if it is not like a plate.
/// A guess from the text alone: `SE 211ch`, `308 SW 110` and `iQ 100 CH` have
/// the shape of a plate too.
PlateFormat? plateFormat(String query) {
  final text = normalize(query);
  if (_plate.hasMatch(text)) {
    return text.startsWith('ww')
        ? PlateFormat.provisional
        : PlateFormat.current;
  }
  if (_olderPlate.hasMatch(text)) return PlateFormat.older;
  return _plateShape.hasMatch(text) ? PlateFormat.unrecognised : null;
}

/// A guess only: `308 SW 110` has the shape of an older plate, and some type
/// codes are as long as a VIN. Never hide a result because of it.
bool mayBeOlderPlateOrVin(String query) {
  final text = normalize(query);
  return _olderPlate.hasMatch(text) ||
      (_vin.hasMatch(text) && text.contains(RegExp('[0-9]')));
}

List<Car> candidates(
  List<Car> cars,
  String query,
  SearchMode mode,
  Filters filters,
) {
  // Its pieces, searched one by one, would list unrelated cars.
  if (isPlate(query)) return [];
  final text = normalize(query);
  if (text.isEmpty && (filters.empty || query.trim().isNotEmpty)) return [];
  final code = text.replaceAll(' ', '');
  final terms = searchTerms(query);
  final exact = <Car>[];
  final ranked = List.generate(terms.length + 2, (_) => <Car>[]);
  for (final car in cars) {
    if (!filters.accepts(car)) continue;
    if (car.code == code) {
      exact.add(car);
      continue;
    }
    final rank = mode == SearchMode.model
        ? car.rank(terms)
        : car.code.contains(code)
        ? 0
        : null;
    if (rank != null) ranked[rank].add(car);
  }
  return [...exact, for (final cars in ranked) ...cars];
}

final _generationOrYear = RegExp(
  r'(?<![\p{L}\p{N}])(?:ph(?:ase)? ?(?:[1-9]|i{1,3})|mk ?[1-9]|i{2,3}|iv|vi{1,3}|ix|(?:19|20)[0-9]{2})(?![\p{L}\p{N}])',
  caseSensitive: false,
  unicode: true,
);

/// The generation or year words without which [query] has results, and that
/// shorter query. Null if [query] has results or if they change nothing.
///
/// Only an offer: the app must name these words, never drop them by itself.
({List<String> words, String rest})? unusableWords(
  List<Car> cars,
  String query,
  SearchMode mode,
  Filters filters,
) {
  if (mode != SearchMode.model || isPlate(query)) return null;
  final found = _generationOrYear.allMatches(query).toList();
  // Without the filters, so that hiding a car does not blame its name.
  if (found.isEmpty ||
      candidates(cars, query, mode, const Filters()).isNotEmpty) {
    return null;
  }
  // One word at a time first, the last one before: 2008 is also a model.
  for (final removed in [
    for (final match in found.reversed) [match],
    if (found.length > 1) found,
  ]) {
    var rest = query;
    for (final match in removed.reversed) {
      rest = rest.replaceRange(match.start, match.end, ' ');
    }
    rest = rest.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (rest.isNotEmpty && candidates(cars, rest, mode, filters).isNotEmpty) {
      return (words: [for (final match in removed) match[0]!], rest: rest);
    }
  }
  return null;
}

class FilterForm extends StatefulWidget {
  const FilterForm(this.cars, this.filters, {super.key});
  final List<Car> cars;
  final Filters filters;
  @override
  State<FilterForm> createState() => _FilterFormState();
}

class _FilterFormState extends State<FilterForm> {
  final form = GlobalKey<FormState>();
  late String? energy = widget.filters.energy;
  late String? gearbox = widget.filters.gearbox;
  late String? edition = widget.filters.edition;
  late String min = formatPower(widget.filters.minKw);
  late String max = formatPower(widget.filters.maxKw);
  final energies = <String, String>{},
      boxes = <String, String>{},
      editions = <String, String>{};

  @override
  void initState() {
    super.initState();
    for (final car in widget.cars) {
      if (car.energyCode.isNotEmpty) energies[car.energyCode] = car.fuel;
      if (car.gearbox.isNotEmpty) boxes[car.gearbox] = car.gearbox;
      editions[car.edition.id] = car.edition.label;
    }
  }

  Widget choice(
    String label,
    String? initial,
    Map<String, String> items,
    ValueChanged<String?> select,
  ) => DropdownButtonFormField<String>(
    initialValue: initial ?? '',
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      const DropdownMenuItem(value: '', child: Text('Sans filtre')),
      for (final key
          in items.keys.toList()
            ..sort((a, b) => items[a]!.compareTo(items[b]!)))
        DropdownMenuItem(value: key, child: Text(items[key]!)),
    ],
    onChanged: (v) => select(v == '' ? null : v),
  );

  double? parse(String s) => double.tryParse(s.trim().replaceFirst(',', '.'));
  Widget power(bool lower) => TextFormField(
    autofillHints: null,
    enableIMEPersonalizedLearning: false,
    initialValue: lower ? min : max,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: lower ? 'Puissance minimale (kW)' : 'Puissance maximale (kW)',
    ),
    onChanged: (value) {
      if (lower) {
        min = value;
      } else {
        max = value;
      }
    },
    validator: (value) {
      final s = value!.trim();
      if (s.isEmpty) return null;
      if (!RegExp(r'^\d+([.,]\d+)?$').hasMatch(s) || parse(s)?.isFinite != true)
        return 'Nombre positif ou nul attendu';
      if (!lower && parse(min) != null && parse(min)! > parse(s)!)
        return 'Maximum inférieur au minimum';
      return null;
    },
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Filtres')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: Form(
            key: form,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Les filtres se cumulent. Une valeur inconnue est exclue si tu filtres ce champ.',
                  ),
                  const SizedBox(height: 12),
                  choice('Énergie', energy, energies, (v) => energy = v),
                  choice(
                    'Boîte · code ADEME',
                    gearbox,
                    boxes,
                    (v) => gearbox = v,
                  ),
                  power(true),
                  power(false),
                  choice('Édition', edition, editions, (v) => edition = v),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () {
                      if (form.currentState!.validate())
                        Navigator.pop(
                          context,
                          Filters(
                            energy: energy,
                            gearbox: gearbox,
                            edition: edition,
                            minKw: parse(min),
                            maxKw: parse(max),
                          ),
                        );
                    },
                    child: const Text('Appliquer les filtres'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, const Filters()),
                    child: const Text('Réinitialiser les filtres'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
