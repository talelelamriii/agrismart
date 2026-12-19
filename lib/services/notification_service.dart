import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../data/base.dart';

/// Enregistre le jeton FCM du téléphone pour recevoir les conseils du matin.
/// Ne bloque jamais l'utilisateur : en cas d'échec, on réessaiera à la prochaine connexion.
class NotificationService {
  final _messaging = FirebaseMessaging.instance;

  Future<void> enregistrerToken(String uid) async {
    try {
      await _messaging.requestPermission();
      final token = await _messaging.getToken().timeout(const Duration(seconds: 10));
      if (token == null) return;
      await base
          .collection('utilisateurs')
          .doc(uid)
          .set({'tokenFcm': token}, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Notifications indisponibles : $e');
    }
  }
}
