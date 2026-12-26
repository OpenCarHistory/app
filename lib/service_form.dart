import 'package:material_ui/material_ui.dart';

import 'inspection.dart';
import 'observation_date.dart';
import 'record_validation.dart';
import 'timeline.dart';

class ServiceForm extends StatefulWidget {
  const ServiceForm(this.original, {super.key});
  final ServiceRecord? original;

  @override
  State<ServiceForm> createState() => _ServiceFormState();
}

class _ServiceFormState extends State<ServiceForm> {
  final form = GlobalKey<FormState>();
  late ServiceSource source = widget.original?.source ?? ServiceSource.invoice;
  late ReadingUnit unit = widget.original?.unit ?? ReadingUnit.unknown;
  late bool replacement = widget.original?.replacement ?? false;
  late String date = widget.original?.date ?? '';
  late final operations = <ServiceOperation>{...?widget.original?.operations};
  bool confirmed = false;
  DateTime? consulted;
  int? reading;

  void change(VoidCallback apply) => setState(() {
    apply();
    confirmed = false;
  });

  void save() {
    if (!validateRecord(form.currentState!)) return;
    form.currentState!.save();
    Navigator.pop(
      context,
      ServiceRecord(
        source: source,
        date: date,
        confirmed: confirmed,
        consulted: consulted,
        reading: reading,
        unit: unit,
        replacement: replacement,
        operations: operations,
      ),
    );
  }

  String? checkConsultation(String? value) {
    final error = validatePastDay(value);
    if (error != null || validateEventDate(date) != null) return error;
    final day = parseDay(value?.trim() ?? '');
    if (day == null || date.isEmpty) return null;
    final first = switch (date.length) {
      4 => '01/01/$date',
      7 => '01/$date',
      _ => date,
    };
    return parseDay(first)!.isAfter(day)
        ? 'Consultation antérieure au fait'
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final previous = widget.original?.consulted;
    return Scaffold(
      appBar: AppBar(title: const Text('Relevé d’entretien')),
      body: SafeArea(
        child: Center(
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
                      'Recopie seulement les faits. Laisse les champs inconnus vides. Aucun nom ni document à joindre.',
                    ),
                    const SizedBox(height: 18),
                    DropdownButtonFormField<ServiceSource>(
                      isExpanded: true,
                      isDense: false,
                      initialValue: source,
                      decoration: const InputDecoration(labelText: 'Source'),
                      items: [
                        for (final s in ServiceSource.values)
                          DropdownMenuItem(value: s, child: Text(s.label)),
                      ],
                      onChanged: (v) => change(() => source = v!),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Remplacement du compteur'),
                      value: replacement,
                      onChanged: (v) => change(() => replacement = v),
                    ),
                    TextFormField(
                      autofillHints: null,
                      enableIMEPersonalizedLearning: false,
                      initialValue: date,
                      decoration: const InputDecoration(
                        labelText: 'Date du fait',
                        helperText: 'JJ/MM/AAAA, MM/AAAA ou AAAA',
                        helperMaxLines: 4,
                        errorMaxLines: 6,
                      ),
                      validator: validateEventDate,
                      onChanged: (v) => change(() => date = v.trim()),
                    ),
                    TextFormField(
                      autofillHints: null,
                      enableIMEPersonalizedLearning: false,
                      initialValue: previous == null ? '' : formatDay(previous),
                      decoration: const InputDecoration(
                        labelText: 'Date de consultation',
                        errorMaxLines: 6,
                        hintText: 'JJ/MM/AAAA',
                      ),
                      validator: checkConsultation,
                      onChanged: (_) => change(() {}),
                      onSaved: (v) => consulted = parseDay(v!.trim()),
                    ),
                    TextFormField(
                      autofillHints: null,
                      enableIMEPersonalizedLearning: false,
                      initialValue: widget.original?.reading?.toString() ?? '',
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        errorMaxLines: 6,
                        labelText: 'Compteur relevé',
                      ),
                      onChanged: (_) => change(() {}),
                      validator: ReadingInput.service.validate,
                      onSaved: (value) =>
                          reading = ReadingInput.service.parse(value),
                    ),
                    DropdownButtonFormField<ReadingUnit>(
                      isExpanded: true,
                      isDense: false,
                      initialValue: unit,
                      decoration: const InputDecoration(labelText: 'Unité'),
                      items: [
                        for (final u in ReadingUnit.values)
                          DropdownMenuItem(value: u, child: Text(u.label)),
                      ],
                      onChanged: (v) => change(() => unit = v!),
                    ),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: const Text('Opérations'),
                      subtitle: Text(
                        operations.isEmpty
                            ? 'Facultatif · plusieurs choix'
                            : ServiceOperation.describe(operations),
                      ),
                      children: [
                        for (final operation in ServiceOperation.values)
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(operation.label),
                            value: operations.contains(operation),
                            onChanged: (selected) => change(() {
                              if (selected == true) {
                                operations.add(operation);
                              } else {
                                operations.remove(operation);
                              }
                            }),
                          ),
                      ],
                    ),
                    if (source != ServiceSource.seller)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'J’ai vérifié ces données sur la pièce',
                        ),
                        value: confirmed,
                        onChanged: (v) => setState(() => confirmed = v!),
                      )
                    else
                      const Text('Une déclaration reste à vérifier.'),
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
}
