import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/base.dart';
import '../models/intervention.dart';

const _delaiEcriture = Duration(seconds: 6);

class InterventionRepository {
  final _db = base;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('utilisateurs').doc(uid).collection('interventions');

  Future<String> ajouter(String uid, Intervention i) async {
    final ref = _col(uid).doc();
    await ref.set(i.toMap()).timeout(_delaiEcriture, onTimeout: () {});
    return ref.id;
  }

  Future<void> modifier(String uid, Intervention i) =>
      _col(uid).doc(i.id).set(i.toMap()).timeout(_delaiEcriture, onTimeout: () {});

  Future<void> supprimer(String uid, String id) =>
      _col(uid).doc(id).delete().timeout(_delaiEcriture, onTimeout: () {});

  Future<List<Intervention>> lister(String uid) async {
    final snap = await _col(uid).orderBy('date', descending: true).get().timeout(const Duration(seconds: 15));
    return snap.docs.map(Intervention.fromFirestore).toList();
  }
}
