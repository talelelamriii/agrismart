import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/base.dart';
import '../data/referentiel.dart';
import '../models/parcelle.dart';

/// Les écritures n'attendent pas le serveur plus de quelques secondes :
/// hors ligne, Firestore les garde sur le téléphone et les envoie au retour du réseau.
const _delaiEcriture = Duration(seconds: 6);

class ParcelleRepository {
  final _db = base;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('utilisateurs').doc(uid).collection('parcelles');

  Future<List<Parcelle>> lister(String uid) async {
    final snap = await _col(uid).get().timeout(const Duration(seconds: 15));
    final res = <Parcelle>[];
    for (final doc in snap.docs) {
      try {
        final p = Parcelle.fromFirestore(doc);
        // On ignore une parcelle dont la culture, le sol ou l'irrigation n'existe plus au référentiel.
        if (Referentiel.cultures.containsKey(p.codeCulture) &&
            Referentiel.sols.containsKey(p.codeSol) &&
            Referentiel.irrigations.containsKey(p.codeIrrigation)) {
          res.add(p);
        }
      } catch (e) {
        debugPrint('Parcelle ${doc.id} illisible : $e');
      }
    }
    res.sort((a, b) => a.nom.toLowerCase().compareTo(b.nom.toLowerCase()));
    return res;
  }

  Future<String> enregistrer(String uid, Parcelle p) async {
    final ref = _col(uid).doc(); // identifiant créé sur le téléphone, même hors ligne
    await ref.set(p.toMap()).timeout(_delaiEcriture, onTimeout: () {});
    return ref.id;
  }

  Future<void> modifier(String uid, Parcelle p) =>
      _col(uid).doc(p.id).set(p.toMap()).timeout(_delaiEcriture, onTimeout: () {});

  Future<void> mettreAJourReserve(String uid, String id, double reserve) =>
      _col(uid).doc(id).update({'reserveEau': reserve}).timeout(_delaiEcriture, onTimeout: () {});

  Future<void> supprimer(String uid, String id) =>
      _col(uid).doc(id).delete().timeout(_delaiEcriture, onTimeout: () {});
}
