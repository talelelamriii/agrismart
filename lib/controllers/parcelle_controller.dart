import 'package:flutter/foundation.dart';

import '../l10n/l10n.dart';

import '../models/parcelle.dart';
import '../repositories/parcelle_repository.dart';

class ParcelleController extends ChangeNotifier {
  final ParcelleRepository _repo;
  ParcelleController(this._repo);

  List<Parcelle> parcelles = [];
  bool chargement = false;

  /// Vrai dès que la liste a été lue au moins une fois (évite d'afficher « aucune parcelle » trop tôt).
  bool charge = false;
  String? erreur;

  Future<void> charger(String uid) async {
    chargement = true;
    erreur = null;
    notifyListeners();
    try {
      parcelles = await _repo.lister(uid);
      charge = true;
    } catch (e) {
      debugPrint('Chargement des parcelles : $e');
      erreur = t('Impossible de charger vos parcelles. Vérifiez votre connexion puis tirez vers le bas pour réessayer.');
    } finally {
      chargement = false;
      notifyListeners();
    }
  }

  Future<({Parcelle? parcelle, String? erreur})> ajouter(String uid, Parcelle p) async {
    if (p.nom.trim().isEmpty) return (parcelle: null, erreur: t('Donnez un nom à la parcelle.'));
    if (p.surfaceHa <= 0) return (parcelle: null, erreur: t('Indiquez une surface supérieure à 0, par exemple 1,5.'));
    try {
      final id = await _repo.enregistrer(uid, p);
      final nouvelle = p.avecId(id);
      parcelles = [...parcelles, nouvelle];
      notifyListeners();
      return (parcelle: nouvelle, erreur: null);
    } catch (e) {
      debugPrint('Ajout de parcelle : $e');
      return (parcelle: null, erreur: t('Enregistrement impossible. Vérifiez votre connexion puis réessayez.'));
    }
  }

  /// Modification d'une parcelle existante. Renvoie un message d'erreur, ou null.
  Future<String?> modifier(String uid, Parcelle p) async {
    if (p.nom.trim().isEmpty) return t('Donnez un nom à la parcelle.');
    if (p.surfaceHa <= 0) return t('Indiquez une surface supérieure à 0, par exemple 1,5.');
    try {
      await _repo.modifier(uid, p);
      parcelles = [for (final x in parcelles) x.id == p.id ? p : x];
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('Modification de parcelle : $e');
      return t('Enregistrement impossible. Vérifiez votre connexion puis réessayez.');
    }
  }

  /// Renvoie un message d'erreur, ou null si la parcelle est supprimée.
  Future<String?> supprimer(String uid, String id) async {
    try {
      await _repo.supprimer(uid, id);
      parcelles = parcelles.where((p) => p.id != id).toList();
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('Suppression de parcelle : $e');
      return t('Suppression impossible. Vérifiez votre connexion puis réessayez.');
    }
  }

  /// À la déconnexion : le compte suivant ne doit pas voir ces parcelles.
  void vider() {
    parcelles = [];
    charge = false;
    erreur = null;
    notifyListeners();
  }
}
