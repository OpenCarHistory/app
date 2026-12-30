import 'car.dart';
import 'confirmation.dart';
import 'summary.dart';
import 'summary_ui.dart';
import 'history.dart';
import 'history_ui.dart';

import 'package:material_ui/material_ui.dart';

import 'package:opencarhistory/identifiers.dart';

import 'inspection.dart';
import 'inspection_ui.dart';
import 'timeline.dart';
import 'timeline_ui.dart';

/// Une déclaration ne modifie jamais les données d'homologation.
class PurchaseFile {
  PurchaseFile(this.alias);
  final String alias;
  final inspections = InspectionLog();
  Car? candidate;
  String model = '';
  final matches = <Identifier, MatchResult>{};
  String mileage = '';
  String declarationDate = '';
  bool fromSeller = false;
  final history = <HistoryFact>[];
  final services = <ServiceRecord>[];

  /// True as soon as a reload would lose an entry or a choice.
  bool get hasData =>
      candidate != null ||
      model.isNotEmpty ||
      mileage.isNotEmpty ||
      declarationDate.isNotEmpty ||
      fromSeller ||
      matches.isNotEmpty ||
      history.isNotEmpty ||
      services.isNotEmpty ||
      inspections.entries.isNotEmpty ||
      inspections.requireFavorable;

  PurchaseSummary summary(DateTime today) => PurchaseSummary.prepare(
    today: today,
    matches: matches,
    candidate: candidate,
    history: history,
    inspections: inspections,
    services: services,
    announcedKm: ReadingInput.announcement.parse(mileage),
    declarationDate: declarationDate,
    fromSeller: fromSeller,
  );

  Timeline timeline() => Timeline(
    inspections: inspections,
    history: history,
    services: services,
    model: model,
    announcedKm: ReadingInput.announcement.parse(mileage),
    declarationDate: declarationDate,
    fromSeller: fromSeller,
  );
}

/// Appartient à la page du catalogue, sans stockage ni singleton.
class PurchaseSession {
  final _files = [PurchaseFile('Voiture A'), PurchaseFile('Voiture B')];
  int active = 0;
  PurchaseFile get current => _files[active];
  bool get hasData => _files.any((file) => file.hasData);

  void clear({required bool all}) {
    for (final (index, file) in _files.indexed) {
      if (all || active == index) _files[index] = PurchaseFile(file.alias);
    }
    if (all) active = 0;
  }
}

class PurchasePage extends StatefulWidget {
  const PurchasePage({
    super.key,
    required this.session,
    this.candidates = const [],
  });
  final List<Car> candidates;
  final PurchaseSession session;

  @override
  State<PurchasePage> createState() => _PurchasePageState();
}

/// Repères du catalogue réservés au dossier, hors de la synthèse imprimable.
class _CandidateDetails extends StatelessWidget {
  const _CandidateDetails(this.car);
  final Car car;

  @override
  Widget build(BuildContext context) {
    final characteristics = [
      if (car.fuel.isNotEmpty) 'Énergie ${car.fuel}',
      if (car.kw != null) '${numberOrDecimal(car.kw!)} kW',
      if (car.gearbox.isNotEmpty) 'Boîte ${car.gearbox}',
    ];
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${car.make} ${car.name}', style: text.titleMedium),
        if (characteristics.isNotEmpty) Text(characteristics.join(' · ')),
        Text('CNIT ${car.cnit}'),
        if (car.tvv.isNotEmpty) Text('Variante ${car.tvv}'),
        Text(
          '${car.edition.label} · ligne ${car.rowNumber}',
          style: text.bodySmall,
        ),
      ],
    );
  }
}

class _PurchasePageState extends State<PurchasePage> {
  PurchaseSession get session => widget.session;

  Future<void> chooseCandidate(PurchaseFile file) async {
    final chosen = await showDialog<Car>(
      context: context,
      builder: (context) => SimpleDialog(
        insetPadding: const EdgeInsets.all(16),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Semantics(
              header: true,
              child: Text(
                'Associer à ${file.alias}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text(
              'Choisis une fiche cochée dans le catalogue. La version restera à confirmer.',
            ),
          ),
          for (final car in widget.candidates) ...[
            const Divider(),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, car),
              child: _CandidateDetails(car),
            ),
          ],
          const Divider(),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
    if (mounted && chosen != null) setState(() => file.candidate = chosen);
  }

  Future<void> confirmClear({required bool all}) async {
    final target = all
        ? 'les deux dossiers'
        : 'le dossier « ${session.current.alias} »';
    final confirmed = await confirmChange(
      context,
      title: 'Effacer $target ?',
      message: 'Les informations saisies seront perdues. La recherche et les fiches cochées dans le catalogue resteront disponibles.',
      action: 'Confirmer l’effacement',
    );
    if (!mounted || !confirmed) return;
    FocusScope.of(context).unfocus();
    setState(() => session.clear(all: all));
  }

  @override
  Widget build(BuildContext context) {
    final file = session.current;
    return Scaffold(
      appBar: AppBar(title: const Text('Mes dossiers')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Ces dossiers restent en mémoire sur cet appareil. Recharger la page efface les deux dossiers. '
                    'Évite tout nom ou lien privé. Réserve le VIN et la plaque aux champs de comparaison masqués.',
                  ),
                  const SizedBox(height: 16),
                  SegmentedButton<int>(
                    segments: [
                      for (final (index, entry) in session._files.indexed)
                        ButtonSegment(value: index, label: Text(entry.alias)),
                    ],
                    selected: {session.active},
                    showSelectedIcon: false,
                    onSelectionChanged: (choice) {
                      FocusScope.of(context).unfocus();
                      setState(() => session.active = choice.single);
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.history),
                    label: Text('Relevés HistoVec (${file.history.length})'),
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => HistoryPage(facts: file.history),
                        ),
                      );
                      if (mounted) setState(() {});
                    },
                  ),
                  FilledButton.icon(
                    icon: const Icon(Icons.timeline),
                    label: const Text('Préparer ma visite'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => VisitPage(
                          alias: file.alias,
                          read: file.timeline,
                          matches: file.matches,
                        ),
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.description_outlined),
                    label: const Text('Relire la synthèse'),
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      final summary = file.summary(DateTime.now());
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SummaryPage(summary),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  if (file.candidate case final car?) ...[
                    const Text('Fiche candidate · Version à confirmer'),
                    _CandidateDetails(car),
                    TextButton(
                      onPressed: () => setState(() => file.candidate = null),
                      child: const Text('Retirer la fiche'),
                    ),
                  ] else if (widget.candidates.isEmpty)
                    const Text(
                      'Version à confirmer. Pour associer une fiche, coche-la dans le catalogue puis reviens ici.',
                    ),
                  if (widget.candidates.isNotEmpty)
                    OutlinedButton(
                      onPressed: () => chooseCandidate(file),
                      child: Text(
                        file.candidate == null
                            ? 'Associer une fiche'
                            : 'Changer de fiche',
                      ),
                    ),
                  const SizedBox(height: 22),
                  Text(
                    'Déclaration à vérifier',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Ces informations sont indépendantes des fiches du catalogue. Laisse vide ce qui est inconnu.',
                  ),
                  // Changer de clé détruit les contrôleurs et états de saisie précédents.
                  KeyedSubtree(
                    key: ObjectKey(file),
                    child: Column(
                      children: [
                        const SizedBox(height: 18),
                        DropdownButtonFormField<bool>(
                          decoration: const InputDecoration(
                            labelText: 'Origine',
                            border: OutlineInputBorder(),
                          ),
                          initialValue: file.fromSeller,
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(
                              value: false,
                              child: Text('Annonce'),
                            ),
                            DropdownMenuItem(
                              value: true,
                              child: Text('Vendeur'),
                            ),
                          ],
                          onChanged: (value) =>
                              file.fromSeller = value ?? false,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          autofillHints: null,
                          enableIMEPersonalizedLearning: false,
                          initialValue: file.model,
                          decoration: const InputDecoration(
                            labelText: 'Version annoncée',
                            border: OutlineInputBorder(),
                          ),
                          autocorrect: false,
                          enableSuggestions: false,
                          maxLength: 80,
                          onChanged: (value) => file.model = value,
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          autofillHints: null,
                          enableIMEPersonalizedLearning: false,
                          initialValue: file.declarationDate,
                          decoration: const InputDecoration(
                            labelText: 'Date de déclaration',
                            helperText: 'Annonce ou échange · JJ/MM/AAAA, MM/AAAA ou AAAA',
                            helperMaxLines: 6,
                            errorMaxLines: 6,
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.datetime,
                          autocorrect: false,
                          enableSuggestions: false,
                          autovalidateMode: AutovalidateMode.always,
                          validator: (value) =>
                              validateEventDate(value) == null ? null : 'Date invalide ou future. Corrige-la ou laisse ce champ vide.',
                          onChanged: (value) => file.declarationDate = value,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          autofillHints: null,
                          enableIMEPersonalizedLearning: false,
                          initialValue: file.mileage,
                          decoration: const InputDecoration(
                            labelText: 'Kilométrage annoncé',
                            suffixText: 'km',
                            errorMaxLines: 4,
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          autocorrect: false,
                          enableSuggestions: false,
                          autovalidateMode: AutovalidateMode.always,
                          validator: ReadingInput.announcement.validate,
                          onChanged: (value) => file.mileage = value,
                        ),
                      ],
                    ),
                  ),
                  IdentifierSection(
                    results: file.matches,
                    onChange: (type, result) => setState(() {
                      if (result == null) {
                        file.matches.remove(type);
                      } else {
                        file.matches[type] = result;
                      }
                    }),
                  ),
                  const Divider(height: 28),
                  InspectionSection(
                    key: ObjectKey(file.inspections),
                    log: file.inspections,
                  ),
                  const Divider(height: 28),
                  OutlinedButton.icon(
                    onPressed: () => confirmClear(all: false),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Effacer ce dossier'),
                  ),
                  TextButton(
                    onPressed: () => confirmClear(all: true),
                    child: const Text('Effacer les deux dossiers'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
