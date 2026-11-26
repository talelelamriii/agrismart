class PrevisionMeteo {
  final DateTime date;
  final double tempMax;
  final double pluieMm;
  final double et0Mm;
  final double ventKmh;

  const PrevisionMeteo({
    required this.date,
    required this.tempMax,
    required this.pluieMm,
    required this.et0Mm,
    this.ventKmh = 0,
  });

  /// Sirocco : forte chaleur avec vent chaud.
  bool get estSirocco => tempMax >= 40;
}
