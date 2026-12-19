import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/journal_controller.dart';
import '../controllers/parcelle_controller.dart';
import '../controllers/recommandation_controller.dart';
import '../controllers/reglages_controller.dart';
import '../services/rappel_service.dart';
import 'assistant_screen.dart';
import 'calendrier_screen.dart';
import 'conseil_screen.dart';
import 'dashboard_screen.dart';
import 'journal_screen.dart';
import 'profil_screen.dart';
import 'theme.dart';

/// Écran principal après connexion : 5 onglets en bas (accessibles au pouce).
class AccueilShell extends StatefulWidget {
  const AccueilShell({super.key});

  /// Permet à un autre écran d'ouvrir un onglet (ex. « Voir dans le calendrier »).
  static final ongletDemande = ValueNotifier<int?>(null);

  @override
  State<AccueilShell> createState() => _AccueilShellState();
}

class _AccueilShellState extends State<AccueilShell> {
  /// Gardé quand l'application est reconstruite (changement de langue).
  static int _dernierOnglet = 0;
  int onglet = _dernierOnglet;
  Timer? _attente;
  late final RecommandationController _conseils;
  late final ReglagesController _reglages;

  @override
  void initState() {
    super.initState();
    _conseils = context.read<RecommandationController>();
    _reglages = context.read<ReglagesController>();
    // Les notifications du matin sont reprogrammées dès que les conseils changent.
    _conseils.addListener(_reprogrammer);
    _reglages.addListener(_reprogrammer);
    AccueilShell.ongletDemande.addListener(_ongletDemande);
    RappelService.instance.surOuverture = _ouvrirDepuisNotification;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _chargerJournal();
      RappelService.instance.traiterOuvertureInitiale();
    });
  }

  @override
  void dispose() {
    _attente?.cancel();
    _conseils.removeListener(_reprogrammer);
    _reglages.removeListener(_reprogrammer);
    AccueilShell.ongletDemande.removeListener(_ongletDemande);
    // Au changement de langue, le nouvel écran s'est déjà inscrit : on ne l'efface pas.
    if (RappelService.instance.surOuverture == _ouvrirDepuisNotification) RappelService.instance.surOuverture = null;
    super.dispose();
  }

  void _changerOnglet(int i) {
    setState(() => onglet = _dernierOnglet = i);
    if (i == 2) _chargerJournal(); // le journal reflète le dernier « J'ai irrigué »
  }

  void _ongletDemande() {
    final i = AccueilShell.ongletDemande.value;
    if (i == null) return;
    AccueilShell.ongletDemande.value = null;
    _changerOnglet(i);
  }

  void _chargerJournal() {
    final uid = context.read<AuthController>().utilisateur?.id;
    if (uid != null) context.read<JournalController>().charger(uid);
  }

  void _reprogrammer() {
    _attente?.cancel();
    _attente = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      final user = context.read<AuthController>().utilisateur;
      if (user == null) return;
      RappelService.instance.planifierSemaine(
        parcelles: context.read<ParcelleController>().parcelles,
        conseils: _conseils,
        unite: user.unite,
        actives: _reglages.notificationsActives,
        heureMinutes: _reglages.heureNotification,
      );
    });
  }

  /// Toucher une notification ouvre le conseil de la parcelle concernée.
  void _ouvrirDepuisNotification(String? parcelleId) {
    if (!mounted) return;
    _changerOnglet(0);
    final pc = context.read<ParcelleController>();
    if (!pc.charge) {
      // Ouverture à froid : on attend que les parcelles soient lues.
      void attendre() {
        if (!pc.charge) return;
        pc.removeListener(attendre);
        _ouvrirDepuisNotification(parcelleId);
      }

      pc.addListener(attendre);
      return;
    }
    final p = pc.parcelles.where((x) => x.id == parcelleId).firstOrNull;
    if (p != null) Navigator.push(context, MaterialPageRoute(builder: (_) => ConseilScreen(parcelle: p)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(
          index: onglet,
          children: const [DashboardScreen(), CalendrierScreen(), JournalScreen(), AssistantScreen(), ProfilScreen()],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: onglet,
          onDestinationSelected: _changerOnglet,
          destinations: [
            NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: t('Accueil')),
            NavigationDestination(
                icon: const Icon(Icons.calendar_month_outlined), selectedIcon: const Icon(Icons.calendar_month), label: t('Calendrier')),
            NavigationDestination(icon: const Icon(Icons.menu_book_outlined), selectedIcon: const Icon(Icons.menu_book), label: t('Journal')),
            NavigationDestination(icon: const Icon(Icons.eco_outlined), selectedIcon: const Icon(Icons.eco), label: t('Assistant')),
            NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: t('Profil')),
          ],
        ),
      );
}
