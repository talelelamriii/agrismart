/// Irrigation programmée par le moteur pour un jour de la semaine (calendrier).
class IrrigationPrevue {
  /// 0 = aujourd'hui, 1 = demain…
  final int jour;
  final DateTime date;
  final double hauteurMm;
  final double volumeM3;
  final double? dureeH;

  const IrrigationPrevue({required this.jour, required this.date, required this.hauteurMm, required this.volumeM3, this.dureeH});
}
