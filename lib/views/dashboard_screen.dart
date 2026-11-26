import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/parcelle_controller.dart';
import '../controllers/recommandation_controller.dart';
import '../data/referentiel.dart';
import 'ajout_parcelle_screen.dart';
import 'conseil_screen.dart';
import 'theme.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _rafraichir());
  }

  Future<void> _rafraichir() async {
    final uid = context.read<AuthController>().utilisateur!.id;
    final parcelles = context.read<ParcelleController>();
    final conseils = context.read<RecommandationController>();
    await parcelles.charger(uid);
    for (final p in parcelles.parcelles) {
      await conseils.calculer(p);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final parcelles = context.watch<ParcelleController>().parcelles;
    final conseils = context.watch<RecommandationController>();
    return Scaffold(
      appBar: AppBar(
        title: Text('Bonjour ${auth.utilisateur!.prenom}'),
        actions: [IconButton(onPressed: auth.deconnecter, icon: const Icon(Icons.logout), tooltip: 'Se déconnecter')],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const AjoutParcelleScreen()));
          _rafraichir();
        },
        icon: const Icon(Icons.add),
        label: const Text('Ajouter une parcelle'),
      ),
      body: RefreshIndicator(
        onRefresh: _rafraichir,
        child: parcelles.isEmpty
            ? ListView(children: const [
                SizedBox(height: 160),
                Icon(Icons.eco, size: 64, color: AgriColors.vert),
                Padding(padding: EdgeInsets.all(24), child: Text('Ajoutez votre première parcelle pour recevoir vos conseils d\'irrigation.', textAlign: TextAlign.center)),
              ])
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (conseils.erreur != null) Text(conseils.erreur!, style: const TextStyle(color: AgriColors.orange)),
                  for (final p in parcelles)
                    Card(
                      child: ListTile(
                        leading: Icon(conseils.irrigation[p.id] != null ? Icons.water_drop : Icons.check_circle, color: conseils.irrigation[p.id] != null ? AgriColors.bleu : AgriColors.vert),
                        title: Text(p.nom),
                        subtitle: Text('${Referentiel.cultures[p.codeCulture]!.nom} · ${p.surfaceHa} ha · réserve ${(p.reserveEau * 100).round()} %'),
                        trailing: Text(_statut(conseils, p.id)),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ConseilScreen(parcelle: p))),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  String _statut(RecommandationController c, String id) {
    final r = c.irrigation[id];
    if (r == null) return 'Rien à faire';
    return r.dureeH != null ? 'Irriguer ${formatHeures(r.dureeH!)}' : 'Irriguer ${r.volumeM3.round()} m³';
  }
}
