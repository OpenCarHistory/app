import 'package:material_ui/material_ui.dart';

enum MatchResult {
  same('Concordance des deux saisies'),
  different('Écart · relire les deux pièces'),
  unknown('Comparaison impossible · vérifier le format et les caractères');

  const MatchResult(this.label);
  final String label;
}

enum Identifier {
  vin(
    'VIN',
    '17 lettres ou chiffres, sans I, O ni Q',
    r'^[A-HJ-NPR-Z0-9]{17}$',
  ),
  plate(
    'Plaque',
    'Format français AA-123-AA, sans I, O ni U',
    r'^[A-HJ-NP-TV-Z]{2}[0-9]{3}[A-HJ-NP-TV-Z]{2}$',
  );

  const Identifier(this.label, this.hint, this.pattern);
  final String label;
  final String hint;
  final String pattern;

  // Refuser les caractères étrangers avant la conversion en majuscules.
  String? _normalize(String input) {
    if (RegExp(r'[^a-zA-Z0-9 -]').hasMatch(input)) return null;
    final text = input.replaceAll(RegExp('[ -]'), '').toUpperCase();
    return RegExp(pattern).hasMatch(text) ? text : null;
  }

  MatchResult compare(String first, String second) {
    final a = _normalize(first);
    final b = _normalize(second);
    if (a == null || b == null) return MatchResult.unknown;
    return a == b ? MatchResult.same : MatchResult.different;
  }
}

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
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.type.label),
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
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(onPressed: submit, child: const Text('Comparer')),
    ],
  );
}
