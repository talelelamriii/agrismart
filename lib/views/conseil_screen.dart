import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/recommandation_controller.dart';
import '../models/parcelle.dart';
import 'theme.dart';

class ConseilScreen extends StatelessWidget {
  final Parcelle parcelle;
  const ConseilScreen({super.key, required this.parcelle});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<RecommandationController>();
    final r = c.irrigation[parcelle.id];
    final next = c.prochaineIrrigation(parcelle);
    return Scaffold(
      appBar: AppBar(title: Text(parcelle.nom)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                if (r != null) ...[
                  const Text('Aujourd\'hui, avant 9 h'),
                  Text(r.dureeH != null ? formatHeures(r.dureeH!) : '${r.volumeM3.round()} m³',
                      style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w800, color: AgriColors.bleu)),
                  Text('${r.volumeM3.round()} m³ · ${r.hauteurMm.round()} mm'),
                ] else ...[
                  const Text('Pas d\'irrigation aujourd\'hui', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AgriColors.vert)),
                  if (next != null) Text('Prochaine irrigation dans $next jour(s).'),
                ],
              ]),
            ),
          ),
          if (r != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Pourquoi ce conseil ?', style: TextStyle(fontWeight: FontWeight.bold)),
                  for (final raison in r.explication) Padding(padding: const EdgeInsets.only(top: 6), child: Text('• $raison')),
                ]),
              ),
            ),
          const SizedBox(height: 12),
          if (r != null)
            FilledButton.icon(
              icon: const Icon(Icons.check),
              label: const Text('J\'ai irrigué'),
              onPressed: () async {
                final uid = context.read<AuthController>().utilisateur!.id;
                await c.confirmerIrrigation(uid, parcelle);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Irrigation enregistrée')));
              },
            ),
        ],
      ),
    );
  }
}
