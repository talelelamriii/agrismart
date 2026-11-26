import '../models/culture.dart';
import '../models/enums.dart';
import '../models/plan_fertilisation.dart';
import '../models/systeme_irrigation.dart';
import '../models/type_sol.dart';

/// Valeurs de départ du référentiel (FAO-56, à faire valider par l'expert agronome).
/// En production, elles sont lues dans la collection Firestore « referentiel ».
class Referentiel {
  static const cultures = <String, Culture>{
    'tomate': Culture(code: 'tomate', nom: 'Tomate', kcInitial: 0.6, kcMilieu: 1.15, kcFin: 0.8, dureesStades: [30, 40, 45, 30]),
    'piment': Culture(code: 'piment', nom: 'Piment', kcInitial: 0.6, kcMilieu: 1.05, kcFin: 0.9, dureesStades: [30, 35, 40, 20]),
    'pdt': Culture(code: 'pdt', nom: 'Pomme de terre', kcInitial: 0.5, kcMilieu: 1.15, kcFin: 0.75, dureesStades: [25, 30, 45, 30]),
    'ble': Culture(code: 'ble', nom: 'Blé', kcInitial: 0.4, kcMilieu: 1.15, kcFin: 0.3, dureesStades: [30, 140, 40, 30]),
    'olivier': Culture(code: 'olivier', nom: 'Olivier', kcInitial: 0.65, kcMilieu: 0.65, kcFin: 0.65),
    'agrumes': Culture(code: 'agrumes', nom: 'Agrumes', kcInitial: 0.7, kcMilieu: 0.7, kcFin: 0.7),
  };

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

  static const plansFertilisation = <PlanFertilisation>[
    PlanFertilisation(codeCulture: 'tomate', stade: StadeCulture.miSaison, engrais: 'Engrais azoté (urée)', doseKgHa: 50, delaiJours: 4),
    PlanFertilisation(codeCulture: 'piment', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 40, delaiJours: 4),
    PlanFertilisation(codeCulture: 'pdt', stade: StadeCulture.developpement, engrais: 'Engrais NPK', doseKgHa: 45, delaiJours: 4),
    PlanFertilisation(codeCulture: 'ble', stade: StadeCulture.developpement, engrais: 'Ammonitrate', doseKgHa: 60, delaiJours: 3),
    PlanFertilisation(codeCulture: 'olivier', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 30, delaiJours: 12),
    PlanFertilisation(codeCulture: 'agrumes', stade: StadeCulture.miSaison, engrais: 'Engrais NPK', doseKgHa: 35, delaiJours: 5),
  ];

  /// Règles de recommandation (modifiables par l'expert agronome).
  static const seuilReserve = 0.45; // irriguer sous 45 % de réserve
  static const reserveApresIrrigation = 0.85;
  static const pluieAnnuleIrrigationMm = 5.0; // pluie prévue sous 48 h
  static const pluieForteMm = 10.0; // pas d'engrais avant une forte pluie
  static const partPluieEfficace = 0.8;
}
