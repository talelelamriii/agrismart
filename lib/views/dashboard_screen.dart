import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/parcelle_controller.dart';
import '../controllers/recommandation_controller.dart';
import '../data/referentiel.dart';
import '../models/enums.dart';
import '../models/parcelle.dart';
import '../services/alertes.dart';
import '../services/referentiel_service.dart';
import 'ajout_parcelle_screen.dart';
import 'alertes_screen.dart';
import 'conseil_screen.dart';
import 'theme.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  /// Le référentiel de l'expert est lu une fois par session.
  static bool _referentielCharge = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _rafraichir());
  }

  Future<void> _rafraichir() async {
    final uid = context.read<AuthController>().utilisateur?.id;
    if (uid == null) return;
    final parcelles = context.read<ParcelleController>();
    final conseils = context.read<RecommandationController>();
    await Future.wait([
      parcelles.charger(uid),
      if (!_referentielCharge) ReferentielService().charger().then((_) => _referentielCharge = true),
    ]);
    // Toutes les parcelles en parallèle : l'écran se remplit plus vite.
    await Future.wait(parcelles.parcelles.map(conseils.calculer));
  }

  Future<void> _ajouter() async {
    final ajoutee = await Navigator.push<Parcelle>(context, MaterialPageRoute(builder: (_) => const AjoutParcelleScreen()));
    if (ajoutee == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('« {nom} » a été ajoutée.', {'nom': ajoutee.nom}))));
    context.read<RecommandationController>().calculer(ajoutee);
  }

  Future<void> _supprimer(Parcelle p) async {
    final ok = await confirmerSuppressionParcelle(context, p);
    if (!ok || !mounted) return;
    final uid = context.read<AuthController>().utilisateur!.id;
    final err = await context.read<ParcelleController>().supprimer(uid, p.id);
    if (!mounted) return;
    if (err == null) context.read<RecommandationController>().oublier(p.id);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? t('« {nom} » a été supprimée.', {'nom': p.nom}))));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().utilisateur;
    final pc = context.watch<ParcelleController>();
    final conseils = context.watch<RecommandationController>();
    if (user == null) return const Scaffold();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AgriColors.creme,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('Bonjour {nom}', {'nom': user.prenom}), style: const TextStyle(fontWeight: FontWeight.bold, color: AgriColors.vert)),
          Text(majuscule(formatDateLongue(DateTime.now())), style: const TextStyle(fontSize: 13, color: AgriColors.gris)),
        ]),
      ),
      floatingActionButton: pc.parcelles.isEmpty
          ? null
          : FloatingActionButton.extended(onPressed: _ajouter, icon: const Icon(Icons.add), label: Text(t('Ajouter une parcelle'))),
      body: RefreshIndicator(onRefresh: _rafraichir, child: _contenu(user.unite, pc, conseils)),
    );
  }

  Widget _contenu(UniteAffichage unite, ParcelleController pc, RecommandationController conseils) {
    if (!pc.charge && pc.erreur == null) {
      return ListView(children: const [SizedBox(height: 220), Center(child: CircularProgressIndicator())]);
    }
    if (pc.parcelles.isEmpty && pc.erreur != null) {
      return MessageVide(icone: Icons.cloud_off, texte: pc.erreur!, bouton: t('Réessayer'), onPressed: _rafraichir);
    }
    if (pc.parcelles.isEmpty) {
      return MessageVide(
        icone: Icons.eco,
        texte: t("Ajoutez votre première parcelle : AgriSmart a besoin de sa position, de sa culture et de son sol pour calculer vos conseils d'irrigation."),
        bouton: t('Ajouter ma première parcelle'),
        onPressed: _ajouter,
      );
    }
    final alertes = alertesDesParcelles(pc.parcelles, conseils);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        if (pc.erreur != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Bandeau(message: pc.erreur!)),
        if (alertes.isNotEmpty) BandeauAlerte(alertes: alertes),
        _Resume(parcelles: pc.parcelles, conseils: conseils),
        for (final p in pc.parcelles)
          _CarteParcelle(
            parcelle: p,
            conseils: conseils,
            unite: unite,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ConseilScreen(parcelle: p))),
            onSupprimer: () => _supprimer(p),
          ),
      ],
    );
  }
}

/// Alertes météo de toutes les parcelles, sans doublon (même jour, même lieu).
List<AlerteMeteo> alertesDesParcelles(List<Parcelle> parcelles, RecommandationController c) {
  final vues = <String>{};
  final res = <AlerteMeteo>[];
  for (final p in parcelles) {
    final prev = c.previsions[p.id];
    if (prev == null) continue;
    for (final a in detecterAlertes(prev, p.localite)) {
      if (vues.add('${a.type.name}-${a.localite}-${a.date.year}-${a.date.month}-${a.date.day}')) res.add(a);
    }
  }
  res.sort((a, b) => a.date.compareTo(b.date));
  return res;
}

/// Confirmation commune (tableau de bord et écran de la parcelle).
Future<bool> confirmerSuppressionParcelle(BuildContext context, Parcelle p) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(t('Supprimer « {nom} » ?', {'nom': p.nom})),
      content: Text(t('Son historique et ses conseils seront effacés. Cette action est définitive.')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('Annuler'))),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          style: TextButton.styleFrom(foregroundColor: AgriColors.rouge),
          child: Text(t('Supprimer')),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Bilan du jour en une phrase.
class _Resume extends StatelessWidget {
  final List<Parcelle> parcelles;
  final RecommandationController conseils;
  const _Resume({required this.parcelles, required this.conseils});

  @override
  Widget build(BuildContext context) {
    final calcul = parcelles.any((p) => conseils.enCours.contains(p.id) && !conseils.estCalcule(p.id));
    final n = parcelles.where((p) => conseils.irrigation[p.id] != null).length;
    final (icone, couleur, texte) = calcul
        ? (Icons.cloud_sync, AgriColors.gris, t('Calcul des conseils avec la météo du jour…'))
        : n == 0
            ? (Icons.check_circle, AgriColors.vert, t("Aucune irrigation nécessaire aujourd'hui."))
            : (Icons.water_drop, AgriColors.bleu, n == 1 ? t("1 parcelle à irriguer aujourd'hui.") : t("{n} parcelles à irriguer aujourd'hui.", {'n': n}));
    return CarteAgri(
      couleur: const Color(0xFFEFF5E6),
      child: Row(children: [
        Icon(icone, color: couleur, size: 30),
        const SizedBox(width: 12),
        Expanded(child: Text(texte, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: couleur))),
      ]),
    );
  }
}

class _CarteParcelle extends StatelessWidget {
  final Parcelle parcelle;
  final RecommandationController conseils;
  final UniteAffichage unite;
  final VoidCallback onTap, onSupprimer;
  const _CarteParcelle({required this.parcelle, required this.conseils, required this.unite, required this.onTap, required this.onSupprimer});

  @override
  Widget build(BuildContext context) {
    final p = parcelle;
    final culture = Referentiel.cultures[p.codeCulture]!;
    return CarteAgri(
      onTap: onTap,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.nom, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              Text('${t(culture.nom)} · ${formatNombre(p.surfaceHa)} $uHa · ${t(p.localite)}', style: const TextStyle(color: AgriColors.gris)),
            ]),
          ),
          PopupMenuButton<String>(
            tooltip: t('Options'),
            onSelected: (_) => onSupprimer(),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'supprimer', child: Row(children: [const Icon(Icons.delete_outline), const SizedBox(width: 12), Text(t('Supprimer'))])),
            ],
          ),
        ]),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 8),
            JaugeReserve(reserve: p.reserveEau),
            const SizedBox(height: 12),
            _statut(p),
          ]),
        ),
      ]),
    );
  }

  Widget _statut(Parcelle p) {
    if (!conseils.estCalcule(p.id)) {
      if (conseils.enCours.contains(p.id)) {
        return Row(children: [const Rouage(couleur: AgriColors.gris), const SizedBox(width: 10), Text(t('Calcul du conseil…'))]);
      }
      return Row(children: [
        const Icon(Icons.cloud_off, color: AgriColors.orange),
        const SizedBox(width: 8),
        Expanded(child: Text(t('Météo indisponible · touchez pour réessayer'), style: const TextStyle(color: AgriColors.orange))),
      ]);
    }
    final r = conseils.irrigation[p.id];
    if (r != null) {
      final quantite = quantiteIrrigation(volumeM3: r.volumeM3, hauteurMm: r.hauteurMm, dureeH: r.dureeH, unite: unite);
      return Row(children: [
        const Icon(Icons.water_drop, color: AgriColors.bleu),
        const SizedBox(width: 8),
        Expanded(child: Text(t("Irriguer aujourd'hui : {q}", {'q': quantite}), style: const TextStyle(color: AgriColors.bleu, fontWeight: FontWeight.bold))),
        const Icon(Icons.chevron_right, color: AgriColors.gris),
      ]);
    }
    return Row(children: [
      const Icon(Icons.check_circle, color: AgriColors.vert),
      const SizedBox(width: 8),
      Expanded(child: Text(texteProchaine(conseils.prochaineIrrigation(p)), style: const TextStyle(color: AgriColors.vert))),
      const Icon(Icons.chevron_right, color: AgriColors.gris),
    ]);
  }
}
