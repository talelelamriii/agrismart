import 'enums.dart';

class PlanFertilisation {
  final String codeCulture;
  final StadeCulture stade;
  final String engrais;
  final double doseKgHa;

  /// Nombre de jours conseillé avant l'apport, si la météo le permet.
  final int delaiJours;

  const PlanFertilisation({
    required this.codeCulture,
    required this.stade,
    required this.engrais,
    required this.doseKgHa,
    required this.delaiJours,
  });
}
