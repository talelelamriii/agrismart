import 'package:flutter/foundation.dart';

import '../models/parcelle.dart';
import '../repositories/parcelle_repository.dart';

class ParcelleController extends ChangeNotifier {
  final ParcelleRepository _repo;
  ParcelleController(this._repo);

  List<Parcelle> parcelles = [];
  bool chargement = false;

  Future<void> charger(String uid) async {
    chargement = true;
    notifyListeners();
    parcelles = await _repo.lister(uid);
    chargement = false;
    notifyListeners();
  }

  /// Renvoie un message d'erreur, ou null si la parcelle est enregistrée.
  Future<String?> ajouter(String uid, Parcelle p) async {
    if (p.surfaceHa <= 0) return 'Indiquez une surface supérieure à 0, par exemple 1,5.';
    if (p.nom.trim().isEmpty) return 'Donnez un nom à la parcelle.';
    final id = await _repo.enregistrer(uid, p);
    parcelles.add(Parcelle(
      id: id, nom: p.nom, codeCulture: p.codeCulture, codeSol: p.codeSol, codeIrrigation: p.codeIrrigation,
      surfaceHa: p.surfaceHa, latitude: p.latitude, longitude: p.longitude, localite: p.localite,
      datePlantation: p.datePlantation, debitPompeM3h: p.debitPompeM3h, reserveEau: p.reserveEau,
    ));
    notifyListeners();
    return null;
  }

  Future<void> supprimer(String uid, String id) async {
    await _repo.supprimer(uid, id);
    parcelles.removeWhere((p) => p.id == id);
    notifyListeners();
  }
}
