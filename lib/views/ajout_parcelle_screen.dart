import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/parcelle_controller.dart';
import '../data/referentiel.dart';
import '../models/parcelle.dart';
import 'theme.dart';

/// Ajout en 3 étapes (critère de guidage). La carte Google Maps remplacera
/// la position par défaut du gouvernorat à l'étape 1 (semaine 5).
class AjoutParcelleScreen extends StatefulWidget {
  const AjoutParcelleScreen({super.key});
  @override
  State<AjoutParcelleScreen> createState() => _AjoutParcelleScreenState();
}

class _AjoutParcelleScreenState extends State<AjoutParcelleScreen> {
  int etape = 0;
  String culture = 'tomate', sol = 'limon', irrigation = 'goutte';
  final nom = TextEditingController();
  final surface = TextEditingController(text: '1');
  final debit = TextEditingController();
  String? erreur;

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthController>().utilisateur!;
    final pos = coordonneesGouvernorats[user.gouvernorat] ?? coordonneesGouvernorats.values.first;
    return Scaffold(
      appBar: AppBar(title: Text('Nouvelle parcelle · ${etape + 1}/3')),
      body: Stepper(
        currentStep: etape,
        onStepCancel: etape == 0 ? null : () => setState(() => etape--),
        onStepContinue: () async {
          if (etape < 2) {
            setState(() => etape++);
            return;
          }
          final p = Parcelle(
            id: '',
            nom: nom.text.isEmpty ? '${Referentiel.cultures[culture]!.nom} ${pos.$3}' : nom.text,
            codeCulture: culture,
            codeSol: sol,
            codeIrrigation: irrigation,
            surfaceHa: double.tryParse(surface.text.replaceAll(',', '.')) ?? 0,
            latitude: pos.$1,
            longitude: pos.$2,
            localite: pos.$3,
            datePlantation: DateTime.now().subtract(const Duration(days: 80)),
            debitPompeM3h: double.tryParse(debit.text.replaceAll(',', '.')) ?? 0,
            reserveEau: 0.40,
          );
          final msg = await context.read<ParcelleController>().ajouter(user.id, p);
          if (!context.mounted) return;
          if (msg != null) {
            setState(() => erreur = msg);
            return;
          }
          Navigator.pop(context);
        },
        steps: [
          Step(title: const Text('Position'), content: Text('Position par défaut : ${pos.$3} (${pos.$1}, ${pos.$2})')),
          Step(
            title: const Text('Culture'),
            content: Wrap(spacing: 8, children: [
              for (final c in Referentiel.cultures.values)
                ChoiceChip(label: Text(c.nom), selected: culture == c.code, onSelected: (_) => setState(() => culture = c.code)),
            ]),
          ),
          Step(
            title: const Text('Sol et irrigation'),
            content: Column(children: [
              TextField(controller: nom, decoration: const InputDecoration(labelText: 'Nom de la parcelle')),
              const SizedBox(height: 10),
              TextField(
                controller: surface,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'Surface (hectares)', errorText: erreur),
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 8, children: [
                for (final s in Referentiel.sols.values)
                  ChoiceChip(label: Text(s.nom), selected: sol == s.code, onSelected: (_) => setState(() => sol = s.code)),
              ]),
              Wrap(spacing: 8, children: [
                for (final i in Referentiel.irrigations.values)
                  ChoiceChip(label: Text(i.nom), selected: irrigation == i.code, onSelected: (_) => setState(() => irrigation = i.code)),
              ]),
              const SizedBox(height: 10),
              TextField(controller: debit, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Débit de la pompe (m³/h), facultatif')),
            ]),
          ),
        ],
      ),
    );
  }
}
