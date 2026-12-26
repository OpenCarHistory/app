import 'package:material_ui/material_ui.dart';

import 'mileage.dart';

class MileageView extends StatelessWidget {
  const MileageView(this.report, {super.key});
  final MileageReport report;

  @override
  Widget build(BuildContext context) {
    Widget block(String title, String detail, {bool warning = false}) => Card(
      color: warning ? Theme.of(context).colorScheme.errorContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(detail),
          ],
        ),
      ),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Comparaison des relevés documentés de même unité. Une baisse demande une vérification.',
        ),
        const SizedBox(height: 12),
        for (final conflict in report.conflicts)
          block(
            'Lectures différentes le même jour',
            conflict.map(evidence).join('\n'),
            warning: true,
          ),
        for (final event in report.replacements)
          block(
            'Changement de compteur',
            '${evidence(event)}\n${event.confirmed ? "Document consulté" : "À vérifier"} · Calcul suspendu sur la période concernée.',
          ),
        if (report.changes.isEmpty)
          const Text('Aucune paire de relevés comparable.'),
        for (final change in report.changes.reversed)
          block(
            change.label,
            [
              evidence(change.before),
              evidence(change.after),
              if (change.difference < 0) 'Relis les chiffres et demande si une intervention est documentée.',
              if (change.annual case final rate?)
                'Rythme annualisé ≈ ${number(rate)} ${change.after.unit.label}/an',
            ].join('\n'),
            warning: change.difference < 0,
          ),
        if (report.excluded.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Hors calcul', style: Theme.of(context).textTheme.titleMedium),
          for (final (item, reason) in report.excluded)
            block(reason, evidence(item)),
        ],
      ],
    );
  }
}
