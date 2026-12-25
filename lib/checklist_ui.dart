import 'package:material_ui/material_ui.dart';

import 'checklist.dart';
import 'seller_request.dart';

class ChecklistView extends StatelessWidget {
  const ChecklistView(this.checklist, {super.key});
  final Checklist checklist;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Relis les pièces avant de poser ces questions. Le résultat du CT ne détermine pas sa validité juridique.',
        ),
        for (final group in Category.values)
          if (checklist.groups[group]!.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(group.label, style: theme.textTheme.titleLarge),
            for (final item in checklist.groups[group]!)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.reason, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 8),
                      Text(item.action),
                    ],
                  ),
                ),
              ),
          ],
        const SizedBox(height: 16),
        const Text(
          'Le modèle de message reste générique. Ajoute toi-même les questions utiles.',
        ),
        const SellerRequestButton(),
      ],
    );
  }
}
