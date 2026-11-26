import 'package:material_ui/material_ui.dart';

/// Charte AgriSmart : vert = actions et cultures, bleu = eau, orange = alertes.
class AgriColors {
  static const vert = Color(0xFF2E6237);
  static const bleu = Color(0xFF2685E6);
  static const orange = Color(0xFFD9822B);
  static const vertClair = Color(0xFF8EB341);
  static const creme = Color(0xFFF8F4E9);
}

ThemeData agriTheme() => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: AgriColors.vert, primary: AgriColors.vert, secondary: AgriColors.bleu),
      scaffoldBackgroundColor: AgriColors.creme,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

/// 1.83 h -> « 1 h 50 ».
String formatHeures(double h) {
  var minutes = ((h * 60) / 5).round() * 5;
  if (minutes < 5) minutes = 5;
  final hh = minutes ~/ 60, mm = minutes % 60;
  if (hh == 0) return '$mm min';
  return mm == 0 ? '$hh h' : '$hh h ${mm.toString().padLeft(2, '0')}';
}

const coordonneesGouvernorats = {
  'Nabeul (Cap Bon)': (36.68, 10.58, 'Menzel Bouzelfa'),
  'Sfax': (34.74, 10.76, 'Sfax'),
  'Kairouan': (35.68, 10.10, 'Kairouan'),
  'Sidi Bouzid': (35.04, 9.48, 'Sidi Bouzid'),
};
