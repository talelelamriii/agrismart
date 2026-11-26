import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/agriculteur.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';

class AuthController extends ChangeNotifier {
  final AuthService _auth;
  final NotificationService _notifications;
  final _db = FirebaseFirestore.instance;

  Agriculteur? utilisateur;
  String? erreur;
  bool chargement = false;

  AuthController(this._auth, this._notifications);

  bool get connecte => utilisateur != null;

  Future<bool> inscrire({required String nom, required String email, required String motDePasse, required String gouvernorat}) async {
    if (nom.trim().isEmpty) return _echec('Indiquez votre nom pour personnaliser vos conseils.');
    if (motDePasse.length < 8) return _echec('Le mot de passe doit contenir au moins 8 caractères.');
    return _executer(() async {
      final uid = await _auth.inscrire(email.trim(), motDePasse);
      final a = Agriculteur(id: uid, nomComplet: nom.trim(), email: email.trim(), gouvernorat: gouvernorat);
      await _db.collection('utilisateurs').doc(uid).set(a.toMap());
      await _notifications.enregistrerToken(uid);
      utilisateur = a;
    });
  }

  Future<bool> connecter(String email, String motDePasse) => _executer(() async {
        final uid = await _auth.connecter(email.trim(), motDePasse);
        final doc = await _db.collection('utilisateurs').doc(uid).get();
        utilisateur = Agriculteur.fromMap(uid, doc.data()!);
        await _notifications.enregistrerToken(uid);
      });

  Future<void> deconnecter() async {
    await _auth.deconnecter();
    utilisateur = null;
    notifyListeners();
  }

  Future<bool> _executer(Future<void> Function() action) async {
    chargement = true;
    erreur = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on FirebaseAuthException catch (e) {
      erreur = switch (e.code) {
        'email-already-in-use' => 'Un compte existe déjà avec cet email.',
        'invalid-credential' || 'wrong-password' || 'user-not-found' => 'Email ou mot de passe incorrect.',
        'invalid-email' => 'Adresse email invalide.',
        _ => 'Connexion impossible. Vérifiez votre réseau.',
      };
      return false;
    } finally {
      chargement = false;
      notifyListeners();
    }
  }

  bool _echec(String message) {
    erreur = message;
    notifyListeners();
    return false;
  }
}
