import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/journal_controller.dart';
import '../controllers/parcelle_controller.dart';
import '../controllers/recommandation_controller.dart';
import '../models/enums.dart';
import '../models/intervention.dart';
import '../models/parcelle.dart';
import 'theme.dart';

/// Journal : tout ce qui a été fait sur les parcelles (irrigations, engrais).
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});
  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  String? filtre; // identifiant de parcelle, null = toutes

  Future<void> _charger() async {
    final uid = context.read<AuthController>().utilisateur?.id;
    if (uid != null) await context.read<JournalController>().charger(uid);
  }

  /// Nouvelle intervention, ou modification si [existante] est fournie.
  Future<void> _editer([Intervention? existante]) async {
    final message = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FeuilleIntervention(parcelleInitiale: filtre, existante: existante),
    );
    if (message != null && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _supprimer(Intervention i, String nomParcelle) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t('Supprimer cette ligne ?')),
        content: Text('${i.type == TypeIntervention.irrigation ? t('Irrigation') : t('Engrais')} · $nomParcelle · ${formatJour(i.date)}'),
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
    if (ok != true || !mounted) return;
    final uid = context.read<AuthController>().utilisateur!.id;
    final err = await context.read<JournalController>().supprimer(uid, i.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? t('Ligne supprimée du journal.'))));
  }

  @override
  Widget build(BuildContext context) {
    final jc = context.watch<JournalController>();
    final parcelles = context.watch<ParcelleController>().parcelles;
    final unite = context.watch<AuthController>().utilisateur?.unite ?? UniteAffichage.heures;
    final noms = {for (final p in parcelles) p.id: p.nom};
    if (filtre != null && !noms.containsKey(filtre)) filtre = null;
    final liste = jc.interventions.where((i) => filtre == null || i.parcelleId == filtre).toList();

    Widget corps;
    if (!jc.charge && jc.erreur == null) {
      corps = ListView(children: const [SizedBox(height: 220), Center(child: CircularProgressIndicator())]);
    } else if (!jc.charge) {
      corps = MessageVide(icone: Icons.cloud_off, texte: jc.erreur!, bouton: t('Réessayer'), onPressed: _charger);
    } else if (jc.interventions.isEmpty) {
      corps = MessageVide(
        icone: Icons.menu_book,
        texte: t("Votre journal est vide.\nChaque « J'ai irrigué » y est noté automatiquement. Vous pouvez aussi noter vous-même une irrigation ou un apport d'engrais."),
        bouton: parcelles.isEmpty ? null : t('Noter une intervention'),
        onPressed: _editer,
      );
    } else {
      final elements = <Widget>[];
      DateTime? jourCourant;
      for (final i in liste) {
        if (jourCourant == null || ecartJours(i.date) != ecartJours(jourCourant)) {
          jourCourant = i.date;
          final titre = majuscule(formatJour(i.date));
          elements.add(TitreSection(ecartJours(i.date) >= -1 ? '$titre · ${formatDateLongue(i.date)}' : titre));
        }
        final nom = noms[i.parcelleId] ?? t('Parcelle supprimée');
        elements.add(_Ligne(
          intervention: i,
          nomParcelle: nom,
          unite: unite,
          onModifier: noms.containsKey(i.parcelleId) ? () => _editer(i) : null,
          onSupprimer: () => _supprimer(i, nom),
        ));
      }
      corps = ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          if (jc.erreur != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Bandeau(message: jc.erreur!)),
          _Bilan(interventions: liste),
          if (parcelles.length > 1)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(label: Text(t('Tout')), selected: filtre == null, onSelected: (_) => setState(() => filtre = null)),
                ),
                for (final p in parcelles)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(label: Text(p.nom), selected: filtre == p.id, onSelected: (_) => setState(() => filtre = p.id)),
                  ),
              ]),
            ),
          if (liste.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Text(t('Rien de noté pour cette parcelle.'), textAlign: TextAlign.center, style: const TextStyle(color: AgriColors.gris)),
            ),
          ...elements,
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(t('Journal')), backgroundColor: AgriColors.creme),
      floatingActionButton: parcelles.isEmpty || jc.interventions.isEmpty
          ? null
          : FloatingActionButton.extended(onPressed: _editer, icon: const Icon(Icons.edit_note), label: Text(t('Noter'))),
      body: RefreshIndicator(onRefresh: _charger, child: corps),
    );
  }
}

/// Totaux du mois en cours.
class _Bilan extends StatelessWidget {
  final List<Intervention> interventions;
  const _Bilan({required this.interventions});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final mois = interventions.where((i) => i.date.year == now.year && i.date.month == now.month);
    final eau = mois.where((i) => i.type == TypeIntervention.irrigation).fold<double>(0, (s, i) => s + i.volumeM3);
    final engrais = mois.where((i) => i.type == TypeIntervention.fertilisation).fold<double>(0, (s, i) => s + i.doseKg);
    Widget chiffre(String valeur, String legende, Color couleur) => Expanded(
          child: Column(children: [
            Text(valeur, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: couleur)),
            Text(legende, style: const TextStyle(color: AgriColors.gris, fontSize: 12), textAlign: TextAlign.center),
          ]),
        );
    return CarteAgri(
      couleur: const Color(0xFFEFF5E6),
      child: Column(children: [
        Text(majuscule(nomMois(now.month)), style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        Row(children: [
          chiffre('${mois.length}', t('interventions'), AgriColors.vert),
          chiffre('${formatNombre(eau, 0)} $uM3', t("d'eau apportée"), AgriColors.bleu),
          chiffre('${formatNombre(engrais, 0)} $uKg', t("d'engrais"), AgriColors.vertClair),
        ]),
      ]),
    );
  }
}

class _Ligne extends StatelessWidget {
  final Intervention intervention;
  final String nomParcelle;
  final UniteAffichage unite;
  final VoidCallback? onModifier;
  final VoidCallback onSupprimer;
  const _Ligne({required this.intervention, required this.nomParcelle, required this.unite, required this.onModifier, required this.onSupprimer});

  @override
  Widget build(BuildContext context) {
    final i = intervention;
    final irrigation = i.type == TypeIntervention.irrigation;
    final quantites = irrigation
        ? [if (i.dureeH != null) formatHeures(i.dureeH!), if (i.volumeM3 > 0) '${formatNombre(i.volumeM3, 0)} $uM3']
        : ['${formatNombre(i.doseKg, 0)} $uKg'];
    final detail = [irrigation ? t('Irrigation') : t('Engrais'), ...quantites].join(' · ');
    return CarteAgri(
      onTap: onModifier,
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 0, 8),
      child: Row(children: [
        CircleAvatar(
          backgroundColor: irrigation ? const Color(0xFFE3EEF8) : const Color(0xFFEFF5E6),
          child: Icon(irrigation ? Icons.water_drop : Icons.grass, color: irrigation ? AgriColors.bleu : AgriColors.vertClair),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(nomParcelle, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(detail, style: const TextStyle(color: AgriColors.gris)),
          ]),
        ),
        Text(formatHeure(i.date), style: const TextStyle(color: AgriColors.gris)),
        PopupMenuButton<String>(
          tooltip: t('Options'),
          onSelected: (v) => v == 'modifier' ? onModifier?.call() : onSupprimer(),
          itemBuilder: (_) => [
            if (onModifier != null)
              PopupMenuItem(value: 'modifier', child: Row(children: [const Icon(Icons.edit_outlined), const SizedBox(width: 12), Text(t('Modifier'))])),
            PopupMenuItem(value: 'supprimer', child: Row(children: [const Icon(Icons.delete_outline), const SizedBox(width: 12), Text(t('Supprimer'))])),
          ],
        ),
      ]),
    );
  }
}

/// Feuille « Noter une intervention » (ou la modifier) : irrigation ou engrais.
class FeuilleIntervention extends StatefulWidget {
  final String? parcelleInitiale;
  final Intervention? existante;
  const FeuilleIntervention({super.key, this.parcelleInitiale, this.existante});
  @override
  State<FeuilleIntervention> createState() => _FeuilleInterventionState();
}

class _FeuilleInterventionState extends State<FeuilleIntervention> {
  static const _quand = ["Aujourd'hui", 'Hier', 'Avant-hier'];
  late TypeIntervention type;
  late String parcelleId;
  int quand = 0;
  final quantite = TextEditingController();
  String? errQuantite;
  bool enregistrement = false;

  bool get _modification => widget.existante != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existante;
    final parcelles = context.read<ParcelleController>().parcelles;
    type = e?.type ?? TypeIntervention.irrigation;
    parcelleId = e?.parcelleId ?? widget.parcelleInitiale ?? parcelles.first.id;
    if (e != null) {
      final irrigation = e.type == TypeIntervention.irrigation;
      final v = !irrigation ? e.doseKg : (_enHeures && e.dureeH != null ? e.dureeH! : e.volumeM3);
      quantite.text = formatNombre(v, 2);
    }
  }

  @override
  void dispose() {
    quantite.dispose();
    super.dispose();
  }

  Parcelle get _parcelle => context.read<ParcelleController>().parcelles.firstWhere((p) => p.id == parcelleId);

  /// Irrigation : en heures si la pompe est connue (plus parlant), sinon en m³.
  bool get _enHeures => type == TypeIntervention.irrigation && _parcelle.debitPompeM3h > 0;

  Future<void> _enregistrer() async {
    final v = double.tryParse(quantite.text.trim().replaceAll(',', '.'));
    if (v == null || v <= 0 || v > 100000) {
      setState(() => errQuantite = t('Indiquez une quantité supérieure à 0.'));
      return;
    }
    final p = _parcelle;
    final irrigation = type == TypeIntervention.irrigation;
    final date = widget.existante?.date ?? DateTime.now().subtract(Duration(days: quand));
    final i = Intervention(
      id: widget.existante?.id ?? '',
      parcelleId: p.id,
      type: type,
      date: date,
      dureeH: _enHeures ? v : null,
      volumeM3: !irrigation ? 0 : (_enHeures ? v * p.debitPompeM3h : v),
      doseKg: irrigation ? 0 : v,
    );
    setState(() => enregistrement = true);
    final uid = context.read<AuthController>().utilisateur!.id;
    final reco = context.read<RecommandationController>();
    final journal = context.read<JournalController>();
    final err = _modification ? await journal.modifier(uid, i) : await journal.ajouter(uid, i);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        enregistrement = false;
        errQuantite = err;
      });
      return;
    }
    // Une irrigation récente remet le sol à niveau : les conseils sont recalculés.
    if (!_modification && irrigation && quand <= 1) await reco.irrigationNotee(uid, p);
    if (!mounted) return;
    Navigator.pop(
      context,
      _modification ? t('Journal mis à jour.') : (irrigation ? t('Irrigation notée dans le journal.') : t("Apport d'engrais noté dans le journal.")),
    );
  }

  @override
  Widget build(BuildContext context) {
    final parcelles = context.watch<ParcelleController>().parcelles;
    final irrigation = type == TypeIntervention.irrigation;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_modification ? t("Modifier l'intervention") : t('Noter une intervention'),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<TypeIntervention>(
              segments: [
                ButtonSegment(value: TypeIntervention.irrigation, label: Text(t('Irrigation')), icon: const Icon(Icons.water_drop)),
                ButtonSegment(value: TypeIntervention.fertilisation, label: Text(t('Engrais')), icon: const Icon(Icons.grass)),
              ],
              selected: {type},
              onSelectionChanged: (s) => setState(() {
                type = s.first;
                errQuantite = null;
              }),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: parcelleId,
            isExpanded: true,
            decoration: InputDecoration(labelText: t('Parcelle')),
            items: [for (final p in parcelles) DropdownMenuItem(value: p.id, child: Text(p.nom))],
            onChanged: (v) => setState(() => parcelleId = v ?? parcelleId),
          ),
          if (!_modification) ...[
            const SizedBox(height: 16),
            Text(t('Quand ?'), style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (var i = 0; i < _quand.length; i++)
                ChoiceChip(label: Text(t(_quand[i])), selected: quand == i, onSelected: (_) => setState(() => quand = i)),
            ]),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: quantite,
            autofocus: !_modification,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: irrigation ? (_enHeures ? t('Durée de pompage') : t("Volume d'eau")) : t("Quantité d'engrais"),
              suffixText: irrigation ? (_enHeures ? t('heures') : uM3) : uKg,
              helperText: _enHeures ? t('Exemple : 1,5 pour 1 h 30') : null,
              errorText: errQuantite,
            ),
            onChanged: (_) => setState(() => errQuantite = null),
            onSubmitted: (_) => _enregistrer(),
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: enregistrement ? null : _enregistrer, child: enregistrement ? const Rouage() : Text(t('Enregistrer'))),
        ]),
      ),
    );
  }
}
