import '../models/culture.dart';
import '../models/enums.dart';
import '../models/plan_fertilisation.dart';
import '../models/systeme_irrigation.dart';
import '../models/type_sol.dart';

/// Référentiel agronomique (FAO-56). Valeurs de départ ci-dessous ;
/// l'expert agronome peut les modifier depuis l'application (document Firestore
/// « referentiel/actuel »), elles remplacent alors celles-ci au démarrage.
class Referentiel {
  static Map<String, Culture> cultures = Map.of(_culturesDefaut);
  static List<PlanFertilisation> plansFertilisation = List.of(_plansDefaut);

  static const sols = <String, TypeSol>{
    'sable': TypeSol(code: 'sable', nom: 'Sableux', reserveUtileMm: 60),
    'limon': TypeSol(code: 'limon', nom: 'Limoneux', reserveUtileMm: 100),
    'argile': TypeSol(code: 'argile', nom: 'Argileux', reserveUtileMm: 140),
    'inconnu': TypeSol(code: 'inconnu', nom: 'Non précisé', reserveUtileMm: 90),
  };

  static const irrigations = <String, SystemeIrrigation>{
    'goutte': SystemeIrrigation(code: 'goutte', nom: 'Goutte-à-goutte', efficience: 0.9),
    'aspersion': SystemeIrrigation(code: 'aspersion', nom: 'Aspersion', efficience: 0.75),
    'gravitaire': SystemeIrrigation(code: 'gravitaire', nom: 'Gravitaire', efficience: 0.6),
  };

  /// Règles de recommandation (modifiables par l'expert agronome).
  static double seuilReserve = 0.45; // irriguer sous 45 % de réserve
  static double reserveApresIrrigation = 0.85;
  static double pluieAnnuleIrrigationMm = 5.0; // pluie prévue sous 48 h
  static double pluieForteMm = 10.0; // pas d'engrais avant une forte pluie
  static double partPluieEfficace = 0.8;

  static const _culturesDefaut = <String, Culture>{
    'tomate': Culture(code: 'tomate', nom: 'Tomate', kcInitial: 0.6, kcMilieu: 1.15, kcFin: 0.8, dureesStades: [30, 40, 45, 30]),
    'piment': Culture(code: 'piment', nom: 'Piment', kcInitial: 0.6, kcMilieu: 1.05, kcFin: 0.9, dureesStades: [30, 35, 40, 20]),
    'pdt': Culture(code: 'pdt', nom: 'Pomme de terre', kcInitial: 0.5, kcMilieu: 1.15, kcFin: 0.75, dureesStades: [25, 30, 45, 30]),
    'ble': Culture(code: 'ble', nom: 'Blé', kcInitial: 0.4, kcMilieu: 1.15, kcFin: 0.3, dureesStades: [30, 140, 40, 30]),
    'olivier': Culture(code: 'olivier', nom: 'Olivier', kcInitial: 0.65, kcMilieu: 0.65, kcFin: 0.65),
    'agrumes': Culture(code: 'agrumes', nom: 'Agrumes', kcInitial: 0.7, kcMilieu: 0.7, kcFin: 0.7),
  };

  static const _plansDefaut = <PlanFertilisation>[
    PlanFertilisation(codeCulture: 'tomate', stade: StadeCulture.miSaison, engrais: 'Engrais azoté (urée)', doseKgHa: 50, delaiJours: 4),
    PlanFertilisation(codeCulture: 'piment', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 40, delaiJours: 4),
    PlanFertilisation(codeCulture: 'pdt', stade: StadeCulture.developpement, engrais: 'Engrais NPK', doseKgHa: 45, delaiJours: 4),
    PlanFertilisation(codeCulture: 'ble', stade: StadeCulture.developpement, engrais: 'Ammonitrate', doseKgHa: 60, delaiJours: 3),
    PlanFertilisation(codeCulture: 'olivier', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 30, delaiJours: 12),
    PlanFertilisation(codeCulture: 'agrumes', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 35, delaiJours: 5),
  ];

  /// Revient aux valeurs de départ (tests, ou bouton « Valeurs FAO-56 » de l'expert).
  static void reinitialiser() {
    cultures = Map.of(_culturesDefaut);
    plansFertilisation = List.of(_plansDefaut);
    seuilReserve = 0.45;
    reserveApresIrrigation = 0.85;
    pluieAnnuleIrrigationMm = 5.0;
    pluieForteMm = 10.0;
    partPluieEfficace = 0.8;
  }

  /// Document Firestore « referentiel/actuel ».
  static Map<String, dynamic> versMap() => {
        'cultures': {for (final c in cultures.values) c.code: c.toMap()},
        'doses': {for (final p in plansFertilisation) p.codeCulture: p.doseKgHa},
        'regles': {
          'seuilReserve': seuilReserve,
          'reserveApresIrrigation': reserveApresIrrigation,
          'pluieAnnuleIrrigationMm': pluieAnnuleIrrigationMm,
          'pluieForteMm': pluieForteMm,
          'partPluieEfficace': partPluieEfficace,
        },
      };

  /// Applique les valeurs de l'expert ; une valeur absente ou invalide garde la valeur actuelle.
  static void appliquer(Map<String, dynamic> m) {
    final cs = m['cultures'];
    if (cs is Map) {
      for (final e in cs.entries) {
        final actuelle = cultures[e.key];
        final v = e.value;
        if (actuelle == null || v is! Map) continue;
        double kc(String cle, double defaut) {
          final x = (v[cle] as num?)?.toDouble();
          return x != null && x > 0 && x < 2 ? x : defaut;
        }

        cultures[e.key] = Culture(
          code: actuelle.code,
          nom: actuelle.nom,
          kcInitial: kc('kcInitial', actuelle.kcInitial),
          kcMilieu: kc('kcMilieu', actuelle.kcMilieu),
          kcFin: kc('kcFin', actuelle.kcFin),
          dureesStades: actuelle.dureesStades,
        );
      }
    }
    final doses = m['doses'];
    if (doses is Map) {
      plansFertilisation = [
        for (final p in plansFertilisation)
          PlanFertilisation(
            codeCulture: p.codeCulture,
            stade: p.stade,
            engrais: p.engrais,
            doseKgHa: ((doses[p.codeCulture] as num?)?.toDouble() ?? p.doseKgHa).clamp(0, 1000).toDouble(),
            delaiJours: p.delaiJours,
          ),
      ];
    }
    final r = m['regles'];
    if (r is Map) {
      double regle(String cle, double actuel, double min, double max) {
        final x = (r[cle] as num?)?.toDouble();
        return x != null && x >= min && x <= max ? x : actuel;
      }

      seuilReserve = regle('seuilReserve', seuilReserve, 0.1, 0.9);
      reserveApresIrrigation = regle('reserveApresIrrigation', reserveApresIrrigation, 0.3, 1);
      pluieAnnuleIrrigationMm = regle('pluieAnnuleIrrigationMm', pluieAnnuleIrrigationMm, 0, 50);
      pluieForteMm = regle('pluieForteMm', pluieForteMm, 1, 100);
      partPluieEfficace = regle('partPluieEfficace', partPluieEfficace, 0, 1);
    }
  }
}
