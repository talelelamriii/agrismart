import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/parcelle_controller.dart';
import '../controllers/recommandation_controller.dart';
import '../data/referentiel.dart';
import '../models/enums.dart';
import '../models/irrigation_prevue.dart';
import '../models/parcelle.dart';
import '../models/prevision_meteo.dart';
import 'conseil_screen.dart';
import 'theme.dart';

/// Programme des 7 prochains jours : irrigations et engrais de toutes les parcelles.
class CalendrierScreen extends StatelessWidget {
  const CalendrierScreen({super.key});

  bool _memeJour(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final parcelles = context.watch<ParcelleController>().parcelles;
    final c = context.watch<RecommandationController>();
    final unite = context.watch<AuthController>().utilisateur?.unite ?? UniteAffichage.heures;
    final calculees = parcelles.where((p) => c.estCalcule(p.id)).toList();

    Widget corps;
    if (parcelles.isEmpty) {
      corps = MessageVide(icone: Icons.calendar_month, texte: t('Ajoutez une parcelle depuis l’accueil pour voir votre programme de la semaine.'));
    } else if (calculees.isEmpty && parcelles.any((p) => c.enCours.contains(p.id))) {
      corps = ListView(children: const [SizedBox(height: 220), Center(child: CircularProgressIndicator())]);
    } else if (calculees.isEmpty) {
      corps = MessageVide(
        icone: Icons.cloud_off,
        texte: t('Météo indisponible. Vérifiez votre connexion Internet.'),
        bouton: t('Réessayer'),
        onPressed: () => Future.wait(parcelles.map(c.calculer)),
      );
    } else {
      final jours = c.previsions[calculees.first.id]!;
      corps = ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          for (var i = 0; i < jours.length; i++)
            _Jour(
              meteo: jours[i],
              evenements: [
                for (final p in calculees)
                  for (final irr in c.plans[p.id] ?? const <IrrigationPrevue>[])
                    if (irr.jour == i)
                      _Evenement(
                        parcelle: p,
                        icone: Icons.water_drop,
                        couleur: AgriColors.bleu,
                        texte: t('Irriguer {q}', {'q': quantiteIrrigation(volumeM3: irr.volumeM3, hauteurMm: irr.hauteurMm, dureeH: irr.dureeH, unite: unite)}),
                      ),
                for (final p in calculees)
                  if (c.engrais[p.id] case final e? when _memeJour(e.datePrevue, jours[i].date))
                    _Evenement(
                      parcelle: p,
                      icone: Icons.grass,
                      couleur: AgriColors.vertClair,
                      texte: '${t(e.engrais)} : ${formatNombre(e.doseKg, 0)} $uKg',
                    ),
              ],
            ),
          if (calculees.length < parcelles.length)
            Bandeau(message: t('Certaines parcelles n’apparaissent pas : météo indisponible. Tirez vers le bas pour réessayer.')),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(t('Programme de la semaine')), backgroundColor: AgriColors.creme),
      body: RefreshIndicator(onRefresh: () => Future.wait(parcelles.map(c.calculer)), child: corps),
    );
  }
}

class _Evenement {
  final Parcelle parcelle;
  final IconData icone;
  final Color couleur;
  final String texte;
  const _Evenement({required this.parcelle, required this.icone, required this.couleur, required this.texte});
}

class _Jour extends StatelessWidget {
  final PrevisionMeteo meteo;
  final List<_Evenement> evenements;
  const _Jour({required this.meteo, required this.evenements});

  @override
  Widget build(BuildContext context) {
    final (icone, couleur) = iconeMeteo(meteo);
    final aujourdhui = ecartJours(meteo.date) == 0;
    return CarteAgri(
      couleur: aujourdhui ? const Color(0xFFEFF5E6) : Colors.white,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(
              majuscule(formatJour(meteo.date)) + (ecartJours(meteo.date) <= 1 ? ' · ${formatDateLongue(meteo.date)}' : ''),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          Icon(icone, color: couleur, size: 20),
          const SizedBox(width: 4),
          Text('${meteo.tempMax.round()}°'),
          if (meteo.pluieMm >= 1) Text(' · ${formatNombre(meteo.pluieMm, 0)} $uMm', style: const TextStyle(color: AgriColors.bleu)),
        ]),
        if (meteo.estSirocco)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(t('Sirocco : pas d’engrais ce jour-là, irriguez tôt le matin.'), style: const TextStyle(color: AgriColors.orange, fontSize: 13)),
          )
        else if (meteo.pluieMm >= Referentiel.pluieForteMm)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(t('Forte pluie prévue : pas d’engrais.'), style: const TextStyle(color: AgriColors.bleu, fontSize: 13)),
          ),
        const SizedBox(height: 8),
        if (evenements.isEmpty)
          Text(t('Rien à faire'), style: const TextStyle(color: AgriColors.gris))
        else
          for (final e in evenements)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ConseilScreen(parcelle: e.parcelle))),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  Icon(e.icone, color: e.couleur),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: '${e.parcelle.nom} · ', style: const TextStyle(fontWeight: FontWeight.w600)),
                      TextSpan(text: e.texte),
                    ])),
                  ),
                  const Icon(Icons.chevron_right, color: AgriColors.gris, size: 20),
                ]),
              ),
            ),
      ]),
    );
  }
}
