import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/base.dart';
import '../data/referentiel.dart';

/// Lit et enregistre le référentiel de l'expert agronome (document « referentiel/actuel »).
class ReferentielService {
  final _doc = base.collection('referentiel').doc('actuel');

  /// Appelé après la connexion. Sans réseau ni document, les valeurs FAO-56 de départ restent.
  Future<void> charger() async {
    try {
      final snap = await _doc.get().timeout(const Duration(seconds: 8));
      final data = snap.data();
      if (data != null) Referentiel.appliquer(data);
    } catch (e) {
      debugPrint('Référentiel par défaut utilisé : $e');
    }
  }

  /// Réservé aux comptes « expert » (vérifié aussi par les règles Firestore).
  Future<void> enregistrer() async {
    await _doc
        .set({...Referentiel.versMap(), 'misAJour': FieldValue.serverTimestamp()})
        .timeout(const Duration(seconds: 8));
  }
}
