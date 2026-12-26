import 'package:material_ui/material_ui.dart';

import 'inspection.dart';
import 'observation_date.dart';

class InspectionSection extends StatefulWidget {
  const InspectionSection({super.key, required this.log});
  final InspectionLog log;
  @override
  State<InspectionSection> createState() => _InspectionSectionState();
}

class _InspectionSectionState extends State<InspectionSection> {
  InspectionLog get log => widget.log;

  Future<void> edit([Inspection? original]) async {
    final result = await Navigator.of(context).push<Inspection>(
      MaterialPageRoute(builder: (_) => _InspectionForm(original: original)),
    );
    if (!mounted || result == null) return;
    setState(() {
      if (original == null) {
        log.entries.add(result);
      } else {
        log.entries[log.entries.indexOf(original)] = result;
      }
    });
  }

  Future<void> remove(Inspection entry) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer ce contrôle ?'),
        content: Text(
          '${entry.source.label} · ${entry.dateLabel}\n${entry.verdict.label}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (mounted && yes == true) setState(() => log.entries.remove(entry));
  }

  @override
  Widget build(BuildContext context) {
    final latest = log.latestReports;
    final title = Theme.of(context).textTheme.titleLarge;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Contrôle technique', style: title),
        const SizedBox(height: 8),
        if (log.hasUndatedReport)
          const Text('Dernier PV à confirmer · date manquante.')
        else if (latest.isEmpty)
          const Text('Aucun PV consulté. « CT passé » reste à vérifier.')
        else if (latest.length == 1)
          Text(
            'Dernier PV consulté · ${latest.single.dateLabel}\n${latest.single.verdict.label} · ${latest.single.readingLabel}',
          )
        else
          Text(
            '${latest.length} PV du ${latest.first.dateLabel} · vérifier chaque résultat.',
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('CT favorable documenté avant déplacement'),
          subtitle: Text(
            log.requireFavorable
                ? log.status.label
                : 'Critère personnel facultatif',
          ),
          value: log.requireFavorable,
          onChanged: (value) => setState(() => log.requireFavorable = value),
        ),
        const Text(
          'Ces relevés ne déterminent pas la validité juridique du contrôle.',
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: edit,
          icon: const Icon(Icons.add),
          label: const Text('Ajouter un contrôle'),
        ),
        for (final entry in log.entries.reversed)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${entry.source.label} · ${entry.dateLabel}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text('${entry.verdict.label} · ${entry.readingLabel}'),
                  Text('Contre-visite · ${entry.followUp.label}'),
                  Wrap(
                    children: [
                      TextButton(
                        onPressed: () => edit(entry),
                        child: const Text('Modifier'),
                      ),
                      TextButton(
                        onPressed: () => remove(entry),
                        child: const Text('Supprimer'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _InspectionForm extends StatefulWidget {
  const _InspectionForm({this.original});
  final Inspection? original;
  @override
  State<_InspectionForm> createState() => _InspectionFormState();
}

class _InspectionFormState extends State<_InspectionForm> {
  final form = GlobalKey<FormState>();
  late final initial =
      widget.original ?? const Inspection(source: InspectionSource.declaration);
  late InspectionSource source = initial.source;
  late Verdict verdict = initial.verdict;
  late FollowUp followUp = initial.followUp;
  late ReadingUnit unit = initial.unit;
  DateTime? day;
  int? reading;

  void save() {
    if (!form.currentState!.validate()) return;
    form.currentState!.save();
    Navigator.pop(
      context,
      Inspection(
        source: source,
        day: day,
        reading: reading,
        unit: unit,
        verdict: verdict,
        followUp: followUp,
      ),
    );
  }

  Widget choice<T extends Enum>(
    String label,
    T value,
    List<T> options,
    String Function(T) name,
    ValueChanged<T> change,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: DropdownButtonFormField<T>(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      initialValue: value,
      isExpanded: true,
      items: [
        for (final item in options)
          DropdownMenuItem(value: item, child: Text(name(item))),
      ],
      onChanged: (item) {
        if (item != null) change(item);
      },
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Relevé de contrôle')),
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
                    'Choisis « PV consulté » seulement si tu as lu le procès-verbal. Laisse les données inconnues vides.',
                  ),
                  const SizedBox(height: 18),
                  choice(
                    'Origine',
                    source,
                    InspectionSource.values,
                    (v) => v.label,
                    (v) => source = v,
                  ),
                  TextFormField(
                    autofillHints: null,
                    enableIMEPersonalizedLearning: false,
                    initialValue: initial.day == null ? '' : initial.dateLabel,
                    decoration: const InputDecoration(
                      labelText: 'Date du contrôle',
                      hintText: 'JJ/MM/AAAA',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.datetime,
                    autocorrect: false,
                    enableSuggestions: false,
                    validator: validatePastDay,
                    onSaved: (value) => day = parseDay(value!.trim()),
                  ),
                  const SizedBox(height: 16),
                  choice(
                    'Résultat indiqué',
                    verdict,
                    Verdict.values,
                    (v) => v.label,
                    (v) => verdict = v,
                  ),
                  choice(
                    'Contre-visite',
                    followUp,
                    FollowUp.values,
                    (v) => v.label,
                    (v) => followUp = v,
                  ),
                  TextFormField(
                    autofillHints: null,
                    enableIMEPersonalizedLearning: false,
                    initialValue: initial.reading?.toString() ?? '',
                    decoration: const InputDecoration(
                      labelText: 'Relevé du compteur',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    autocorrect: false,
                    enableSuggestions: false,
                    validator: (value) {
                      final input = value!.trim();
                      if (input.isEmpty) return null;
                      return RegExp(
                            r'^([0-9]{1,9}|[0-9]{1,3}([ \u00a0\u202f][0-9]{3}){1,2})$',
                          ).hasMatch(input)
                          ? null
                          : 'Saisis un nombre entier positif ou nul.';
                    },
                    onSaved: (value) => reading = int.tryParse(
                      value!.replaceAll(RegExp(r'\s'), ''),
                    ),
                  ),
                  const SizedBox(height: 16),
                  choice(
                    'Unité',
                    unit,
                    ReadingUnit.values,
                    (v) => v.label,
                    (v) => unit = v,
                  ),
                  FilledButton(
                    onPressed: save,
                    child: const Text('Enregistrer le contrôle'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler'),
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
