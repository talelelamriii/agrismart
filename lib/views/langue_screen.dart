import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/reglages_controller.dart';
import '../models/enums.dart';
import 'theme.dart';

/// Premier lancement : choix de la langue (français ou arabe).
class LangueScreen extends StatelessWidget {
  const LangueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final reglages = context.read<ReglagesController>();
    Widget bouton(String libelle, Langue l) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            icon: const Icon(Icons.language),
            label: Text(libelle),
            onPressed: () => reglages.choisirLangue(l),
          ),
        );
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                const Spacer(),
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(color: AgriColors.vert, borderRadius: BorderRadius.circular(24)),
                  child: const Icon(Icons.water_drop_outlined, color: Colors.white, size: 48),
                ),
                const SizedBox(height: 16),
                const Text('AgriSmart', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AgriColors.vert)),
                const SizedBox(height: 8),
                const Text('Irriguez et fertilisez au bon moment, parcelle par parcelle.',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: AgriColors.gris)),
                const SizedBox(height: 4),
                const Text('اسقِ وسمّد في الوقت المناسب، قطعةً بقطعة.',
                    textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: TextStyle(fontSize: 16, color: AgriColors.gris)),
                const Spacer(),
                const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text('CHOISISSEZ VOTRE LANGUE · اختر لغتك',
                        style: TextStyle(fontWeight: FontWeight.bold, color: AgriColors.gris, letterSpacing: 0.5)),
                  ),
                ),
                bouton('Français', Langue.fr),
                bouton('العربية', Langue.ar),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
