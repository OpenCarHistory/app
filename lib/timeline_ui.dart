import 'package:material_ui/material_ui.dart';

import 'checklist.dart';
import 'checklist_ui.dart';
import 'mileage.dart';
import 'mileage_ui.dart';
import 'observation_date.dart';
import 'service_form.dart';
import 'timeline.dart';

class VisitPage extends StatefulWidget {
  const VisitPage({super.key, required this.alias, required this.read});
  final String alias;
  final Timeline Function() read;

  @override
  State<VisitPage> createState() => _VisitPageState();
}

class _VisitPageState extends State<VisitPage> {
  final grouped = <Record>{};

  Future<void> edit([ServiceRecord? previous]) async {
    final item = await Navigator.of(context).push<ServiceRecord>(
      MaterialPageRoute(builder: (_) => ServiceForm(previous)),
    );
    if (!mounted || item == null) return;
    final services = widget.read().services;
    setState(() {
      grouped.clear();
      if (previous == null) {
        services.add(item);
      } else {
        services[services.indexOf(previous)] = item;
      }
    });
  }

  Future<bool> confirm(String title, String message, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> remove(Observation event) async {
    final yes = await confirm(
      'Supprimer ce relevé ?',
      '${event.when} · ${event.label}',
      'Supprimer',
    );
    if (mounted && yes)
      setState(() {
        grouped.clear();
        widget.read().services.remove(event.service);
      });
  }

  Future<void> group(Record key) async {
    final yes = await confirm(
      'Regrouper ces mentions ?',
      'Seul l’affichage change. Les sources sont conservées. Une modification ou la fermeture de cette page les séparera.',
      'Regrouper',
    );
    if (mounted && yes) setState(() => grouped.add(key));
  }

  Iterable<Widget> cards(List<Observation> events) sync* {
    final counts = <Record, int>{};
    for (final event in events) {
      final key = event.duplicateKey;
      if (key != null) counts[key] = (counts[key] ?? 0) + 1;
    }
    final seen = <Record>{};
    for (final event in events) {
      final key = event.duplicateKey;
      final count = counts[key] ?? 1;
      final first = key != null && seen.add(key);
      final collapsed = count > 1 && grouped.contains(key);
      if (collapsed && !first) continue;
      yield Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(event.label, style: Theme.of(context).textTheme.titleMedium),
              Text(event.origin),
              if (event.day == null) Text(event.when),
              if (event.consulted != null)
                Text('Consultation · ${formatDay(event.consulted!)}'),
              if (first && count > 1)
                collapsed
                    ? TextButton(
                        onPressed: () => setState(() => grouped.remove(key)),
                        child: Text('Séparer les $count mentions'),
                      )
                    : TextButton(
                        onPressed: () => group(key),
                        child: Text('Doublon possible · regrouper ($count)'),
                      ),
              if (event.service != null && !collapsed)
                Wrap(
                  children: [
                    TextButton(
                      onPressed: () => edit(event.service),
                      child: const Text('Modifier'),
                    ),
                    TextButton(
                      onPressed: () => remove(event),
                      child: const Text('Supprimer'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      );
    }
  }

  Widget chronology(Timeline data) => ListView(
    padding: const EdgeInsets.all(18),
    children: [
      FilledButton.icon(
        onPressed: edit,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter un entretien'),
      ),
      const SizedBox(height: 12),
      const Text(
        'Modifie les contrôles, HistoVec et l’annonce dans le dossier. Les faits du même jour sont présentés sans ordre horaire.',
      ),
      if (data.events.isEmpty)
        const Padding(
          padding: EdgeInsets.only(top: 20),
          child: Text('Aucun fait saisi pour cette voiture.'),
        ),
      for (final day in data.days) ...[
        const SizedBox(height: 20),
        Text(formatDay(day), style: Theme.of(context).textTheme.titleLarge),
        ...cards(data.byDay[day]!),
      ],
      if (data.undated.isNotEmpty) ...[
        const SizedBox(height: 20),
        Text(
          'Sans date précise',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        ...cards(data.undated),
      ],
    ],
  );

  @override
  Widget build(BuildContext context) {
    final data = widget.read();
    final report = MileageReport(data);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.alias),
          bottom: const TabBar(
            labelPadding: EdgeInsets.symmetric(horizontal: 2),
            tabs: [
              Tab(text: 'Chronologie'),
              Tab(text: 'Compteur'),
              Tab(text: 'Questions'),
            ],
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: TabBarView(
                children: [
                  chronology(data),
                  MileageView(report),
                  ChecklistView(Checklist(data, report)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
