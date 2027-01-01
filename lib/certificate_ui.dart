import 'package:material_ui/material_ui.dart';

import 'car.dart';
import 'certificate.dart';
import 'filters.dart' show isPlate;
import 'mileage.dart' show number;
import 'record_validation.dart';

/// What the certificate pages borrow from the catalogue page, so that a version
/// ticked in either place is the same selection.
class CertificateHost {
  const CertificateHost({
    required this.cars,
    required this.gap,
    required this.tile,
    required this.selection,
    required this.openFiles,
  });

  final List<Car> Function() cars;

  /// The editions that are missing or still loading, null if none is.
  final String? Function() gap;
  final Widget Function(Car car, String notes, VoidCallback refresh) tile;

  /// The bar of ticked versions, null if there is none.
  final Widget? Function(VoidCallback refresh) selection;
  final VoidCallback openFiles;
}

String _codes(Iterable<CertificateField> fields) {
  final codes = [for (final field in fields) field.code];
  return codes.length < 2
      ? codes.join()
      : '${codes.take(codes.length - 1).join(', ')} et ${codes.last}';
}

String _inCatalog(CertificateField field, Car car) => switch (field) {
  CertificateField.make => car.make,
  CertificateField.type => car.tvv,
  CertificateField.cnit => car.cnit,
  CertificateField.name => car.name,
  CertificateField.power => '${car.raw[4]} kW',
  CertificateField.fuel =>
    car.fuel == car.energyCode
        ? car.energyCode
        : '${car.energyCode}, ${car.fuel}',
};

/// One line for each kind of result, readable without colour or icon.
String fitNotes(CertificateMatch match) {
  String line(String title, Fit fit, {bool value = false}) {
    final fields = [
      for (final MapEntry(:key, value: found) in match.fits.entries)
        if (found == fit)
          value ? '${key.code} (${_inCatalog(key, match.car)})' : key.code,
    ];
    return fields.isEmpty ? '' : '$title · ${fields.join(', ')}';
  }

  return [
    line('Correspond', Fit.agrees),
    line('Correspond en partie', Fit.partly, value: true),
    line('Diffère du catalogue', Fit.differs, value: true),
    line('Absent du catalogue', Fit.missing),
    line('Code non comparé', Fit.unread),
  ].where((line) => line.isNotEmpty).join('\n');
}

/// Keeps what is typed in memory only, and only while this page is open.
class CertificatePage extends StatefulWidget {
  const CertificatePage(this.host, {super.key});
  final CertificateHost host;

  @override
  State<CertificatePage> createState() => _CertificatePageState();
}

class _CertificatePageState extends State<CertificatePage> {
  final form = GlobalKey<FormState>();
  final inputs = {
    for (final field in CertificateField.values) field: TextEditingController(),
  };
  bool nothingTyped = false;

  Map<CertificateField, String> get typed => {
    for (final MapEntry(:key, :value) in inputs.entries) key: value.text,
  };

  @override
  void dispose() {
    for (final input in inputs.values) {
      input.dispose();
    }
    super.dispose();
  }

  void search() {
    if (!validateRecord(form.currentState!)) return;
    setState(() => nothingTyped = CertificateQuery(typed).isEmpty);
    if (nothingTyped) return;
    FocusScope.of(context).unfocus();
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => _CertificateResults(widget.host, typed),
      ),
    );
  }

  void clear() {
    for (final input in inputs.values) {
      input.clear();
    }
    form.currentState!.reset();
    setState(() => nothingTyped = false);
  }

  String? validate(CertificateField field, String text) {
    if (text.trim().isEmpty) return null;
    if (field == CertificateField.power) {
      return parsePower(text) == null ? 'Nombre positif ou nul attendu' : null;
    }
    return isPlate(text)
        ? 'Une plaque ne permet pas de retrouver une version. Recopie la case ${field.code}.'
        : null;
  }

  Widget input(CertificateField field) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A label inside the field would be cut at 320 px or 200% text.
        ExcludeSemantics(child: Text('${field.code} · ${field.label}')),
        const SizedBox(height: 4),
        MergeSemantics(
          child: Semantics(
            label: '${field.code} · ${field.label}',
            child: TextFormField(
              controller: inputs[field],
              autofillHints: null,
              enableIMEPersonalizedLearning: false,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: field == CertificateField.power
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : null,
              textInputAction: field == CertificateField.values.last
                  ? TextInputAction.search
                  : TextInputAction.next,
              onFieldSubmitted: field == CertificateField.values.last
                  ? (_) => search()
                  : null,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                helperText: switch (field) {
                  CertificateField.cnit => 'À demander en premier',
                  CertificateField.power =>
                    'Sur un hybride, la valeur peut concerner un seul moteur.',
                  CertificateField.fuel => 'Par exemple ES, GO ou EL',
                  _ => null,
                },
                helperMaxLines: 6,
                errorMaxLines: 6,
              ),
              validator: (value) => validate(field, value!),
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Carte grise')),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Form(
            key: form,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Recopie les cases que tu connais. Aucune n’est obligatoire. Ne saisis ni nom, ni adresse, ni VIN, ni plaque.',
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'La recherche se fait dans la page. Rien n’est enregistré ni envoyé.',
                  ),
                  const SizedBox(height: 20),
                  for (final field in CertificateField.values) input(field),
                  if (nothingTyped)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: const Text('Remplis au moins une case.'),
                      ),
                    ),
                  FilledButton(
                    onPressed: search,
                    child: const Text('Chercher les versions'),
                  ),
                  TextButton(
                    onPressed: clear,
                    child: const Text('Effacer les cases'),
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

class _CertificateResults extends StatefulWidget {
  const _CertificateResults(this.host, this.typed);
  final CertificateHost host;
  final Map<CertificateField, String> typed;

  @override
  State<_CertificateResults> createState() => _CertificateResultsState();
}

class _CertificateResultsState extends State<_CertificateResults> {
  late final List<Car> cars = widget.host.cars();
  late final String? gap = widget.host.gap();
  late final found = CertificateSearch(cars, widget.typed);
  void refresh() => setState(() {});

  String get summary {
    final total = found.matches.length;
    final count = number(total);
    return switch (found.outcome) {
      Outcome.agreement =>
        total == 1 ? '1 fiche possible' : '$count fiches possibles',
      Outcome.unconfirmed =>
        'Aucune version ne correspond. Le catalogue n’indique pas ces valeurs pour $count fiche(s), qui restent possibles.',
      Outcome.contradiction =>
        'Aucune version ne réunit toutes les cases. Relis ${_codes(found.conflicts)} sur la carte grise. Fiches les plus proches : $count.',
      Outcome.nothing => 'Aucune version trouvée',
    };
  }

  /// What to do next, without ever choosing a version.
  String? get advice {
    switch (found.outcome) {
      case Outcome.contradiction:
        return null;
      case Outcome.nothing:
        return 'Le catalogue ne couvre pas toutes les voitures. Relis les cases, ou continue sans fiche.';
      case Outcome.agreement || Outcome.unconfirmed:
    }
    if (found.matches.length == 1) {
      return 'Le catalogue ne couvre pas toutes les voitures. Compare cette fiche aux documents.';
    }
    String name(CertificateField field) => '${field.code} · ${field.label}';
    return switch (found.next) {
      [] => 'Les autres cases ne séparent pas ces fiches. Coche deux fiches pour les comparer.',
      [CertificateField.cnit, ...]
          when widget.typed[CertificateField.cnit]!.trim().isNotEmpty =>
        'Vérifie que le code D.2.1 est complet.',
      [final only] => 'Demande maintenant la case ${name(only)}.',
      [final first, final second, ...] =>
        'Demande maintenant la case ${name(first)}. Si elle est vide, demande la case ${name(second)}.',
    };
  }

  Widget header(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final fuel = widget.typed[CertificateField.fuel]!;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Version à confirmer', style: text.titleMedium),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(summary, style: text.titleLarge),
          ),
          for (final line in [
            if (fuel.trim().isNotEmpty && !isKnownFuel(fuel)) 'Le code P.3 saisi n’est pas reconnu. Il n’a écarté aucune version.',
            ?advice,
            'Recherche dans ${{for (final car in cars) car.edition.label}.join(' et ')}.',
            ?gap,
          ])
            Padding(padding: const EdgeInsets.only(top: 8), child: Text(line)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Modifier les cases'),
              ),
              if (found.outcome != Outcome.agreement)
                OutlinedButton(
                  onPressed: widget.host.openFiles,
                  child: const Text('Continuer sans fiche'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Versions possibles')),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: found.matches.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) return header(context);
                    final match = found.matches[index - 1];
                    return widget.host.tile(
                      match.car,
                      fitNotes(match),
                      refresh,
                    );
                  },
                ),
              ),
              ?widget.host.selection(refresh),
            ],
          ),
        ),
      ),
    ),
  );
}
