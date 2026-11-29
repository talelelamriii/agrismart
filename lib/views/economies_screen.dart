import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/journal_controller.dart';
import '../controllers/parcelle_controller.dart';
import '../controllers/recommandation_controller.dart';
import '../models/enums.dart';
import 'profil_screen.dart';
import 'theme.dart';

/// Coût moyen estimé du pompage d'un m³ (électricité ou gasoil), en dinars.
const prixPompageDtM3 = 0.45;

/// Tableau des économies (V2) : eau utilisée chaque semaine comparée à la pratique habituelle.
class EconomiesScreen extends StatelessWidget {
  const EconomiesScreen({super.key});

  Future<void> _declarer(BuildContext context) async {
    final auth = context.read<AuthController>();
    final u = auth.utilisateur!;
    final res = await showDialog<String>(
      context: context,
      builder: (_) => DialogueTexte(
        titre: t('Votre pratique habituelle'),
        valeur: u.pratiqueM3Semaine > 0 ? formatNombre(u.pratiqueM3Semaine, 0) : '',
        clavier: const TextInputType.numberWithOptions(decimal: true),
        suffixe: t('m³ / semaine'),
        aide: t("Combien d'eau utilisiez-vous par semaine avant AgriSmart, pour toutes vos parcelles ? Exemple : 1 ha de tomates au goutte-à-goutte ≈ 300 m³."),
      ),
    );
    final v = double.tryParse((res ?? '').replaceAll(',', '.'));
    if (v == null || v < 0 || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final err = await auth.mettreAJourProfil(u.copie(pratiqueM3Semaine: v));
    messenger.showSnackBar(SnackBar(content: Text(err ?? t('Pratique habituelle enregistrée.'))));
  }

  @override
  Widget build(BuildContext context) {
    final u = context.watch<AuthController>().utilisateur;
    if (u == null) return const Scaffold();
    final interventions = context.watch<JournalController>().interventions;
    final parcelles = context.watch<ParcelleController>().parcelles;
    final conseils = context.watch<RecommandationController>();

    // 4 dernières semaines, du lundi au dimanche (S4 = semaine en cours).
    final now = DateTime.now();
    final lundi = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    final debuts = [for (var k = 3; k >= 0; k--) lundi.subtract(Duration(days: 7 * k))];
    final eau = [
      for (final d in debuts)
        interventions
            .where((i) => i.type == TypeIntervention.irrigation && !i.date.isBefore(d) && i.date.isBefore(d.add(const Duration(days: 7))))
            .fold<double>(0, (s, i) => s + i.volumeM3),
    ];
    // On ne compte que les semaines où l'application était utilisée.
    final premiere = interventions.isEmpty ? null : interventions.map((i) => i.date).reduce((a, b) => a.isBefore(b) ? a : b);
    final habitude = u.pratiqueM3Semaine;
    var economie = 0.0;
    for (var k = 0; k < 4; k++) {
      final finSemaine = debuts[k].add(const Duration(days: 7));
      if (premiere == null || premiere.isAfter(finSemaine)) continue;
      // Semaine en cours : pratique au prorata des jours écoulés.
      final part = k == 3 ? now.weekday / 7 : 1.0;
      economie += math.max(0.0, habitude * part - eau[k]);
    }
    final engraisProteges = parcelles.where((p) => (conseils.engrais[p.id]?.explication.length ?? 0) > 1).length;
    final nbEngrais = interventions.where((i) => i.type == TypeIntervention.fertilisation && i.date.isAfter(debuts.first)).length;

    return Scaffold(
      appBar: AppBar(title: Text(t('Mes économies')), backgroundColor: AgriColors.creme),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          if (habitude <= 0)
            CarteAgri(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('Déclarez votre pratique habituelle'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                Text(t("Indiquez combien d'eau vous utilisiez par semaine avant AgriSmart : nous calculerons l'eau et l'argent économisés.")),
                const SizedBox(height: 12),
                FilledButton(onPressed: () => _declarer(context), child: Text(t('Déclarer ma pratique'))),
              ]),
            )
          else
            CarteAgri(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                Text(t('4 DERNIÈRES SEMAINES'), style: const TextStyle(color: AgriColors.gris, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
                const SizedBox(height: 6),
                Text('${formatNombre(economie, 0)} $uM3', style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w800, color: AgriColors.bleu)),
                Text(
                  t("d'eau économisés, soit environ {dt} DT de pompage", {'dt': formatNombre(economie * prixPompageDtM3, 0)}),
                  textAlign: TextAlign.center,
                ),
                if (premiere == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(t('Les économies apparaîtront après vos premières irrigations notées.'),
                        textAlign: TextAlign.center, style: const TextStyle(color: AgriColors.gris, fontSize: 13)),
                  ),
              ]),
            ),
          CarteAgri(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('Eau utilisée par semaine ({u})', {'u': uM3}), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 16),
              _Barres(valeurs: [habitude, ...eau], libelles: [t('Habitude'), t('S1'), t('S2'), t('S3'), t('S4')]),
              const SizedBox(height: 8),
              Text(t('« Habitude » = la quantité hebdomadaire déclarée. S4 = semaine en cours.'),
                  style: const TextStyle(color: AgriColors.gris, fontSize: 12)),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(onPressed: () => _declarer(context), child: Text(t('Modifier ma pratique habituelle'))),
              ),
            ]),
          ),
          CarteAgri(
            child: Row(children: [
              const CircleAvatar(backgroundColor: Color(0xFFEFF5E6), child: Icon(Icons.grass, color: AgriColors.vertClair)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t('Engrais : {n} apport(s) protégé(s)', {'n': engraisProteges}), style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(t('Reportés avant une forte pluie ou un sirocco · {n} apport(s) noté(s) ce mois-ci', {'n': nbEngrais}),
                      style: const TextStyle(color: AgriColors.gris)),
                ]),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

/// Histogramme simple, sans bibliothèque.
class _Barres extends StatelessWidget {
  final List<double> valeurs;
  final List<String> libelles;
  const _Barres({required this.valeurs, required this.libelles});

  @override
  Widget build(BuildContext context) {
    final max = valeurs.fold<double>(1, math.max);
    return SizedBox(
      height: 170,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < valeurs.length; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text(formatNombre(valeurs[i], 0), style: const TextStyle(fontSize: 11, color: AgriColors.gris)),
                const SizedBox(height: 4),
                Container(
                  height: 120 * valeurs[i] / max + 2,
                  decoration: BoxDecoration(
                    color: i == 0 ? const Color(0xFFE6DFCF) : AgriColors.bleu,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                  ),
                ),
                const SizedBox(height: 6),
                Text(libelles[i], style: const TextStyle(fontSize: 12)),
              ]),
            ),
          ),
      ]),
    );
  }
}
