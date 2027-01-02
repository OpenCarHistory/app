import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:opencarhistory/public_link.dart';
import 'package:opencarhistory/recalls.dart';
import 'package:opencarhistory/filters.dart';
import 'package:opencarhistory/registration_guide.dart';

import 'certificate_ui.dart';
import 'offline.dart';
import 'licences.dart';
import 'purchase.dart';
import 'car.dart';
import 'seller_request.dart';
import 'mileage.dart' show number;

const ink = Color(0xff112f35);
const teal = Color(0xff006857);
const mint = Color(0xffb4f1d5);
const paper = Color(0xfff3f5f2);

String display(Object? value, [String unit = '']) {
  if (value == null || value == '') return 'Non renseigné';
  final text = value is double && value == value.truncateToDouble()
      ? value.toStringAsFixed(0)
      : value.toString();
  return unit.isEmpty ? text : '$text $unit';
}

void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'OpenCarHistory',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: teal),
      scaffoldBackgroundColor: paper,
    ),
    home: const Catalog(),
  ),
);

class Catalog extends StatefulWidget {
  const Catalog({super.key, this.editions = catalogEditions});
  final List<CatalogEdition> editions;
  @override
  State<Catalog> createState() => _CatalogState();
}

class _CatalogState extends State<Catalog> {
  final purchases = PurchaseSession();
  final query = TextEditingController();
  List<Car>? cars;
  PlateFormat? format;
  List<Car> results = [];
  bool plateTyped = false;
  bool identifierSuspected = false;
  ({List<String> words, String rest})? unusable;
  final selected = <Car>[];
  late final waiting = [...widget.editions];
  final unavailable = <CatalogEdition>[];
  int codes = 0;
  bool get failed => cars == null && waiting.isEmpty;
  SearchMode mode = SearchMode.model;
  Filters filters = const Filters();

  Future<void> filter() async {
    FocusScope.of(context).unfocus();
    final selectedFilters = await Navigator.push<Filters>(
      context,
      MaterialPageRoute(builder: (_) => FilterForm(cars!, filters)),
    );
    if (!mounted || selectedFilters == null) return;
    filters = selectedFilters;
    search(query.text);
  }

  void changeMode(Set<SearchMode> value) {
    if (mode == value.single) return;
    mode = value.single;
    query.clear();
    search('');
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    for (final edition in widget.editions) {
      List<Car>? rows;
      try {
        rows = edition.decode(
          await rootBundle.loadString(edition.asset, cache: false),
        );
      } catch (_) {
        // Une édition illisible ne retire pas les autres.
      }
      if (!mounted) return;
      waiting.remove(edition);
      if (rows == null) {
        unavailable.add(edition);
      } else {
        cars = [...?cars, ...rows];
        codes = {for (final car in cars!) car.cnit}.length;
      }
      search(query.text);
      // Afficher cette édition avant de décoder la suivante.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
  }

  /// Ce qui manque aux résultats affichés, ou null si tout est chargé.
  String? get gap {
    String labels(List<CatalogEdition> editions) =>
        editions.map((e) => e.label).join(', ');
    if (unavailable.isNotEmpty) {
      return '${labels(unavailable)} indisponible. Recharge la page pour réessayer.';
    }
    return waiting.isEmpty
        ? null
        : '${labels(waiting)} en cours de chargement…';
  }

  String quoted(List<String> words) =>
      [for (final word in words) '« $word »'].join(' ni ');

  void search(String value) {
    setState(() {
      final all = cars ?? <Car>[];
      format = plateFormat(value);
      // A car found without the filters means that this was not a plate.
      if (format != null &&
          candidates(all, value, mode, const Filters()).isNotEmpty) {
        format = null;
      }
      results = candidates(all, value, mode, filters);
      plateTyped = isPlate(value);
      // Without the filters, so that hiding a car does not raise the suspicion.
      identifierSuspected =
          mayBeOlderPlateOrVin(value) &&
          candidates(all, value, mode, const Filters()).isEmpty;
      // An edition still loading may hold the word.
      unusable = results.isEmpty && waiting.isEmpty
          ? unusableWords(all, value, mode, filters)
          : null;
    });
  }

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  void openFiles() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          PurchasePage(session: purchases, candidates: selected.toList()),
    ),
  );

  void openCertificate() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CertificatePage(
          CertificateHost(
            cars: () => cars!,
            gap: () => gap,
            openFiles: openFiles,
            tile: (car, notes, refresh) =>
                versionTile(car, notes: notes, refresh: refresh),
            // The form is already open below: its guide does not offer it.
            selection: (refresh) => selected.isEmpty
                ? null
                : selectionBar(() => compare(form: false), refresh: refresh),
          ),
        ),
      ),
    );
  }

  /// Both pages that list versions share this tile and the same selection.
  Widget versionTile(Car c, {String? notes, VoidCallback? refresh}) {
    final active = selected.contains(c);
    return Card(
      elevation: 0,
      color: active ? mint : Colors.white,
      child: CheckboxListTile(
        value: active,
        activeColor: teal,
        title: Text(
          '${c.make} ${c.name}',
          style: const TextStyle(color: ink, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          [
            '${display(c.fuel)} · ${display(c.hp?.round(), "ch")} · ${display(c.weight, "kg")}\n${c.cnit} · ${display(c.gearbox)}\n${c.edition.label}',
            ?notes,
          ].join('\n'),
        ),
        onChanged: !active && selected.length == 2
            ? null
            : (_) {
                setState(() {
                  if (active) {
                    selected.remove(c);
                  } else {
                    selected.add(c);
                  }
                });
                refresh?.call();
              },
      ),
    );
  }

  Widget selectionBar(VoidCallback onCompare, {VoidCallback? refresh}) =>
      Container(
        color: Colors.white,
        padding: const EdgeInsets.all(12),
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton(
              onPressed: () {
                setState(selected.clear);
                refresh?.call();
              },
              child: const Text('Vider'),
            ),
            FilledButton(
              onPressed: onCompare,
              style: FilledButton.styleFrom(backgroundColor: teal),
              child: Text(
                selected.length == 1 ? 'Voir la fiche' : 'Comparer les 2',
              ),
            ),
          ],
        ),
      );

  void compare({bool form = true}) {
    final cars = selected.toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => TechnicalSheet(
        cars,
        openForm: form
            ? () {
                Navigator.pop(context);
                openCertificate();
              }
            : null,
      ),
    );
  }

  bool get compactSearch {
    final height =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom;
    return height < 400 || MediaQuery.textScalerOf(context).scale(16) >= 24;
  }

  Widget modeMenu() => PopupMenuButton<SearchMode>(
    tooltip: 'Mode de recherche',
    icon: const Icon(Icons.manage_search),
    initialValue: mode,
    onSelected: (value) => changeMode({value}),
    itemBuilder: (_) => const [
      PopupMenuItem(value: SearchMode.model, child: Text('Marque et modèle')),
      PopupMenuItem(value: SearchMode.cnit, child: Text('CNIT (D.2.1)')),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    bottomNavigationBar: SafeArea(
      top: false,
      child: Row(
        children: [
          Expanded(
            child: TextButton.icon(
              onPressed: openFiles,
              icon: const Icon(Icons.folder_open_outlined),
              label: const Text('Mes dossiers'),
            ),
          ),
          Expanded(
            child: TextButton.icon(
              icon: const Icon(Icons.offline_pin_outlined),
              label: const Text('Hors ligne'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const OfflinePage()),
              ),
            ),
          ),
        ],
      ),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                color: ink,
                padding: compactSearch
                    ? const EdgeInsets.symmetric(horizontal: 12, vertical: 6)
                    : const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!compactSearch &&
                        MediaQuery.viewInsetsOf(context).bottom == 0 &&
                        MediaQuery.sizeOf(context).height >= 540) ...[
                      const Row(
                        children: [
                          Icon(Icons.directions_car_outlined, color: mint),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'OpenCarHistory',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 19,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        catalogLabel,
                        style: const TextStyle(
                          color: mint,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    if (!compactSearch) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<SearchMode>(
                          style: SegmentedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: ink,
                            selectedBackgroundColor: mint,
                            selectedForegroundColor: ink,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: SearchMode.model,
                              label: Text(
                                'Marque et modèle',
                                textAlign: TextAlign.center,
                              ),
                            ),
                            ButtonSegment(
                              value: SearchMode.cnit,
                              label: Text(
                                'CNIT (D.2.1)',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                          selected: {mode},
                          onSelectionChanged: changeMode,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    TextField(
                      autofillHints: null,
                      enableIMEPersonalizedLearning: false,
                      controller: query,
                      onChanged: search,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        hintText: mode == SearchMode.model
                            ? 'Marque, modèle…'
                            : 'Code D.2.1',
                        filled: true,
                        fillColor: Colors.white,
                        prefixIcon: compactSearch
                            ? modeMenu()
                            : const Icon(Icons.search),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (query.text.isNotEmpty)
                              IconButton(
                                tooltip: 'Effacer',
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  query.clear();
                                  search('');
                                },
                              ),
                            IconButton(
                              tooltip: 'Filtres',
                              icon: const Icon(Icons.tune),
                              onPressed: cars == null ? null : filter,
                            ),
                          ],
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!filters.empty)
                Material(
                  color: mint,
                  child: Row(
                    children: [
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          filters.summary(cars!),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Réinitialiser les filtres',
                        icon: const Icon(Icons.filter_alt_off),
                        onPressed: () {
                          filters = const Filters();
                          search(query.text);
                        },
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: failed
                    ? ListView(
                        padding: const EdgeInsets.all(22),
                        children: [
                          Semantics(
                            liveRegion: true,
                            child: const Text(
                              'Catalogue indisponible. Recharge la page.',
                            ),
                          ),
                          const SizedBox(height: 16),
                          const SellerRequestButton(),
                          const SizedBox(height: 12),
                          const AboutButton(),
                        ],
                      )
                    : cars == null
                    ? const Center(child: CircularProgressIndicator())
                    : results.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(22),
                        children: [
                          if (plateTyped)
                            MergeSemantics(
                              child: Semantics(
                                liveRegion: true,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Recherche par plaque impossible',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall,
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'L’application ne peut pas retrouver une voiture à partir de sa plaque. Cherche plutôt la marque et le modèle, ou le code D.2.1 de la carte grise.',
                                    ),
                                    if (format case final format?) ...[
                                      const SizedBox(height: 10),
                                      Text(format.message),
                                    ],
                                  ],
                                ),
                              ),
                            )
                          else ...[
                            Text(
                              query.text.isEmpty && filters.empty
                                  ? 'Comparer deux versions'
                                  : 'Aucune version trouvée',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 10),
                            if (unusable case (:final words, :final rest)) ...[
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  'Le catalogue ne contient pas ${quoted(words)} pour cette recherche. Il indique rarement la génération ou l’année d’une voiture.',
                                ),
                              ),
                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: OutlinedButton(
                                  onPressed: () {
                                    query.text = rest;
                                    search(rest);
                                  },
                                  child: Text('Chercher sans ${quoted(words)}'),
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],
                            if (identifierSuspected) ...[
                              Semantics(
                                liveRegion: true,
                                child: const Text(
                                  'Si tu as saisi une ancienne plaque ou un VIN, l’application ne peut pas s’en servir pour retrouver une voiture.',
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],
                            if (format case final format?) ...[
                              Semantics(
                                liveRegion: true,
                                child: Text(format.message),
                              ),
                              const SizedBox(height: 10),
                            ],
                            Text(
                              'Recherche locale dans ${number(codes)} CNIT. Cette archive couvre les types référencés en mars 2015 et en mars 2014. Elle ne contient ni plaques ni historiques individuels.',
                            ),
                          ],
                          if (gap case final text?) Text(text),
                          if (mode == SearchMode.cnit && !plateTyped)
                            const Text(
                              'Sur la carte grise, demande le code de la case D.2.1. Si tu ne le connais pas, repasse à la recherche par modèle.',
                            ),
                          const SizedBox(height: 12),
                          if (plateTyped) ...[
                            Align(
                              alignment: Alignment.centerLeft,
                              child: FilledButton(
                                onPressed: openCertificate,
                                child: const Text('Remplir les cases'),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          Align(
                            alignment: Alignment.centerLeft,
                            child: RegistrationGuideButton(
                              openForm: openCertificate,
                            ),
                          ),
                          if (!plateTyped &&
                              (query.text.isNotEmpty || !filters.empty)) ...[
                            const SizedBox(height: 12),
                            const Text(
                              '0 candidat · essaie une autre recherche ou retire les filtres.',
                            ),
                          ],
                          const SizedBox(height: 18),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final s
                                  in mode == SearchMode.cnit
                                      ? ['M10ALFVP000G340']
                                      : [
                                          'Mégane dCi',
                                          'Golf',
                                          'M10ALFVP000G340',
                                        ])
                                ActionChip(
                                  label: Text(s),
                                  onPressed: () {
                                    query.text = s;
                                    search(s);
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const RecallButton(),
                          const SizedBox(height: 12),
                          const Text(
                            'Coche une fiche, puis cherche une seconde voiture. La sélection reste en mémoire jusqu’au rechargement de la page.',
                          ),
                          const SizedBox(height: 20),
                          const SellerRequestButton(),
                          const SizedBox(height: 12),
                          const AboutButton(),
                        ],
                      )
                    : ListView.builder(
                        key: ValueKey((query.text, mode, filters)),
                        itemCount: results.length + 1,
                        padding: const EdgeInsets.all(12),
                        itemBuilder: (context, index) {
                          if (index == 0)
                            return Padding(
                              padding: const EdgeInsets.all(8),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  Text(
                                    '${results.length} résultat(s) · choisis jusqu’à 2 versions',
                                  ),
                                  const SellerRequestButton(),
                                  if (gap case final text?) Text(text),
                                ],
                              ),
                            );
                          return versionTile(results[index - 1]);
                        },
                      ),
              ),
              if (selected.isNotEmpty &&
                  MediaQuery.viewInsetsOf(context).bottom == 0)
                selectionBar(compare),
            ],
          ),
        ),
      ),
    ),
  );
}

class TechnicalSheet extends StatefulWidget {
  const TechnicalSheet(this.cars, {super.key, this.openForm});
  final List<Car> cars;

  /// Opens the form for the certificate fields, null where there is none.
  final VoidCallback? openForm;
  @override
  State<TechnicalSheet> createState() => _TechnicalSheetState();
}

class _TechnicalSheetState extends State<TechnicalSheet> {
  bool reversed = false;
  List<Car> get cars => reversed ? widget.cars.reversed.toList() : widget.cars;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          cars.length == 1 ? 'Fiche technique' : 'Comparatif',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        Text(
          'Version à confirmer',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (cars.length == 2) Text(versionQuestion(cars.first, cars.last)),
        if (cars.length == 2 && cars.first.edition.id != cars.last.edition.id)
          const Text(
            'Deux éditions du catalogue. Un écart peut venir de la mise à jour des données. L’édition ne date pas la voiture.',
          ),
        const SizedBox(height: 8),
        RegistrationGuideButton(openForm: widget.openForm),
        const SizedBox(height: 8),
        if (cars.length == 2) ...[
          OutlinedButton.icon(
            icon: const Icon(Icons.swap_horiz),
            label: const Text('Inverser les colonnes'),
            onPressed: () => setState(() => reversed = !reversed),
          ),
          const SizedBox(height: 8),
          Text(
            'Écarts · droite moins gauche',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final delta in differences(cars.first, cars.last)) Text(delta),
          const SizedBox(height: 8),
          const Text(
            'Consommation et CO2 sans écart calculé, car le cycle n’est pas précisé.',
          ),
          const Divider(height: 24),
        ],
        for (final row in <String, String Function(Car)>{
          'Version': (c) => '${c.make} ${c.name}',
          'Source et édition': (c) => c.edition.label,
          'CNIT': (c) => c.cnit,
          'Type, variante, version': (c) => display(c.tvv),
          'Énergie': (c) => display(c.fuel),
          'Boîte · code ADEME': (c) => display(c.gearbox),
          'Puissance': (c) => c.hp == null
              ? 'Non renseigné'
              : '${display(c.kw, "kW")} · ≈ ${c.hp!.round()} ch',
          'Masse en ordre de marche': (c) => display(c.weight, 'kg'),
          'Puissance par tonne · masse minimale': (c) =>
              display(c.hpPerTonne?.toStringAsFixed(1), 'ch/t'),
          'Consommation mixte homologuée': (c) =>
              display(c.consumption, 'L/100 km'),
          'Émissions de CO2': (c) => display(c.co2, 'g/km'),
        }.entries) ...[
          ExcludeSemantics(
            child: Text(
              row.key,
              style: const TextStyle(color: teal, fontSize: 13),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, car) in cars.indexed)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8, top: 4),
                    child: Semantics(
                      container: true,
                      child: SelectionArea(
                        child: Text(
                          row.value(car),
                          semanticsLabel: [
                            row.key,
                            if (cars.length == 2)
                              index == 0 ? 'gauche' : 'droite',
                            row.value(car),
                          ].join(' · '),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const Divider(height: 22),
        ],
        for (final edition in {
          for (final car in cars) car.edition.id: car.edition,
        }.values)
          Text('${edition.label} · ${edition.license ?? "Licence à vérifier"}'),
        for (final page in {for (final car in cars) ?car.edition.publicNotice})
          PublicLink(page),
        const SizedBox(height: 8),
        const Text(
          'Calculs · ch = kW × 1,3596216173. Le rapport ch/t utilise la masse minimale en ordre de marche (ch × 1 000 / kg).\n\nValeurs du type homologué. L’édition ne donne ni la date de fabrication, ni l’année d’immatriculation, ni l’historique individuel. Pour les hybrides, la puissance indiquée peut concerner un seul moteur.',
        ),
        const SizedBox(height: 12),
        RecallButton(cars: cars),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fermer'),
        ),
      ],
    ),
  );
}
