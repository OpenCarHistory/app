import 'package:material_ui/material_ui.dart';

import 'confirmation.dart';
import 'identifier_match.dart';

export 'identifier_match.dart';

class IdentifierSection extends StatelessWidget {
  const IdentifierSection({
    super.key,
    required this.results,
    required this.onChange,
  });

  final Map<Identifier, MatchResult> results;
  final void Function(Identifier, MatchResult?) onChange;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Divider(height: 28),
      Text(
        'Comparer deux documents',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const Text(
        'Facultatif. La comparaison locale ne prouve pas l’identité du véhicule. Seul le dernier résultat de chaque type reste dans ce dossier.',
      ),
      for (final type in Identifier.values) ...[
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () async {
            final result = await showDialog<MatchResult>(
              context: context,
              builder: (_) => _CompareDialog(type),
            );
            if (result != null && context.mounted) onChange(type, result);
          },
          child: Text('Comparer · ${type.label}'),
        ),
        if (results[type] case final result?) ...[
          Text('${type.label} · ${result.label}'),
          TextButton(
            onPressed: () => onChange(type, null),
            child: Text('Retirer le résultat · ${type.label}'),
          ),
        ],
      ],
    ],
  );
}

class _CompareDialog extends StatefulWidget {
  const _CompareDialog(this.type);
  final Identifier type;

  @override
  State<_CompareDialog> createState() => _CompareDialogState();
}

class _CompareDialogState extends State<_CompareDialog> {
  final inputs = [TextEditingController(), TextEditingController()];

  @override
  void dispose() {
    for (final input in inputs) {
      input.dispose();
    }
    super.dispose();
  }

  void submit() {
    final result = widget.type.compare(inputs.first.text, inputs.last.text);
    for (final input in inputs) {
      input.clear();
    }
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) => ConfirmationDialog(
    title: widget.type.label,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${widget.type.hint}. Espaces, tirets et casse ignorés. Aucune lettre remplacée par un chiffre.',
        ),
        for (final (i, input) in inputs.indexed) ...[
          const SizedBox(height: 16),
          TextField(
            controller: input,
            obscureText: true,
            autofillHints: null,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            decoration: InputDecoration(
              labelText: 'Document ${i + 1}',
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ],
    ),
    action: 'Comparer',
    onConfirm: submit,
  );
}
