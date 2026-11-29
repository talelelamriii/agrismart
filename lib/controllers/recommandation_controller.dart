import 'package:flutter/foundation.dart';

import '../l10n/l10n.dart';

import '../data/referentiel.dart';
import '../models/enums.dart';
import '../models/intervention.dart';
import '../models/irrigation_prevue.dart';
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

  /// Programme d'irrigation de la semaine, par parcelle (calendrier).
  final Map<String, List<IrrigationPrevue>> plans = {};

  /// Erreur par parcelle : une météo en panne pour une parcelle ne bloque pas les autres.
  final Map<String, String> erreurs = {};
  final Set<String> enCours = {};

  ({String interventionId, String parcelleId, double reserve})? _derniere;

  bool estCalcule(String parcelleId) => previsions.containsKey(parcelleId);

  Future<void> calculer(Parcelle p) async {
    if (enCours.contains(p.id)) return;
    enCours.add(p.id);
    notifyListeners();
    try {
      final res = await _meteo.previsionsAvecCache(p.latitude, p.longitude);
      previsions[p.id] = res.jours;
      _recalculer(p);
      if (res.depuis == null) {
        erreurs.remove(p.id);
      } else {
        final d = res.depuis!;
        erreurs[p.id] = t('Hors ligne : météo enregistrée le {date} à {heure}.', {
          'date': '${d.day}/${d.month}',
          'heure': '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}',
        });
      }
    } catch (e) {
      debugPrint('Conseil impossible pour ${p.id} : $e');
      erreurs[p.id] = t('Météo indisponible. Vérifiez votre connexion Internet puis réessayez.');
    } finally {
      enCours.remove(p.id);
      notifyListeners();
    }
  }

  /// Recalcule conseils et programme à partir des prévisions déjà téléchargées.
  void _recalculer(Parcelle p) {
    final prev = previsions[p.id];
    if (prev == null) return;
    irrigation[p.id] = _moteur.besoinIrrigation(p, prev);
    engrais[p.id] = _moteur.planifierEngrais(p, prev);
    plans[p.id] = _moteur.planIrrigation(p, prev);
  }

  /// Jours avant la prochaine irrigation après aujourd'hui (null : aucune cette semaine).
  int? prochaineIrrigation(Parcelle p) {
    for (final i in plans[p.id] ?? const <IrrigationPrevue>[]) {
      if (i.jour > 0) return i.jour;
    }
    return null;
  }

  /// « J'ai irrigué » : ajoute l'intervention au journal et remonte la réserve.
  /// Renvoie un message d'erreur, ou null si tout est enregistré.
  Future<String?> confirmerIrrigation(String uid, Parcelle p) async {
    final r = irrigation[p.id];
    final ancienneReserve = p.reserveEau;
    try {
      final id = await _interventions.ajouter(uid, Intervention(
        parcelleId: p.id,
        type: TypeIntervention.irrigation,
        date: DateTime.now(),
        volumeM3: r?.volumeM3 ?? 0,
        dureeH: r?.dureeH,
      ));
      _moteur.appliquerIrrigation(p);
      await _parcelles.mettreAJourReserve(uid, p.id, p.reserveEau);
      _derniere = (interventionId: id, parcelleId: p.id, reserve: ancienneReserve);
      _recalculer(p);
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('Irrigation non enregistrée : $e');
      p.reserveEau = ancienneReserve;
      notifyListeners();
      return t('Enregistrement impossible. Vérifiez votre connexion puis réessayez.');
    }
  }

  /// Bouton « Annuler » après un appui par erreur sur « J'ai irrigué ».
  Future<void> annulerDerniereIrrigation(String uid, Parcelle p) async {
    final d = _derniere;
    if (d == null || d.parcelleId != p.id) return;
    _derniere = null;
    p.reserveEau = d.reserve;
    _recalculer(p);
    notifyListeners();
    try {
      await _interventions.supprimer(uid, d.interventionId);
      await _parcelles.mettreAJourReserve(uid, p.id, d.reserve);
    } catch (e) {
      debugPrint('Annulation non enregistrée : $e');
    }
  }

  /// Irrigation notée à la main dans le journal (aujourd'hui ou hier) : le sol est de nouveau humide.
  Future<void> irrigationNotee(String uid, Parcelle p) async {
    p.reserveEau = Referentiel.reserveApresIrrigation;
    _recalculer(p);
    notifyListeners();
    try {
      await _parcelles.mettreAJourReserve(uid, p.id, p.reserveEau);
    } catch (e) {
      debugPrint('Réserve non enregistrée : $e');
    }
  }

  void oublier(String parcelleId) {
    previsions.remove(parcelleId);
    irrigation.remove(parcelleId);
    engrais.remove(parcelleId);
    plans.remove(parcelleId);
    erreurs.remove(parcelleId);
    notifyListeners();
  }

  void vider() {
    previsions.clear();
    irrigation.clear();
    engrais.clear();
    plans.clear();
    erreurs.clear();
    _derniere = null;
    notifyListeners();
  }
}
