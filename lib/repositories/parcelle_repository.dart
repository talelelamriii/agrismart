import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/parcelle.dart';

class ParcelleRepository {
  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('utilisateurs').doc(uid).collection('parcelles');

  Future<List<Parcelle>> lister(String uid) async {
    final snap = await _col(uid).get();
    return snap.docs.map(Parcelle.fromFirestore).toList();
  }

  Future<String> enregistrer(String uid, Parcelle p) async {
    final ref = await _col(uid).add(p.toMap());
    return ref.id;
  }

  Future<void> mettreAJourReserve(String uid, String id, double reserve) =>
      _col(uid).doc(id).update({'reserveEau': reserve});

  Future<void> supprimer(String uid, String id) => _col(uid).doc(id).delete();
}
