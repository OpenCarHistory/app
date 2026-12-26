import 'history.dart';
import 'history_ui.dart';

import 'package:flutter/services.dart';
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
  String model = '';
  final matches = <Identifier, MatchResult>{};
  String mileage = '';
  bool fromSeller = false;
  final history = <HistoryFact>[];
  final services = <ServiceRecord>[];

  Timeline timeline() => Timeline(
    inspections: inspections,
    history: history,
    services: services,
    model: model,
    mileage: mileage,
    fromSeller: fromSeller,
  );
}

/// Appartient à la page du catalogue, sans stockage ni singleton.
class PurchaseSession {
  final _files = [PurchaseFile('Voiture A'), PurchaseFile('Voiture B')];
  int active = 0;
  PurchaseFile get current => _files[active];

  void clear({required bool all}) {
    for (final (index, file) in _files.indexed) {
      if (all || active == index) _files[index] = PurchaseFile(file.alias);
    }
    if (all) active = 0;
  }
}

class PurchasePage extends StatefulWidget {
  const PurchasePage({super.key, required this.session});
  final PurchaseSession session;

  @override
  State<PurchasePage> createState() => _PurchasePageState();
}

class _PurchasePageState extends State<PurchasePage> {
  PurchaseSession get session => widget.session;

  Future<void> confirmClear({required bool all}) async {
    final target = all
        ? 'les deux dossiers'
        : 'le dossier « ${session.current.alias} »';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Effacer $target ?'),
        content: const Text(
          'Les informations saisies seront perdues. La recherche et les fiches cochées dans le catalogue resteront disponibles.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmer l’effacement'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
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
                        builder: (_) =>
                            VisitPage(alias: file.alias, read: file.timeline),
                      ),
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
                          initialValue: file.mileage,
                          decoration: const InputDecoration(
                            labelText: 'Kilométrage annoncé',
                            suffixText: 'km',
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          maxLength: 7,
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
