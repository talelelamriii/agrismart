import 'package:flutter/foundation.dart';

import '../models/enums.dart';
import '../models/intervention.dart';
import '../models/parcelle.dart';
import '../models/prevision_meteo.dart';
import '../models/recommandation.dart';
import '../repositories/intervention_repository.dart';
import '../repositories/parcelle_repository.dart';
import '../services/meteo_service.dart';
import '../services/moteur_agronomique.dart';

class RecommandationController extends ChangeNotifier {
  final MoteurAgronomique _moteur;
  final MeteoService _meteo;
  final InterventionRepository _interventions;
  final ParcelleRepository _parcelles;

  RecommandationController(this._moteur, this._meteo, this._interventions, this._parcelles);

  final Map<String, List<PrevisionMeteo>> previsions = {};
  final Map<String, Recommandation?> irrigation = {};
  final Map<String, Recommandation?> engrais = {};
  String? erreur;

  Future<void> calculer(Parcelle p) async {
    try {
      final prev = await _meteo.previsions(p.latitude, p.longitude);
      previsions[p.id] = prev;
      irrigation[p.id] = _moteur.besoinIrrigation(p, prev);
      engrais[p.id] = _moteur.planifierEngrais(p, prev);
      erreur = null;
    } catch (e) {
      erreur = 'Prévisions météo indisponibles pour le moment.';
    }
    notifyListeners();
  }

  int? prochaineIrrigation(Parcelle p) {
    final prev = previsions[p.id];
    return prev == null ? null : _moteur.prochaineIrrigation(p, prev);
  }

  /// « J'ai irrigué » : ajoute l'intervention au journal et remonte la réserve.
  Future<String> confirmerIrrigation(String uid, Parcelle p) async {
    final r = irrigation[p.id];
    final id = await _interventions.ajouter(uid, Intervention(
      parcelleId: p.id,
      type: TypeIntervention.irrigation,
      date: DateTime.now(),
      volumeM3: r?.volumeM3 ?? 0,
      dureeH: r?.dureeH,
    ));
    _moteur.appliquerIrrigation(p);
    await _parcelles.mettreAJourReserve(uid, p.id, p.reserveEau);
    r?.statut = StatutRecommandation.effectuee;
    irrigation[p.id] = null;
    notifyListeners();
    return id;
  }
}
