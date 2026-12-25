import 'package:material_ui/material_ui.dart';

import 'history.dart';
import 'observation_date.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, required this.facts});
  final List<HistoryFact> facts;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  Future<void> edit([HistoryFact? previous]) async {
    final entry = await Navigator.of(context).push<HistoryFact>(
      MaterialPageRoute(builder: (_) => _HistoryForm(previous)),
    );
    if (!mounted || entry == null) return;
    setState(() {
      if (previous == null) {
        widget.facts.add(entry);
      } else {
        widget.facts[widget.facts.indexOf(previous)] = entry;
      }
    });
  }

  Future<void> remove(HistoryFact fact) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer ce relevé ?'),
        content: Text('${fact.title}\n${fact.dates}'),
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
    if (mounted && accepted == true) setState(() => widget.facts.remove(fact));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Relevés HistoVec')),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Recopie seulement les faits visibles dans le rapport consulté. Garde le lien de partage hors de l’application.',
              ),
              const SizedBox(height: 12),
              const Text(
                'Le rapport peut être partiel. Une absence de mention ne permet pas d’exclure un accident.',
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: edit,
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un relevé'),
              ),
              const SizedBox(height: 12),
              if (widget.facts.isEmpty)
                const Text(
                  'Aucun relevé. Sans rapport, demande le partage au vendeur ou continue avec les autres pièces.',
                ),
              for (final fact in widget.facts.reversed)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fact.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(fact.provenance),
                        const SizedBox(height: 8),
                        Text(fact.dates),
                        Wrap(
                          children: [
                            TextButton(
                              onPressed: () => edit(fact),
                              child: const Text('Modifier'),
                            ),
                            TextButton(
                              onPressed: () => remove(fact),
                              child: const Text('Supprimer'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _HistoryForm extends StatefulWidget {
  const _HistoryForm(this.previous);
  final HistoryFact? previous;
  @override
  State<_HistoryForm> createState() => _HistoryFormState();
}

class _HistoryFormState extends State<_HistoryForm> {
  final form = GlobalKey<FormState>();
  late final initial =
      widget.previous ??
      const HistoryFact(kind: HistoryKind.consultation, confirmed: false);
  late HistoryKind kind = initial.kind;
  late bool confirmed = initial.confirmed;
  late AdministrativeNote situation = initial.situation;
  late final day = TextEditingController(
    text: initial.day == null ? '' : formatDay(initial.day!),
  );
  late final consultation = TextEditingController(
    text: initial.consulted == null ? '' : formatDay(initial.consulted!),
  );
  late final owners = TextEditingController(
    text: initial.owners?.toString() ?? '',
  );

  @override
  void dispose() {
    day.dispose();
    consultation.dispose();
    owners.dispose();
    super.dispose();
  }

  void changed() {
    if (confirmed) setState(() => confirmed = false);
  }

  void save() {
    if (!form.currentState!.validate()) return;
    Navigator.pop(
      context,
      HistoryFact(
        kind: kind,
        confirmed: confirmed,
        day: parseDay(day.text.trim()),
        consulted: parseDay(consultation.text.trim()),
        owners: kind == HistoryKind.owners
            ? int.tryParse(owners.text.trim())
            : null,
        situation: kind == HistoryKind.situation
            ? situation
            : AdministrativeNote.unknown,
      ),
    );
  }

  Widget dateField(String label, TextEditingController controller) =>
      TextFormField(
        autofillHints: null,
        enableIMEPersonalizedLearning: false,
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: 'JJ/MM/AAAA',
          border: const OutlineInputBorder(),
        ),
        keyboardType: TextInputType.datetime,
        autocorrect: false,
        enableSuggestions: false,
        onChanged: (_) => changed(),
        validator: (value) {
          final error = validatePastDay(value);
          if (error != null) return error;
          if (controller == consultation) {
            final observed = parseDay(day.text.trim());
            final seen = parseDay(consultation.text.trim());
            if (observed != null && seen != null && seen.isBefore(observed)) {
              return 'Consultation antérieure au fait. Vérifie les dates.';
            }
          }
          return null;
        },
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Fait HistoVec')),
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
                    'Choisis la mention lue. Laisse vide toute date inconnue.',
                  ),
                  const SizedBox(height: 18),
                  DropdownButtonFormField<HistoryKind>(
                    decoration: const InputDecoration(
                      labelText: 'Mention du rapport',
                      border: OutlineInputBorder(),
                    ),
                    isExpanded: true,
                    initialValue: kind,
                    items: [
                      for (final item in HistoryKind.values)
                        DropdownMenuItem(value: item, child: Text(item.label)),
                    ],
                    onChanged: (value) {
                      if (value == null || value == kind) return;
                      setState(() {
                        kind = value;
                        confirmed = false;
                        situation = AdministrativeNote.unknown;
                        day.clear();
                        owners.clear();
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  if (kind == HistoryKind.owners) ...[
                    const Text(
                      'Recopie uniquement le nombre explicitement indiqué. Ne compte pas les changements de titulaire.',
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      autofillHints: null,
                      enableIMEPersonalizedLearning: false,
                      controller: owners,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Nombre indiqué',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => changed(),
                      validator: (value) =>
                          value!.trim().isEmpty ||
                              RegExp(r'^\d{1,4}$').hasMatch(value.trim())
                          ? null
                          : 'Vérifie le nombre indiqué.',
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (kind == HistoryKind.situation) ...[
                    DropdownButtonFormField<AdministrativeNote>(
                      initialValue: situation,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Situation constatée',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final item in AdministrativeNote.values)
                          DropdownMenuItem(
                            value: item,
                            child: Text(item.label),
                          ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        situation = value;
                        changed();
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                  dateField(kind.dateLabel, day),
                  const SizedBox(height: 16),
                  dateField('Date de consultation', consultation),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: confirmed,
                    title: const Text(
                      'J’ai vérifié la transcription sur le rapport',
                    ),
                    onChanged: (value) =>
                        setState(() => confirmed = value ?? false),
                  ),
                  FilledButton(
                    onPressed: save,
                    child: const Text('Enregistrer le relevé'),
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
