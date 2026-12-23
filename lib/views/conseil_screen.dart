import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/parcelle_controller.dart';
import '../controllers/recommandation_controller.dart';
import '../data/referentiel.dart';
import '../models/enums.dart';
import '../models/parcelle.dart';
import '../models/prevision_meteo.dart';
import '../models/recommandation.dart';
import 'ajout_parcelle_screen.dart';
import 'dashboard_screen.dart';
import 'theme.dart';

/// Détail d'une parcelle : conseil du jour, engrais, météo à 7 jours.
class ConseilScreen extends StatefulWidget {
  final Parcelle parcelle;
  const ConseilScreen({super.key, required this.parcelle});
  @override
  State<ConseilScreen> createState() => _ConseilScreenState();
}

class _ConseilScreenState extends State<ConseilScreen> {
  bool _enregistrement = false;
  late Parcelle p = widget.parcelle;

  Future<void> _irrigue() async {
    if (_enregistrement) return;
    final c = context.read<RecommandationController>();
    final uid = context.read<AuthController>().utilisateur!.id;
    setState(() => _enregistrement = true);
    final err = await c.confirmerIrrigation(uid, p);
    if (!mounted) return;
    setState(() => _enregistrement = false);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(err ??
          t('Irrigation enregistrée. Réserve du sol remise à {pct} %.', {'pct': (Referentiel.reserveApresIrrigation * 100).round()})),
      action: err != null ? null : SnackBarAction(label: t('Annuler'), onPressed: () => c.annulerDerniereIrrigation(uid, p)),
      // Avec un bouton « Annuler », Flutter garderait le message affiché indéfiniment.
      persist: false,
      duration: const Duration(seconds: 6),
    ));
  }

  Future<void> _modifier() async {
    final modifiee = await Navigator.push<Parcelle>(context, MaterialPageRoute(builder: (_) => AjoutParcelleScreen(parcelle: p)));
    if (modifiee == null || !mounted) return;
    setState(() => p = modifiee);
    context.read<RecommandationController>().calculer(modifiee);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('Parcelle modifiée.'))));
  }

  Future<void> _supprimer() async {
    if (!await confirmerSuppressionParcelle(context, p) || !mounted) return;
    final uid = context.read<AuthController>().utilisateur!.id;
    final err = await context.read<ParcelleController>().supprimer(uid, p.id);
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    context.read<RecommandationController>().oublier(p.id);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<RecommandationController>();
    final unite = context.watch<AuthController>().utilisateur?.unite ?? UniteAffichage.heures;
    final culture = Referentiel.cultures[p.codeCulture]!;
    final calcule = c.estCalcule(p.id);
    final erreur = c.erreurs[p.id];
    final r = c.irrigation[p.id];
    final e = c.engrais[p.id];
    final prev = c.previsions[p.id];

    Widget puce(IconData icone, String texte) => Padding(
          padding: const EdgeInsetsDirectional.only(end: 14, bottom: 4),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icone, size: 16, color: AgriColors.gris),
            const SizedBox(width: 4),
            Text(texte, style: const TextStyle(color: AgriColors.gris)),
          ]),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(p.nom),
        backgroundColor: AgriColors.creme,
        actions: [
          IconButton(tooltip: t('Modifier'), icon: const Icon(Icons.edit_outlined), onPressed: _modifier),
          IconButton(tooltip: t('Supprimer la parcelle'), icon: const Icon(Icons.delete_outline), onPressed: _supprimer),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => c.calculer(p),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Wrap(children: [
                puce(Icons.eco_outlined, t(culture.nom)),
                puce(Icons.straighten, '${formatNombre(p.surfaceHa)} $uHa'),
                puce(Icons.layers_outlined, t(Referentiel.sols[p.codeSol]!.nom)),
                puce(Icons.water_drop_outlined, t(Referentiel.irrigations[p.codeIrrigation]!.nom)),
                puce(Icons.place_outlined, t(p.localite)),
              ]),
            ),
            if (!calcule && c.enCours.contains(p.id))
              CarteAgri(
                padding: const EdgeInsets.all(32),
                child: Column(children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(t('Calcul du conseil avec la météo du jour…')),
                ]),
              )
            else if (!calcule)
              CarteAgri(
                padding: const EdgeInsets.all(24),
                child: Column(children: [
                  const Icon(Icons.cloud_off, size: 48, color: AgriColors.orange),
                  const SizedBox(height: 12),
                  Text(erreur ?? t('Conseil indisponible pour le moment.'), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton.icon(onPressed: () => c.calculer(p), icon: const Icon(Icons.refresh), label: Text(t('Réessayer'))),
                ]),
              )
            else ...[
              if (erreur != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Bandeau(message: erreur)),
              _CarteIrrigation(parcelle: p, reco: r, prochaine: c.prochaineIrrigation(p), unite: unite),
              if (r != null) ...[
                _Pourquoi(raisons: r.explication),
                FilledButton.icon(
                  onPressed: _enregistrement ? null : _irrigue,
                  icon: _enregistrement ? const Rouage() : const Icon(Icons.check),
                  label: Text(t("J'ai irrigué")),
                ),
                const SizedBox(height: 12),
              ],
              if (e != null) _CarteEngrais(reco: e),
              if (prev != null) _Meteo(previsions: prev, localite: p.localite),
            ],
          ],
        ),
      ),
    );
  }
}

class _CarteIrrigation extends StatelessWidget {
  final Parcelle parcelle;
  final Recommandation? reco;
  final int? prochaine;
  final UniteAffichage unite;
  const _CarteIrrigation({required this.parcelle, required this.reco, required this.prochaine, required this.unite});

  @override
  Widget build(BuildContext context) {
    final r = reco;
    return CarteAgri(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        if (r != null) ...[
          Text(t("Irriguer aujourd'hui, de préférence avant 9 h"), style: const TextStyle(color: AgriColors.gris), textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(
            quantiteIrrigation(volumeM3: r.volumeM3, hauteurMm: r.hauteurMm, dureeH: r.dureeH, unite: unite),
            style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w800, color: AgriColors.bleu),
          ),
          Text(detailsIrrigation(volumeM3: r.volumeM3, hauteurMm: r.hauteurMm, dureeH: r.dureeH, unite: unite), textAlign: TextAlign.center),
          if (r.dureeH == null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(t('Indiquez le débit de votre pompe (bouton Modifier) pour obtenir la durée en heures.'),
                  textAlign: TextAlign.center, style: const TextStyle(color: AgriColors.orange, fontSize: 13)),
            ),
        ] else ...[
          const Icon(Icons.check_circle, size: 44, color: AgriColors.vert),
          const SizedBox(height: 8),
          Text(t("Pas d'irrigation aujourd'hui"),
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AgriColors.vert)),
          const SizedBox(height: 4),
          Text(texteProchaine(prochaine), textAlign: TextAlign.center),
        ],
        const SizedBox(height: 16),
        JaugeReserve(reserve: parcelle.reserveEau),
        if (parcelle.reserveEau < Referentiel.seuilReserve)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              t('Sous {pct} %, la culture commence à manquer d’eau.', {'pct': (Referentiel.seuilReserve * 100).round()}),
              style: const TextStyle(color: AgriColors.gris, fontSize: 12),
            ),
          ),
      ]),
    );
  }
}

class _Pourquoi extends StatelessWidget {
  final List<String> raisons;
  const _Pourquoi({required this.raisons});

  @override
  Widget build(BuildContext context) => CarteAgri(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('Pourquoi ce conseil ?'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          for (final raison in raisons)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.info_outline, size: 18, color: AgriColors.bleu)),
                const SizedBox(width: 8),
                Expanded(child: Text(raison)),
              ]),
            ),
        ]),
      );
}

class _CarteEngrais extends StatelessWidget {
  final Recommandation reco;
  const _CarteEngrais({required this.reco});

  @override
  Widget build(BuildContext context) => CarteAgri(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.grass, color: AgriColors.vertClair),
            const SizedBox(width: 8),
            Text(t('Engrais'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ]),
          const SizedBox(height: 8),
          Text('${t(reco.engrais)} : ${formatNombre(reco.doseKg, 0)} $uKg',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AgriColors.vert)),
          Text(t('À apporter {quand}.', {'quand': formatJour(reco.datePrevue)})),
          for (final raison in reco.explication)
            Padding(padding: const EdgeInsets.only(top: 4), child: Text(raison, style: const TextStyle(color: AgriColors.gris, fontSize: 13))),
        ]),
      );
}

class _Meteo extends StatelessWidget {
  final List<PrevisionMeteo> previsions;
  final String localite;
  const _Meteo({required this.previsions, required this.localite});

  @override
  Widget build(BuildContext context) => CarteAgri(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('Météo · 7 jours · {lieu}', {'lieu': t(localite)}), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: previsions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final j = previsions[i];
                final (icone, couleur) = iconeMeteo(j);
                return Container(
                  width: 64,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(color: AgriColors.creme, borderRadius: BorderRadius.circular(12)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(jourCourt(j.date), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                    Icon(icone, color: couleur, size: 22),
                    Text('${j.tempMax.round()}°', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(j.pluieMm >= 1 ? '${formatNombre(j.pluieMm, 0)} $uMm' : '–', style: const TextStyle(fontSize: 11, color: AgriColors.gris)),
                  ]),
                );
              },
            ),
          ),
        ]),
      );
}
