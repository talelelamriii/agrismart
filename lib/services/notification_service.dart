import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// Enregistre le jeton FCM du téléphone pour recevoir les conseils du matin.
class NotificationService {
  final _messaging = FirebaseMessaging.instance;

  Future<void> enregistrerToken(String uid) async {
    await _messaging.requestPermission();
    final token = await _messaging.getToken();
    if (token == null) return;
    await FirebaseFirestore.instance.collection('utilisateurs').doc(uid).set({'tokenFcm': token}, SetOptions(merge: true));
  }
}
