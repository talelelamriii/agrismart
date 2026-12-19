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
    // Maraîchage. Kc : FAO-56, tableau 12 ; durées des stades : tableau 11 (climat méditerranéen).
    'tomate': Culture(code: 'tomate', nom: 'Tomate', kcInitial: 0.6, kcMilieu: 1.15, kcFin: 0.8, dureesStades: [30, 40, 45, 30]),
    'piment': Culture(code: 'piment', nom: 'Piment', kcInitial: 0.6, kcMilieu: 1.05, kcFin: 0.9, dureesStades: [30, 35, 40, 20]),
    'pdt': Culture(code: 'pdt', nom: 'Pomme de terre', kcInitial: 0.5, kcMilieu: 1.15, kcFin: 0.75, dureesStades: [25, 30, 45, 30]),
    'pasteque': Culture(code: 'pasteque', nom: 'Pastèque', kcInitial: 0.4, kcMilieu: 1.0, kcFin: 0.75, dureesStades: [20, 30, 30, 30]),
    'melon': Culture(code: 'melon', nom: 'Melon', kcInitial: 0.5, kcMilieu: 0.85, kcFin: 0.6, dureesStades: [25, 35, 40, 20]),
    'oignon': Culture(code: 'oignon', nom: 'Oignon', kcInitial: 0.7, kcMilieu: 1.05, kcFin: 0.75, dureesStades: [15, 25, 70, 40]),
    'ail': Culture(code: 'ail', nom: 'Ail', kcInitial: 0.7, kcMilieu: 1.0, kcFin: 0.7, dureesStades: [30, 45, 60, 25]),
    'carotte': Culture(code: 'carotte', nom: 'Carotte', kcInitial: 0.7, kcMilieu: 1.05, kcFin: 0.95, dureesStades: [20, 30, 50, 20]),
    'laitue': Culture(code: 'laitue', nom: 'Laitue', kcInitial: 0.7, kcMilieu: 1.0, kcFin: 0.95, dureesStades: [20, 30, 15, 10]),
    'artichaut': Culture(code: 'artichaut', nom: 'Artichaut', kcInitial: 0.5, kcMilieu: 1.0, kcFin: 0.95, dureesStades: [40, 40, 250, 30]),
    'fraise': Culture(code: 'fraise', nom: 'Fraise', kcInitial: 0.4, kcMilieu: 0.85, kcFin: 0.75, dureesStades: [20, 40, 90, 30]),
    'feve': Culture(code: 'feve', nom: 'Fève', kcInitial: 0.5, kcMilieu: 1.15, kcFin: 1.1, dureesStades: [15, 25, 35, 15]),
    'petitpois': Culture(code: 'petitpois', nom: 'Petit pois', kcInitial: 0.5, kcMilieu: 1.15, kcFin: 1.1, dureesStades: [15, 25, 35, 15]),
    'concombre': Culture(code: 'concombre', nom: 'Concombre', kcInitial: 0.6, kcMilieu: 1.0, kcFin: 0.75, dureesStades: [20, 30, 40, 15]),
    'courgette': Culture(code: 'courgette', nom: 'Courgette', kcInitial: 0.5, kcMilieu: 0.95, kcFin: 0.75, dureesStades: [25, 35, 25, 15]),
    'aubergine': Culture(code: 'aubergine', nom: 'Aubergine', kcInitial: 0.6, kcMilieu: 1.05, kcFin: 0.9, dureesStades: [30, 40, 40, 20]),
    // Céréales et fourrages.
    'ble': Culture(code: 'ble', nom: 'Blé', kcInitial: 0.4, kcMilieu: 1.15, kcFin: 0.3, dureesStades: [30, 140, 40, 30]),
    'orge': Culture(code: 'orge', nom: 'Orge', kcInitial: 0.3, kcMilieu: 1.15, kcFin: 0.25, dureesStades: [20, 40, 60, 30]),
    'mais': Culture(code: 'mais', nom: 'Maïs', kcInitial: 0.3, kcMilieu: 1.2, kcFin: 0.35, dureesStades: [30, 40, 50, 30]),
    // Cultures pérennes : un Kc moyen sur l'année (FAO-56, tableau 12).
    'luzerne': Culture(code: 'luzerne', nom: 'Luzerne', kcInitial: 0.95, kcMilieu: 0.95, kcFin: 0.95),
    // Arbres et vigne.
    'olivier': Culture(code: 'olivier', nom: 'Olivier', kcInitial: 0.65, kcMilieu: 0.65, kcFin: 0.65),
    'agrumes': Culture(code: 'agrumes', nom: 'Agrumes', kcInitial: 0.7, kcMilieu: 0.7, kcFin: 0.7),
    'palmier': Culture(code: 'palmier', nom: 'Palmier dattier', kcInitial: 0.95, kcMilieu: 0.95, kcFin: 0.95),
    'vigne': Culture(code: 'vigne', nom: 'Vigne', kcInitial: 0.7, kcMilieu: 0.7, kcFin: 0.7),
    'amandier': Culture(code: 'amandier', nom: 'Amandier', kcInitial: 0.8, kcMilieu: 0.8, kcFin: 0.8),
    'pecher': Culture(code: 'pecher', nom: 'Pêcher et abricotier', kcInitial: 0.8, kcMilieu: 0.8, kcFin: 0.8),
    'pommier': Culture(code: 'pommier', nom: 'Pommier et poirier', kcInitial: 0.85, kcMilieu: 0.85, kcFin: 0.85),
    'grenadier': Culture(code: 'grenadier', nom: 'Grenadier', kcInitial: 0.7, kcMilieu: 0.7, kcFin: 0.7),
    'figuier': Culture(code: 'figuier', nom: 'Figuier', kcInitial: 0.65, kcMilieu: 0.65, kcFin: 0.65),
  };

  /// Familles affichées dans l'écran « Quelle culture ? ».
  static const groupes = <String, List<String>>{
    'Maraîchage': ['tomate', 'piment', 'pdt', 'pasteque', 'melon', 'oignon', 'ail', 'carotte', 'laitue', 'artichaut', 'fraise', 'feve', 'petitpois', 'concombre', 'courgette', 'aubergine'],
    'Céréales et fourrages': ['ble', 'orge', 'mais', 'luzerne'],
    'Arbres et vigne': ['olivier', 'agrumes', 'palmier', 'vigne', 'amandier', 'pecher', 'pommier', 'grenadier', 'figuier'],
  };

  /// Doses indicatives par culture (à valider par l'expert agronome de l'application).
  static const _plansDefaut = <PlanFertilisation>[
    PlanFertilisation(codeCulture: 'tomate', stade: StadeCulture.miSaison, engrais: 'Engrais azoté (urée)', doseKgHa: 50, delaiJours: 4),
    PlanFertilisation(codeCulture: 'piment', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 40, delaiJours: 4),
    PlanFertilisation(codeCulture: 'pdt', stade: StadeCulture.developpement, engrais: 'Engrais NPK', doseKgHa: 45, delaiJours: 4),
    PlanFertilisation(codeCulture: 'pasteque', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 40, delaiJours: 5),
    PlanFertilisation(codeCulture: 'melon', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 40, delaiJours: 5),
    PlanFertilisation(codeCulture: 'oignon', stade: StadeCulture.developpement, engrais: 'Engrais azoté (urée)', doseKgHa: 40, delaiJours: 4),
    PlanFertilisation(codeCulture: 'ail', stade: StadeCulture.developpement, engrais: 'Engrais azoté (urée)', doseKgHa: 40, delaiJours: 4),
    PlanFertilisation(codeCulture: 'carotte', stade: StadeCulture.developpement, engrais: 'Engrais NPK', doseKgHa: 35, delaiJours: 4),
    PlanFertilisation(codeCulture: 'laitue', stade: StadeCulture.developpement, engrais: 'Engrais azoté (urée)', doseKgHa: 30, delaiJours: 3),
    PlanFertilisation(codeCulture: 'artichaut', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 50, delaiJours: 5),
    PlanFertilisation(codeCulture: 'fraise', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 30, delaiJours: 4),
    PlanFertilisation(codeCulture: 'feve', stade: StadeCulture.developpement, engrais: 'Engrais phosphaté (super 45)', doseKgHa: 40, delaiJours: 4),
    PlanFertilisation(codeCulture: 'petitpois', stade: StadeCulture.developpement, engrais: 'Engrais phosphaté (super 45)', doseKgHa: 40, delaiJours: 4),
    PlanFertilisation(codeCulture: 'concombre', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 40, delaiJours: 4),
    PlanFertilisation(codeCulture: 'courgette', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 40, delaiJours: 4),
    PlanFertilisation(codeCulture: 'aubergine', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 45, delaiJours: 4),
    PlanFertilisation(codeCulture: 'ble', stade: StadeCulture.developpement, engrais: 'Ammonitrate', doseKgHa: 60, delaiJours: 3),
    PlanFertilisation(codeCulture: 'orge', stade: StadeCulture.developpement, engrais: 'Ammonitrate', doseKgHa: 50, delaiJours: 3),
    PlanFertilisation(codeCulture: 'mais', stade: StadeCulture.developpement, engrais: 'Engrais azoté (urée)', doseKgHa: 60, delaiJours: 3),
    PlanFertilisation(codeCulture: 'luzerne', stade: StadeCulture.miSaison, engrais: 'Engrais phosphaté (super 45)', doseKgHa: 40, delaiJours: 10),
    PlanFertilisation(codeCulture: 'olivier', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 30, delaiJours: 12),
    PlanFertilisation(codeCulture: 'agrumes', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 35, delaiJours: 5),
    PlanFertilisation(codeCulture: 'palmier', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 40, delaiJours: 10),
    PlanFertilisation(codeCulture: 'vigne', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 35, delaiJours: 7),
    PlanFertilisation(codeCulture: 'amandier', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 35, delaiJours: 7),
    PlanFertilisation(codeCulture: 'pecher', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 40, delaiJours: 7),
    PlanFertilisation(codeCulture: 'pommier', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 40, delaiJours: 7),
    PlanFertilisation(codeCulture: 'grenadier', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 35, delaiJours: 7),
    PlanFertilisation(codeCulture: 'figuier', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 30, delaiJours: 10),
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
