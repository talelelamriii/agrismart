import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/parcelle_controller.dart';
import '../services/alertes.dart';
import 'accueil_shell.dart';
import 'theme.dart';

String titreAlerte(AlerteMeteo a) {
  final quand = formatJour(a.date);
  return switch (a.type) {
    TypeAlerte.sirocco => t('Sirocco {quand}', {'quand': quand}),
    TypeAlerte.fortePluie => t('Fortes pluies {quand}', {'quand': quand}),
    TypeAlerte.ventFort => t('Vent fort {quand}', {'quand': quand}),
  };
}

(IconData, Color) styleAlerte(TypeAlerte type) => switch (type) {
      TypeAlerte.sirocco => (Icons.local_fire_department, AgriColors.orange),
      TypeAlerte.fortePluie => (Icons.thunderstorm, AgriColors.bleu),
      TypeAlerte.ventFort => (Icons.air, const Color(0xFF6A7B8C)),
    };

List<String> conseilsAlerte(TypeAlerte type) => switch (type) {
      TypeAlerte.sirocco => [
          t('Irriguez tôt le matin, avant 8 h.'),
          t("Le besoin en eau augmente : la dose conseillée en tient déjà compte."),
          t("Ne mettez pas d'engrais pendant la chaleur."),
          t('Évitez de traiter ou de tailler ce jour-là.'),
        ],
      TypeAlerte.fortePluie => [
          t("Inutile d'irriguer : la pluie remplira la réserve du sol."),
          t("N'épandez pas d'engrais : la pluie le lessiverait."),
          t("Vérifiez que l'eau s'écoule bien hors de vos parcelles."),
        ],
      TypeAlerte.ventFort => [
          t("Évitez l'aspersion : le vent disperse l'eau."),
          t('Irriguez tôt le matin, quand le vent est faible.'),
          t('Attachez les jeunes plants et vérifiez vos serres.'),
        ],
    };

/// Bandeau orange en haut de l'accueil quand un événement extrême approche.
class BandeauAlerte extends StatelessWidget {
  final List<AlerteMeteo> alertes;
  const BandeauAlerte({super.key, required this.alertes});

  @override
  Widget build(BuildContext context) {
    final a = alertes.first;
    final (icone, couleur) = styleAlerte(a.type);
    return CarteAgri(
      couleur: couleur,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AlertesScreen(alertes: alertes))),
      child: Row(children: [
        Icon(icone, color: Colors.white, size: 30),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titreAlerte(a), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            Text(
              alertes.length > 1
                  ? t('{lieu} · et {n} autre(s) alerte(s)', {'lieu': t(a.localite), 'n': alertes.length - 1})
                  : t('Région de {lieu} · touchez pour les conseils', {'lieu': t(a.localite)}),
              style: const TextStyle(color: Colors.white),
            ),
          ]),
        ),
        const Icon(Icons.chevron_right, color: Colors.white),
      ]),
    );
  }
}

/// Alertes météo extrêmes et conseils associés (V2).
class AlertesScreen extends StatelessWidget {
  final List<AlerteMeteo> alertes;
  const AlertesScreen({super.key, required this.alertes});

  @override
  Widget build(BuildContext context) {
    final nbParcelles = context.watch<ParcelleController>().parcelles.length;
    return Scaffold(
      appBar: AppBar(title: Text(t('Alerte météo')), backgroundColor: AgriColors.creme),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          for (final a in alertes) ...[
            _CarteAlerte(alerte: a),
            CarteAgri(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('Ce que nous vous conseillons'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                for (final c in conseilsAlerte(a.type))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('•  ', style: TextStyle(fontWeight: FontWeight.bold)),
                      Expanded(child: Text(c)),
                    ]),
                  ),
              ]),
            ),
          ],
          CarteAgri(
            child: Row(children: [
              const CircleAvatar(backgroundColor: Color(0xFFE3EEF8), child: Icon(Icons.water_drop, color: AgriColors.bleu)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t('Conseils mis à jour'), style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(t('Vos {n} parcelle(s) en tiennent compte.', {'n': nbParcelles}), style: const TextStyle(color: AgriColors.gris)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            icon: const Icon(Icons.calendar_month),
            label: Text(t('Voir dans le calendrier')),
            onPressed: () {
              AccueilShell.ongletDemande.value = 1;
              Navigator.popUntil(context, (r) => r.isFirst);
            },
          ),
        ],
      ),
    );
  }
}

class _CarteAlerte extends StatelessWidget {
  final AlerteMeteo alerte;
  const _CarteAlerte({required this.alerte});

  @override
  Widget build(BuildContext context) {
    final a = alerte;
    final (icone, couleur) = styleAlerte(a.type);
    Widget chiffre(String valeur, String legende) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(valeur, style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
            Text(legende, style: const TextStyle(color: Colors.white)),
          ]),
        );
    return CarteAgri(
      couleur: couleur,
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icone, color: Colors.white, size: 30),
          const SizedBox(width: 10),
          Expanded(child: Text(titreAlerte(a), style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold))),
        ]),
        Text(t('Région de {lieu} · {date}', {'lieu': t(a.localite), 'date': formatDateLongue(a.date)}), style: const TextStyle(color: Colors.white)),
        const SizedBox(height: 16),
        Row(children: [
          chiffre('${a.jour.tempMax.round()} °C', t('maximum')),
          if (a.type == TypeAlerte.fortePluie)
            chiffre('${formatNombre(a.jour.pluieMm, 0)} $uMm', t('de pluie'))
          else
            chiffre('${a.jour.ventKmh.round()}', t('km/h de vent')),
        ]),
      ]),
    );
  }
}
