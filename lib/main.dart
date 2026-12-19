import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'controllers/assistant_controller.dart';
import 'controllers/auth_controller.dart';
import 'controllers/journal_controller.dart';
import 'controllers/parcelle_controller.dart';
import 'controllers/recommandation_controller.dart';
import 'controllers/reglages_controller.dart';
import 'firebase_options.dart'; // généré par « flutterfire configure »
import 'repositories/intervention_repository.dart';
import 'repositories/parcelle_repository.dart';
import 'services/assistant_service.dart';
import 'services/auth_service.dart';
import 'services/meteo_service.dart';
import 'services/moteur_agronomique.dart';
import 'services/notification_service.dart';
import 'services/rappel_service.dart';
import 'views/accueil_shell.dart';
import 'views/langue_screen.dart';
import 'views/login_screen.dart';
import 'views/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('AgriSmart : démarrage de Firebase…');
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('AgriSmart : lecture des réglages…');
  final prefs = await SharedPreferences.getInstance();
  debugPrint('AgriSmart : affichage de l’application.');
  // Les notifications démarrent en arrière-plan : elles ne doivent jamais bloquer l'écran.
  unawaited(RappelService.instance.initialiser().timeout(const Duration(seconds: 10), onTimeout: () {
    debugPrint('AgriSmart : notifications trop lentes à démarrer, ignorées pour cette session.');
  }));
  final parcelles = ParcelleRepository();
  final interventions = InterventionRepository();
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ReglagesController(prefs)),
      ChangeNotifierProvider(create: (_) => AuthController(AuthService(), NotificationService()), lazy: false),
      ChangeNotifierProvider(create: (_) => ParcelleController(parcelles)),
      ChangeNotifierProvider(
        create: (_) => RecommandationController(const MoteurAgronomique(), MeteoService(null, prefs), interventions, parcelles),
      ),
      ChangeNotifierProvider(create: (_) => JournalController(interventions)),
      ChangeNotifierProvider(create: (_) => AssistantController(AssistantService())),
    ],
    child: const AgriSmartApp(),
  ));
}

class AgriSmartApp extends StatelessWidget {
  const AgriSmartApp({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final reglages = context.watch<ReglagesController>();
    final langue = reglages.langue;
    final Widget ecran = !auth.sessionVerifiee
        ? const _Demarrage()
        : auth.connecte
            ? const AccueilShell()
            : reglages.langueChoisie == null
                ? const LangueScreen()
                : const LoginScreen();
    return MaterialApp(
      // Changer de langue reconstruit toute l'interface (textes et sens de lecture).
      key: ValueKey(langue),
      title: 'AgriSmart',
      debugShowCheckedModeBanner: false,
      theme: agriTheme(),
      locale: Locale(langue.name),
      supportedLocales: const [Locale('fr'), Locale('ar')],
      // Textes système (boutons, sélecteur d'heure) en français ou en arabe, de droite à gauche en arabe.
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: KeyedSubtree(key: ValueKey(ecran.runtimeType), child: ecran),
      ),
    );
  }
}

/// Affiché une fraction de seconde, le temps de retrouver la session enregistrée.
class _Demarrage extends StatelessWidget {
  const _Demarrage();
  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.water_drop, size: 64, color: AgriColors.vert),
            SizedBox(height: 12),
            Text('AgriSmart', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AgriColors.vert)),
            SizedBox(height: 24),
            CircularProgressIndicator(),
          ]),
        ),
      );
}
