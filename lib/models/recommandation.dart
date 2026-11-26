import 'enums.dart';

class Recommandation {
  final String parcelleId;
  final TypeIntervention type;
  final DateTime datePrevue;
  final double hauteurMm;
  final double volumeM3;

  /// Durée de pompage en heures, null si le débit de la pompe est inconnu.
  final double? dureeH;
  final double doseKg;
  final String engrais;
  final List<String> explication;
  StatutRecommandation statut;

  Recommandation({
    required this.parcelleId,
    required this.type,
    required this.datePrevue,
    this.hauteurMm = 0,
    this.volumeM3 = 0,
    this.dureeH,
    this.doseKg = 0,
    this.engrais = '',
    this.explication = const [],
    this.statut = StatutRecommandation.proposee,
  });
}
