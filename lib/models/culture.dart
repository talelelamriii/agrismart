import 'enums.dart';

/// Culture du référentiel, tenue à jour par l'expert agronome.
/// Les coefficients Kc suivent le bulletin FAO-56.
class Culture {
  final String code;
  final String nom;
  final double kcInitial;
  final double kcMilieu;
  final double kcFin;

  /// Durée des 4 stades en jours (initial, développement, mi-saison, fin).
  /// Vide pour une culture pérenne (olivier, agrumes) : Kc de mi-saison toute l'année.
  final List<int> dureesStades;

  const Culture({
    required this.code,
    required this.nom,
    required this.kcInitial,
    required this.kcMilieu,
    required this.kcFin,
    this.dureesStades = const [],
  });

  StadeCulture stade(int joursDepuisPlantation) {
    if (dureesStades.length != 4) return StadeCulture.miSaison;
    var limite = 0;
    for (var i = 0; i < 4; i++) {
      limite += dureesStades[i];
      if (joursDepuisPlantation < limite) return StadeCulture.values[i];
    }
    return StadeCulture.fin;
  }

  /// Kc du jour : constant aux stades initial et mi-saison,
  /// interpolé linéairement pendant le développement et la fin de cycle.
  double kcAuJour(int jours) {
    if (dureesStades.length != 4) return kcMilieu;
    final d = dureesStades;
    if (jours < d[0]) return kcInitial;
    if (jours < d[0] + d[1]) {
      return kcInitial + (kcMilieu - kcInitial) * (jours - d[0]) / d[1];
    }
    if (jours < d[0] + d[1] + d[2]) return kcMilieu;
    final j = (jours - d[0] - d[1] - d[2]).clamp(0, d[3]);
    return kcMilieu + (kcFin - kcMilieu) * j / d[3];
  }

  factory Culture.fromMap(Map<String, dynamic> m) => Culture(
        code: m['code'] as String,
        nom: m['nom'] as String,
        kcInitial: (m['kcInitial'] as num).toDouble(),
        kcMilieu: (m['kcMilieu'] as num).toDouble(),
        kcFin: (m['kcFin'] as num).toDouble(),
        dureesStades: List<int>.from(m['dureesStades'] ?? const []),
      );

  Map<String, dynamic> toMap() => {
        'code': code,
        'nom': nom,
        'kcInitial': kcInitial,
        'kcMilieu': kcMilieu,
        'kcFin': kcFin,
        'dureesStades': dureesStades,
      };
}
