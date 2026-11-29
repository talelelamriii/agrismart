import 'package:flutter/foundation.dart';

import '../l10n/l10n.dart';

import '../models/intervention.dart';
import '../repositories/intervention_repository.dart';

/// Journal des irrigations et apports d'engrais réellement effectués.
class JournalController extends ChangeNotifier {
  final InterventionRepository _repo;
  JournalController(this._repo);

  List<Intervention> interventions = [];
  bool chargement = false;
  bool charge = false;
  String? erreur;

  Future<void> charger(String uid) async {
    if (chargement) return;
    chargement = true;
    erreur = null;
    notifyListeners();
    try {
      interventions = await _repo.lister(uid);
      charge = true;
    } catch (e) {
      debugPrint('Chargement du journal : $e');
      erreur = t('Impossible de charger le journal. Vérifiez votre connexion puis tirez vers le bas pour réessayer.');
    } finally {
      chargement = false;
      notifyListeners();
    }
  }

  Future<String?> ajouter(String uid, Intervention i) async {
    try {
      final id = await _repo.ajouter(uid, i);
      final nouvelle = Intervention(
        id: id, parcelleId: i.parcelleId, type: i.type, date: i.date,
        volumeM3: i.volumeM3, dureeH: i.dureeH, doseKg: i.doseKg,
      );
      interventions = [nouvelle, ...interventions]..sort((a, b) => b.date.compareTo(a.date));
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('Intervention non enregistrée : $e');
      return t('Enregistrement impossible. Vérifiez votre connexion puis réessayez.');
    }
  }

  Future<String?> modifier(String uid, Intervention i) async {
    try {
      await _repo.modifier(uid, i);
      interventions = [for (final x in interventions) x.id == i.id ? i : x]..sort((a, b) => b.date.compareTo(a.date));
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('Modification du journal : $e');
      return t('Enregistrement impossible. Vérifiez votre connexion puis réessayez.');
    }
  }

  Future<String?> supprimer(String uid, String id) async {
    try {
      await _repo.supprimer(uid, id);
      interventions = interventions.where((i) => i.id != id).toList();
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('Suppression du journal : $e');
      return t('Suppression impossible. Vérifiez votre connexion puis réessayez.');
    }
  }

  void vider() {
    interventions = [];
    charge = false;
    erreur = null;
    notifyListeners();
  }
}
