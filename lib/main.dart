import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'controllers/auth_controller.dart';
import 'controllers/parcelle_controller.dart';
import 'controllers/recommandation_controller.dart';
import 'firebase_options.dart'; // généré par « flutterfire configure »
import 'repositories/intervention_repository.dart';
import 'repositories/parcelle_repository.dart';
import 'services/auth_service.dart';
import 'services/meteo_service.dart';
import 'services/moteur_agronomique.dart';
import 'services/notification_service.dart';
import 'views/dashboard_screen.dart';
import 'views/login_screen.dart';
import 'views/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final parcelles = ParcelleRepository();
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthController(AuthService(), NotificationService())),
      ChangeNotifierProvider(create: (_) => ParcelleController(parcelles)),
      ChangeNotifierProvider(create: (_) => RecommandationController(const MoteurAgronomique(), MeteoService(), InterventionRepository(), parcelles)),
    ],
    child: const AgriSmartApp(),
  ));
}

class AgriSmartApp extends StatelessWidget {
  const AgriSmartApp({super.key});

  @override
  Widget build(BuildContext context) {
    final connecte = context.watch<AuthController>().connecte;
    return MaterialApp(
      title: 'AgriSmart',
      debugShowCheckedModeBanner: false,
      theme: agriTheme(),
      home: connecte ? const DashboardScreen() : const LoginScreen(),
    );
  }
}
