import 'package:material_ui/material_ui.dart';

import '../data/referentiel.dart';
import '../l10n/l10n.dart';
import '../models/enums.dart';
import '../models/prevision_meteo.dart';

export '../data/gouvernorats.dart';
export '../l10n/l10n.dart';

/// Charte AgriSmart : vert = actions et cultures, bleu = eau, orange = alertes.
class AgriColors {
  static const vert = Color(0xFF2E6237);
  static const bleu = Color(0xFF2685E6);
  static const orange = Color(0xFFD9822B);
  static const vertClair = Color(0xFF8EB341);
  static const creme = Color(0xFFF8F4E9);
  static const gris = Color(0xFF6B7468);
  static const bordure = Color(0xFFE4DDCB);
  static const rouge = Color(0xFFB3261E);
}

ThemeData agriTheme() => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: AgriColors.vert, primary: AgriColors.vert, secondary: AgriColors.bleu),
      scaffoldBackgroundColor: AgriColors.creme,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );

// ---------- Formats français ----------

/// 1.83 h -> « 1 h 50 » (« 1 س 50 » en arabe).
String formatHeures(double h) {
  var minutes = ((h * 60) / 5).round() * 5;
  if (minutes < 5) minutes = 5;
  final hh = minutes ~/ 60, mm = minutes % 60;
  final uh = estArabe ? 'س' : 'h';
  if (hh == 0) return estArabe ? '$mm دق' : '$mm min';
  return mm == 0 ? '$hh $uh' : '$hh $uh ${mm.toString().padLeft(2, '0')}';
}

/// 1.5 -> « 1,5 » ; 2.0 -> « 2 ».
String formatNombre(double v, [int decimales = 1]) {
  var s = v.toStringAsFixed(decimales);
  if (s.contains('.')) s = s.replaceFirst(RegExp(r'\.?0+$'), '');
  return s.replaceAll('.', ',');
}

/// Unités traduites.
String get uM3 => t('m³');
String get uMm => t('mm');
String get uHa => t('ha');
String get uKg => t('kg');

int ecartJours(DateTime d) {
  final a = DateTime(d.year, d.month, d.day);
  final n = DateTime.now();
  return (a.difference(DateTime(n.year, n.month, n.day)).inHours / 24).round();
}

String formatDateLongue(DateTime d) => '${nomJour(d)} ${d.day} ${nomMois(d.month)}';

/// « aujourd'hui », « demain », « hier » ou « jeudi 3 décembre ».
String formatJour(DateTime d) => switch (ecartJours(d)) {
      0 => t("aujourd'hui"),
      1 => t('demain'),
      -1 => t('hier'),
      _ => formatDateLongue(d),
    };

/// « Auj. », « Dem. » ou « Jeu. 3 ».
String jourCourt(DateTime d) {
  final e = ecartJours(d);
  if (e == 0) return t('Auj.');
  if (e == 1) return t('Dem.');
  final j = nomJour(d);
  if (estArabe) return '$j ${d.day}';
  return '${j[0].toUpperCase()}${j.substring(1, 3)}. ${d.day}';
}

String majuscule(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String texteProchaine(int? jours) {
  if (jours == null) return t("Pas d'irrigation prévue dans les 7 prochains jours.");
  if (jours == 1) return t('Prochaine irrigation : demain.');
  return t('Prochaine irrigation dans {n} jours.', {'n': jours});
}

String formatHeure(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// Quantité d'eau dans l'unité choisie au profil (heures si le débit de la pompe est connu).
String quantiteIrrigation({required double volumeM3, required double hauteurMm, double? dureeH, UniteAffichage unite = UniteAffichage.heures}) =>
    switch (unite) {
      UniteAffichage.heures when dureeH != null => formatHeures(dureeH),
      UniteAffichage.mm => '${formatNombre(hauteurMm, 0)} $uMm',
      _ => '${formatNombre(volumeM3, 0)} $uM3',
    };

/// Les autres unités, en complément : « 208 m³ · 21 mm ».
String detailsIrrigation({required double volumeM3, required double hauteurMm, double? dureeH, UniteAffichage unite = UniteAffichage.heures}) {
  final principale = quantiteIrrigation(volumeM3: volumeM3, hauteurMm: hauteurMm, dureeH: dureeH, unite: unite);
  return [
    if (dureeH != null) t('{duree} de pompage', {'duree': formatHeures(dureeH)}),
    '${formatNombre(volumeM3, 0)} $uM3',
    '${formatNombre(hauteurMm, 0)} $uMm',
  ].where((t) => !t.startsWith(principale)).join(' · ');
}

/// Icône et couleur du temps du jour.
(IconData, Color) iconeMeteo(PrevisionMeteo j) => j.estSirocco
    ? (Icons.local_fire_department, AgriColors.orange)
    : j.pluieMm >= 1
        ? (Icons.water_drop, AgriColors.bleu)
        : (Icons.wb_sunny, const Color(0xFFE0A800));

// ---------- Composants communs ----------

/// Message d'erreur (rouge) ou de confirmation (vert), lu par les lecteurs d'écran.
class Bandeau extends StatelessWidget {
  final String message;
  final bool erreur;
  final Widget? action;
  const Bandeau({super.key, required this.message, this.erreur = true, this.action});

  @override
  Widget build(BuildContext context) {
    final couleur = erreur ? AgriColors.rouge : AgriColors.vert;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        decoration: BoxDecoration(
          color: erreur ? const Color(0xFFFDECEA) : const Color(0xFFE8F3E9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: erreur ? const Color(0xFFEDB7B0) : const Color(0xFFB5D6BA)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(erreur ? Icons.error_outline : Icons.check_circle_outline, color: couleur, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(message, style: TextStyle(color: couleur, fontWeight: FontWeight.w600))),
          ]),
          if (action != null) Align(alignment: AlignmentDirectional.centerEnd, child: action!) else const SizedBox(height: 4),
        ]),
      ),
    );
  }
}

/// Carte blanche arrondie, cliquable si [onTap] est fourni.
class CarteAgri extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color couleur;
  final EdgeInsetsGeometry padding;
  const CarteAgri({super.key, required this.child, this.onTap, this.couleur = Colors.white, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: couleur,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AgriColors.bordure)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
        ),
      );
}

/// Jauge de la réserve d'eau du sol (orange sous le seuil d'irrigation).
class JaugeReserve extends StatelessWidget {
  final double reserve;
  const JaugeReserve({super.key, required this.reserve});

  @override
  Widget build(BuildContext context) {
    final bas = reserve < Referentiel.seuilReserve;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(t("Réserve d'eau du sol"), style: const TextStyle(color: AgriColors.gris)),
        const Spacer(),
        Text('${(reserve * 100).round()} %', style: TextStyle(fontWeight: FontWeight.bold, color: bas ? AgriColors.orange : AgriColors.bleu)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(
          value: reserve.clamp(0.0, 1.0),
          minHeight: 8,
          color: bas ? AgriColors.orange : AgriColors.bleu,
          backgroundColor: const Color(0xFFE3EEF8),
        ),
      ),
    ]);
  }
}

/// Petit indicateur de chargement pour les boutons.
class Rouage extends StatelessWidget {
  final Color couleur;
  const Rouage({super.key, this.couleur = AgriColors.vert});
  @override
  Widget build(BuildContext context) =>
      SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: couleur));
}

/// Message centré (liste vide, erreur) avec un bouton d'action ; défilable pour « tirer pour actualiser ».
class MessageVide extends StatelessWidget {
  final IconData icone;
  final String texte;
  final String? bouton;
  final VoidCallback? onPressed;
  const MessageVide({super.key, required this.icone, required this.texte, this.bouton, this.onPressed});

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(32),
        children: [
          const SizedBox(height: 100),
          Icon(icone, size: 72, color: AgriColors.vertClair),
          const SizedBox(height: 16),
          Text(texte, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
          if (bouton != null) ...[
            const SizedBox(height: 24),
            FilledButton(onPressed: onPressed, child: Text(bouton!)),
          ],
        ],
      );
}

/// Titre de section au-dessus d'un groupe de cartes.
class TitreSection extends StatelessWidget {
  final String texte;
  const TitreSection(this.texte, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(4, 12, 4, 8),
        child: Text(texte, style: const TextStyle(fontWeight: FontWeight.bold, color: AgriColors.vert, fontSize: 15)),
      );
}
