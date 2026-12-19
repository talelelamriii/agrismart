import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/journal_controller.dart';
import '../controllers/parcelle_controller.dart';
import '../controllers/recommandation_controller.dart';
import '../controllers/reglages_controller.dart';
import '../models/agriculteur.dart';
import '../models/enums.dart';
import 'economies_screen.dart';
import 'expert_screen.dart';
import 'theme.dart';

class ProfilScreen extends StatelessWidget {
  const ProfilScreen({super.key});

  Future<void> _enregistrer(BuildContext context, Agriculteur nouveau, String confirmation) async {
    final messenger = ScaffoldMessenger.of(context);
    final err = await context.read<AuthController>().mettreAJourProfil(nouveau);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(err ?? confirmation)));
  }

  Future<void> _modifierTexte(BuildContext context,
      {required String titre, required String valeur, required TextInputType clavier, required Agriculteur Function(String) appliquer}) async {
    final res = await showDialog<String>(
      context: context,
      builder: (_) => DialogueTexte(titre: titre, valeur: valeur, clavier: clavier),
    );
    if (res == null || res == valeur || !context.mounted) return;
    await _enregistrer(context, appliquer(res), t('Profil mis à jour.'));
  }

  Future<void> _choisirGouvernorat(BuildContext context, Agriculteur u) async {
    final g = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(c).size.height * 0.6,
          child: ListView(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(t('Votre gouvernorat'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            for (final nom in coordonneesGouvernorats.keys)
              ListTile(
                title: Text(t(nom)),
                trailing: nom == u.gouvernorat ? const Icon(Icons.check, color: AgriColors.vert) : null,
                onTap: () => Navigator.pop(c, nom),
              ),
          ]),
        ),
      ),
    );
    if (g == null || g == u.gouvernorat || !context.mounted) return;
    await _enregistrer(context, u.copie(gouvernorat: g), t('Gouvernorat mis à jour. Il servira pour vos prochaines parcelles.'));
  }

  Future<void> _heureNotification(BuildContext context) async {
    final reglages = context.read<ReglagesController>();
    final actuelle = reglages.heureNotification;
    final choix = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: actuelle ~/ 60, minute: actuelle % 60),
      helpText: t('Heure du conseil du matin'),
      builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (choix != null) await reglages.changerHeureNotification(choix.hour * 60 + choix.minute);
  }

  Future<void> _changerLangue(BuildContext context, Agriculteur u, Langue l) async {
    if (l == langueActive) return;
    final auth = context.read<AuthController>();
    await context.read<ReglagesController>().choisirLangue(l);
    await auth.mettreAJourProfil(u.copie(langue: l));
  }

  Future<void> _motDePasse(BuildContext context, Agriculteur u) async {
    final auth = context.read<AuthController>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await auth.motDePasseOublie(u.email);
    messenger.showSnackBar(SnackBar(
      content: Text(ok ? t('Un lien pour changer votre mot de passe a été envoyé à {email}.', {'email': u.email}) : auth.erreur ?? t('Envoi impossible.')),
    ));
    auth.effacerMessages();
  }

  void _viderDonnees(BuildContext context) {
    context.read<ParcelleController>().vider();
    context.read<RecommandationController>().vider();
    context.read<JournalController>().vider();
  }

  Future<void> _deconnecter(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t('Se déconnecter ?')),
        content: Text(t('Vous pourrez vous reconnecter avec votre email et votre mot de passe.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('Annuler'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(t('Se déconnecter'))),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    _viderDonnees(context);
    await context.read<AuthController>().deconnecter();
  }

  Future<void> _supprimerCompte(BuildContext context) async {
    final motDePasse = await showDialog<String>(context: context, builder: (_) => const _DialogueSuppression());
    if (motDePasse == null || !context.mounted) return;
    final auth = context.read<AuthController>();
    final messenger = ScaffoldMessenger.of(context);
    final parcelles = context.read<ParcelleController>();
    final conseils = context.read<RecommandationController>();
    final journal = context.read<JournalController>();
    final navigateur = Navigator.of(context);
    // Fenêtre d'attente : la suppression prend quelques secondes (vérification, effacement, compte).
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 20),
            Expanded(child: Text(t('Suppression du compte en cours…'))),
          ]),
        ),
      ),
    );
    final err = await auth.supprimerCompte(motDePasse);
    navigateur.pop(); // ferme la fenêtre d'attente
    if (err != null) {
      messenger.showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    parcelles.vider();
    conseils.vider();
    journal.vider();
  }

  @override
  Widget build(BuildContext context) {
    final u = context.watch<AuthController>().utilisateur;
    if (u == null) return const Scaffold();
    final reglages = context.watch<ReglagesController>();
    final parcelles = context.watch<ParcelleController>().parcelles;
    final nbInterventions = context.watch<JournalController>().interventions.length;
    final surface = parcelles.fold<double>(0, (s, p) => s + p.surfaceHa);
    final heure = reglages.heureNotification;
    final heureTexte = '${(heure ~/ 60).toString().padLeft(2, '0')}:${(heure % 60).toString().padLeft(2, '0')}';

    Widget stat(String valeur, String legende) => Expanded(
          child: Column(children: [
            Text(valeur, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AgriColors.vert)),
            Text(legende, style: const TextStyle(color: AgriColors.gris, fontSize: 12)),
          ]),
        );
    Widget aide(String texte) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(texte, style: const TextStyle(color: AgriColors.gris, fontSize: 12)),
        );

    return Scaffold(
      appBar: AppBar(title: Text(t('Profil')), backgroundColor: AgriColors.creme),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          CarteAgri(
            child: Row(children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: AgriColors.vert,
                child: Text(u.initiales, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(u.nomComplet, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text(u.email, style: const TextStyle(color: AgriColors.gris), textDirection: TextDirection.ltr),
                  if (u.estExpert)
                    Text(t('Expert agronome'), style: const TextStyle(color: AgriColors.orange, fontWeight: FontWeight.w600)),
                ]),
              ),
            ]),
          ),
          CarteAgri(
            child: Row(children: [
              stat('${parcelles.length}', parcelles.length > 1 ? t('parcelles') : t('parcelle')),
              stat('${formatNombre(surface)} $uHa', t('cultivés')),
              stat('$nbInterventions', t('au journal')),
            ]),
          ),
          CarteAgri(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.savings_outlined, color: AgriColors.vert),
              title: Text(t('Mes économies')),
              subtitle: Text(u.pratiqueM3Semaine > 0
                  ? t('Pratique habituelle : {m3} m³ par semaine', {'m3': formatNombre(u.pratiqueM3Semaine, 0)})
                  : t('Comparez avec votre pratique habituelle')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EconomiesScreen())),
            ),
          ),
          TitreSection(t('Mes informations')),
          CarteAgri(
            padding: EdgeInsets.zero,
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(t('Nom')),
                subtitle: Text(u.nomComplet),
                trailing: const Icon(Icons.edit_outlined, size: 20),
                onTap: () => _modifierTexte(context,
                    titre: t('Votre nom'), valeur: u.nomComplet, clavier: TextInputType.name, appliquer: (v) => u.copie(nomComplet: v)),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: Text(t('Téléphone')),
                subtitle: Text(u.telephone.isEmpty ? t('Non renseigné') : u.telephone, textDirection: TextDirection.ltr),
                trailing: const Icon(Icons.edit_outlined, size: 20),
                onTap: () => _modifierTexte(context,
                    titre: t('Votre téléphone'), valeur: u.telephone, clavier: TextInputType.phone, appliquer: (v) => u.copie(telephone: v)),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.place_outlined),
                title: Text(t('Gouvernorat')),
                subtitle: Text(t(u.gouvernorat)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _choisirGouvernorat(context, u),
              ),
            ]),
          ),
          TitreSection(t('Notifications')),
          CarteAgri(
            padding: EdgeInsets.zero,
            child: Column(children: [
              SwitchListTile(
                secondary: const Icon(Icons.notifications_outlined),
                title: Text(t('Conseil du matin')),
                subtitle: Text(t('Quand irriguer, engrais et alertes météo')),
                value: reglages.notificationsActives,
                onChanged: reglages.activerNotifications,
              ),
              const Divider(height: 1),
              ListTile(
                enabled: reglages.notificationsActives,
                leading: const Icon(Icons.schedule),
                title: Text(t('Heure des notifications')),
                subtitle: Text(t('Les alertes urgentes arrivent la veille à 18 h.')),
                trailing: Text(heureTexte, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                onTap: () => _heureNotification(context),
              ),
            ]),
          ),
          TitreSection(t('Affichage')),
          CarteAgri(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('Langue')),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<Langue>(
                  segments: const [
                    ButtonSegment(value: Langue.fr, label: Text('Français')),
                    ButtonSegment(value: Langue.ar, label: Text('العربية')),
                  ],
                  selected: {langueActive},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => _changerLangue(context, u, s.first),
                ),
              ),
              const SizedBox(height: 16),
              Text(t("Afficher l'irrigation en")),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<UniteAffichage>(
                  segments: [
                    ButtonSegment(value: UniteAffichage.heures, label: Text(t('Heures'))),
                    ButtonSegment(value: UniteAffichage.m3, label: Text(uM3)),
                    ButtonSegment(value: UniteAffichage.mm, label: Text(uMm)),
                  ],
                  selected: {u.unite},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => _enregistrer(context, u.copie(unite: s.first), t('Unité mise à jour.')),
                ),
              ),
              aide(t("Les heures demandent le débit de la pompe ; sinon les m³ s'affichent.")),
            ]),
          ),
          if (u.estExpert) ...[
            TitreSection(t('Expert agronome')),
            CarteAgri(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.science_outlined, color: AgriColors.orange),
                title: Text(t('Référentiel agronomique')),
                subtitle: Text(t('Coefficients Kc, doses d’engrais, règles de calcul')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpertScreen())),
              ),
            ),
          ],
          TitreSection(t('Compte')),
          CarteAgri(
            padding: EdgeInsets.zero,
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.lock_reset),
                title: Text(t('Changer de mot de passe')),
                subtitle: Text(t('Un lien vous sera envoyé par email')),
                onTap: () => _motDePasse(context, u),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout),
                title: Text(t('Se déconnecter')),
                onTap: () => _deconnecter(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.delete_forever_outlined, color: AgriColors.rouge),
                title: Text(t('Supprimer mon compte'), style: const TextStyle(color: AgriColors.rouge)),
                subtitle: Text(t('Efface définitivement vos parcelles et votre journal')),
                onTap: () => _supprimerCompte(context),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          Center(child: Text(t('AgriSmart · version {v}', {'v': '1.0'}), style: const TextStyle(color: AgriColors.gris, fontSize: 12))),
        ],
      ),
    );
  }
}

/// Petite fenêtre de saisie (garde son propre champ de texte).
class DialogueTexte extends StatefulWidget {
  final String titre, valeur;
  final TextInputType clavier;
  final String? suffixe;
  final String? aide;
  const DialogueTexte({super.key, required this.titre, required this.valeur, required this.clavier, this.suffixe, this.aide});
  @override
  State<DialogueTexte> createState() => _DialogueTexteState();
}

class _DialogueTexteState extends State<DialogueTexte> {
  late final controleur = TextEditingController(text: widget.valeur);
  String? erreur;

  @override
  void dispose() {
    controleur.dispose();
    super.dispose();
  }

  void _valider() {
    final v = controleur.text.trim();
    if (widget.clavier == TextInputType.name && v.isEmpty) {
      setState(() => erreur = t('Le nom ne peut pas être vide.'));
      return;
    }
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.titre),
        content: TextField(
          controller: controleur,
          autofocus: true,
          keyboardType: widget.clavier,
          textCapitalization: widget.clavier == TextInputType.name ? TextCapitalization.words : TextCapitalization.none,
          decoration: InputDecoration(errorText: erreur, suffixText: widget.suffixe, helperText: widget.aide, helperMaxLines: 3),
          onChanged: (_) => setState(() => erreur = null),
          onSubmitted: (_) => _valider(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(t('Annuler'))),
          TextButton(onPressed: _valider, child: Text(t('Enregistrer'))),
        ],
      );
}

/// Confirmation de suppression du compte : le mot de passe est redemandé.
class _DialogueSuppression extends StatefulWidget {
  const _DialogueSuppression();
  @override
  State<_DialogueSuppression> createState() => _DialogueSuppressionState();
}

class _DialogueSuppressionState extends State<_DialogueSuppression> {
  final mdp = TextEditingController();
  bool vide = true;

  @override
  void dispose() {
    mdp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(t('Supprimer votre compte ?')),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('Vos parcelles, votre journal et votre profil seront effacés. Cette action est définitive.')),
          const SizedBox(height: 16),
          TextField(
            controller: mdp,
            obscureText: true,
            autofocus: true,
            decoration: InputDecoration(labelText: t('Votre mot de passe, pour confirmer')),
            onChanged: (v) => setState(() => vide = v.isEmpty),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(t('Annuler'))),
          TextButton(
            onPressed: vide ? null : () => Navigator.pop(context, mdp.text),
            style: TextButton.styleFrom(foregroundColor: AgriColors.rouge),
            child: Text(t('Supprimer définitivement')),
          ),
        ],
      );
}
