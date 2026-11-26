import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/intervention.dart';

class InterventionRepository {
  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('utilisateurs').doc(uid).collection('interventions');

  Future<String> ajouter(String uid, Intervention i) async => (await _col(uid).add(i.toMap())).id;

  Future<void> supprimer(String uid, String id) => _col(uid).doc(id).delete();

  Future<List<Intervention>> lister(String uid) async {
    final snap = await _col(uid).orderBy('date', descending: true).get();
    return snap.docs.map(Intervention.fromFirestore).toList();
  }
}
