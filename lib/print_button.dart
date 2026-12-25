import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'print_stub.dart' if (dart.library.js_interop) 'print_web.dart';
import 'summary.dart';

class PrintButton extends StatefulWidget {
  const PrintButton(this.summary, {super.key, this.output = printSummary});
  final PurchaseSummary summary;
  final ValueChanged<String?> output;

  @override
  State<PrintButton> createState() => _PrintButtonState();
}

class _PrintButtonState extends State<PrintButton> {
  bool prepared = false;

  @override
  void dispose() {
    // Certains navigateurs n’émettent pas afterprint lors d’une annulation.
    if (prepared) widget.output(null);
    super.dispose();
  }

  Future<void> confirm() async {
    final consent = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Enregistrer en PDF'),
        content: const Text(
          'Relis la synthèse. Choisis « Enregistrer au format PDF » et un emplacement local, sans imprimante distante ni dossier synchronisé. Utilise un nom générique comme OpenCarHistory.pdf.\n\nLa copie restera sur l’appareil même après effacement du dossier.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ouvrir l’impression'),
          ),
        ],
      ),
    );
    if (!mounted || consent != true) return;
    final summary = widget.summary;
    try {
      widget.output(
        jsonEncode({
          'date': summary.date,
          'model': summary.model,
          'warning': PurchaseSummary.warning,
          'sections': [
            for (final section in summary.sections)
              {
                'heading': section.heading,
                'lines': [
                  for (final line in section.lines) [line.title, line.detail],
                ],
              },
          ],
        }),
      );
      prepared = true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Impression indisponible. La synthèse reste consultable ici.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Enregistrer en PDF',
    icon: const Icon(Icons.print_outlined),
    onPressed: confirm,
  );
}
