import 'package:material_ui/material_ui.dart';

import 'print_button.dart';
import 'summary.dart';

class SummaryPage extends StatelessWidget {
  const SummaryPage(this.summary, {super.key});
  final PurchaseSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = <Widget>[
      Text('Préparée le ${summary.date}', style: theme.textTheme.labelLarge),
      Text(summary.model, style: theme.textTheme.headlineSmall),
      const Text(
        'Les textes libres et les identifiants ne figurent pas dans cette vue.',
      ),
      for (final section in summary.sections) ...[
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 8),
          child: Semantics(
            header: true,
            child: Text(section.heading, style: theme.textTheme.titleLarge),
          ),
        ),
        for (final item in section.lines)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(item.detail),
                ],
              ),
            ),
          ),
      ],
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Synthèse'),
        actions: [PrintButton(summary)],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: entries.length,
              itemBuilder: (_, index) => entries[index],
            ),
          ),
        ),
      ),
      bottomNavigationBar: Material(
        color: theme.colorScheme.secondaryContainer,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
            child: Text(
              PurchaseSummary.warning,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
