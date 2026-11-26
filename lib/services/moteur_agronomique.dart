import 'dart:math' as math;

import '../data/referentiel.dart';
import '../models/enums.dart';
import '../models/parcelle.dart';
import '../models/prevision_meteo.dart';
import '../models/recommandation.dart';

/// Cœur de l'application : méthode FAO-56 simplifiée.
/// ETc = Kc × ET0, bilan hydrique du sol, conversion en m³ et en heures de pompage.
/// Ne dépend ni de Flutter ni de Firebase : testable seul (voir test/).
class MoteurAgronomique {
  const MoteurAgronomique();

  /// Évapotranspiration de la culture (mm/jour).
  double calculerETc(Parcelle p, PrevisionMeteo jour, DateTime date) {
    final culture = Referentiel.cultures[p.codeCulture]!;
    return culture.kcAuJour(p.joursDepuisPlantation(date)) * jour.et0Mm;
  }

  /// Conseil d'irrigation pour aujourd'hui, ou null si le sol a assez d'eau.
  Recommandation? besoinIrrigation(Parcelle p, List<PrevisionMeteo> prev) {
    if (prev.length < 3) {
      throw ArgumentError('Il faut au moins 3 jours de prévisions.');
    }
    final pluie48h = prev[0].pluieMm + prev[1].pluieMm;
    if (p.reserveEau >= Referentiel.seuilReserve ||
        pluie48h >= Referentiel.pluieAnnuleIrrigationMm) {
      return null;
    }
    final culture = Referentiel.cultures[p.codeCulture]!;
    final systeme = Referentiel.irrigations[p.codeIrrigation]!;

    // Besoin des 3 prochains jours, moins la pluie efficace.
    var besoinNet = 0.0;
    for (var d = 0; d < 3; d++) {
      besoinNet += calculerETc(p, prev[d], prev[d].date) -
          Referentiel.partPluieEfficace * prev[d].pluieMm;
    }
    besoinNet = math.max(4.0, besoinNet);

    final hauteurMm = besoinNet / systeme.efficience;
    final volumeM3 = hauteurMm * 10 * p.surfaceHa; // 1 mm sur 1 ha = 10 m³
    final dureeH = p.debitPompeM3h > 0 ? volumeM3 / p.debitPompeM3h : null;
    final etcAujourdhui = calculerETc(p, prev[0], prev[0].date);

    return Recommandation(
      parcelleId: p.id,
      type: TypeIntervention.irrigation,
      datePrevue: prev[0].date,
      hauteurMm: hauteurMm,
      volumeM3: volumeM3,
      dureeH: dureeH,
      explication: [
        'Vos cultures (${culture.nom.toLowerCase()}) consomment environ ${etcAujourdhui.toStringAsFixed(1)} mm d\'eau par jour.',
        pluie48h == 0 ? 'Aucune pluie n\'est prévue dans les 48 heures.' : 'Seulement ${pluie48h.toStringAsFixed(0)} mm de pluie prévus dans les 48 heures.',
        'La réserve d\'eau du sol est à ${(p.reserveEau * 100).round()} %.',
        '${systeme.nom} : on ajoute ${((1 / systeme.efficience - 1) * 100).round()} % pour les pertes.',
      ],
    );
  }

  /// Nombre de jours avant la prochaine irrigation (0 = aujourd'hui), null si aucune dans la période.
  int? prochaineIrrigation(Parcelle p, List<PrevisionMeteo> prev) {
    if (besoinIrrigation(p, prev) != null) return 0;
    final sol = Referentiel.sols[p.codeSol]!;
    var reserveMm = p.reserveEau * sol.reserveUtileMm;
    for (var d = 0; d < prev.length; d++) {
      reserveMm = math.min(sol.reserveUtileMm, reserveMm + Referentiel.partPluieEfficace * prev[d].pluieMm);
      reserveMm -= calculerETc(p, prev[d], prev[d].date);
      if (reserveMm < Referentiel.seuilReserve * sol.reserveUtileMm) return d;
    }
    return null;
  }

  /// Date de l'apport d'engrais : décalée après une forte pluie et hors sirocco.
  Recommandation? planifierEngrais(Parcelle p, List<PrevisionMeteo> prev) {
    final plans = Referentiel.plansFertilisation.where((f) => f.codeCulture == p.codeCulture);
    if (plans.isEmpty) return null;
    final plan = plans.first;
    var jour = plan.delaiJours;
    bool interdit(int d) {
      if (d >= prev.length) return false;
      final lendemainPluvieux = d + 1 < prev.length && prev[d + 1].pluieMm >= Referentiel.pluieForteMm;
      return prev[d].pluieMm >= Referentiel.pluieForteMm || lendemainPluvieux || prev[d].estSirocco;
    }

    while (jour < prev.length && interdit(jour)) {
      jour++;
    }
    final date = prev.isEmpty ? DateTime.now() : prev.first.date.add(Duration(days: jour));
    return Recommandation(
      parcelleId: p.id,
      type: TypeIntervention.fertilisation,
      datePrevue: date,
      doseKg: plan.doseKgHa * p.surfaceHa,
      engrais: plan.engrais,
      explication: [
        if (jour != plan.delaiJours) 'Apport décalé : forte pluie ou sirocco prévu.',
        'Dose de référence : ${plan.doseKgHa.toStringAsFixed(0)} kg/ha.',
      ],
    );
  }

  /// Nouvelle réserve après une irrigation confirmée.
  void appliquerIrrigation(Parcelle p) => p.reserveEau = Referentiel.reserveApresIrrigation;
}
