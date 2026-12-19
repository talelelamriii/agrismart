import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../data/base.dart';
import '../data/gouvernorats.dart';
import '../l10n/l10n.dart';
import '../models/agriculteur.dart';
import '../models/enums.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';

class AuthController extends ChangeNotifier {
  final AuthService _auth;
  final NotificationService _notifications;
  final FirebaseFirestore _db = base;

  Agriculteur? utilisateur;

  /// Faux tant que l'on vérifie si une session existe déjà (écran de démarrage).
  bool sessionVerifiee = false;
  bool chargement = false;
  String? erreur;
  String? codeErreur;
  String? info;

  /// Email du dernier compte déconnecté : pré-rempli à l'écran de connexion.
  String? dernierEmail;

  AuthController(this._auth, this._notifications) {
    _restaurerSession();
  }

  bool get connecte => utilisateur != null;

  /// L'utilisateur reste connecté d'une ouverture de l'application à l'autre.
  Future<void> _restaurerSession() async {
    try {
      final user = await _auth.sessionInitiale();
      if (user != null) {
        utilisateur = await _chargerProfil(user.uid, user.email ?? '');
        unawaited(_notifications.enregistrerToken(user.uid));
      }
    } catch (e) {
      debugPrint('Session non restaurée : $e');
    }
    sessionVerifiee = true;
    notifyListeners();
  }

  /// Crée le compte puis connecte directement l'agriculteur.
  Future<bool> inscrire({
    required String nom,
    required String email,
    required String motDePasse,
    required String gouvernorat,
    String telephone = '',
    Langue langue = Langue.fr,
  }) =>
      _executer(() async {
        final user = await _auth.inscrire(email.trim(), motDePasse);
        final profil = Agriculteur(
          id: user.uid,
          nomComplet: nom.trim(),
          email: email.trim(),
          gouvernorat: gouvernoratValide(gouvernorat),
          telephone: telephone.trim(),
          langue: langue,
        );
        utilisateur = profil; // connecté tout de suite, sans attendre le serveur
        _sauverProfil(profil);
        unawaited(_notifications.enregistrerToken(user.uid));
      });

  Future<bool> connecter(String email, String motDePasse) => _executer(() async {
        final user = await _auth.connecter(email.trim(), motDePasse);
        utilisateur = await _chargerProfil(user.uid, user.email ?? email.trim());
        unawaited(_notifications.enregistrerToken(user.uid));
      });

  Future<bool> motDePasseOublie(String email) => _executer(() async {
        await _auth.reinitialiserMotDePasse(email.trim());
        info = t("Si un compte existe pour {email}, un email pour choisir un nouveau mot de passe vient d'être envoyé. Pensez à regarder dans les spams.",
            {'email': email.trim()});
      });

  Future<void> deconnecter() async {
    dernierEmail = utilisateur?.email;
    utilisateur = null;
    erreur = null;
    codeErreur = null;
    info = null;
    notifyListeners();
    try {
      await _auth.deconnecter();
    } catch (e) {
      debugPrint('Déconnexion Firebase : $e');
    }
  }

  /// Modification du profil (nom, téléphone, gouvernorat, unité d'affichage).
  Future<String?> mettreAJourProfil(Agriculteur nouveau) async {
    final ancien = utilisateur;
    utilisateur = nouveau;
    notifyListeners();
    try {
      await _db
          .collection('utilisateurs')
          .doc(nouveau.id)
          .set(nouveau.toMap(), SetOptions(merge: true))
          .timeout(const Duration(seconds: 6), onTimeout: () {});
      return null;
    } catch (e) {
      debugPrint('Profil non modifié : $e');
      utilisateur = ancien;
      notifyListeners();
      return t('Modification non enregistrée. Vérifiez votre connexion puis réessayez.');
    }
  }

  /// Supprime le compte et toutes ses données (parcelles, journal, profil).
  /// Renvoie un message d'erreur, ou null si tout est supprimé.
  Future<String?> supprimerCompte(String motDePasse) async {
    final u = utilisateur;
    if (u == null) return null;
    final ok = await _executer(() async {
      await _auth.supprimerCompte(motDePasse, () async {
        final ref = _db.collection('utilisateurs').doc(u.id);
        for (final sous in ['parcelles', 'interventions']) {
          final snap = await ref.collection(sous).get().timeout(const Duration(seconds: 15));
          final lot = _db.batch();
          for (final d in snap.docs) {
            lot.delete(d.reference);
          }
          await lot.commit().timeout(const Duration(seconds: 15));
        }
        await ref.delete().timeout(const Duration(seconds: 10));
      });
      utilisateur = null;
      dernierEmail = null;
    });
    final message = ok ? null : erreur;
    erreur = null;
    codeErreur = null;
    notifyListeners();
    return message;
  }

  /// Efface le message affiché dès que l'utilisateur corrige sa saisie.
  void effacerMessages() {
    if (erreur == null && info == null) return;
    erreur = null;
    codeErreur = null;
    info = null;
    notifyListeners();
  }

  Future<Agriculteur> _chargerProfil(String uid, String email) async {
    try {
      final doc = await _db.collection('utilisateurs').doc(uid).get().timeout(const Duration(seconds: 8));
      final data = doc.data();
      if (data != null && data['nomComplet'] is String) return Agriculteur.fromMap(uid, data);
      // Compte sans profil (inscription interrompue) : on le recrée.
      final profil = _profilParDefaut(uid, email);
      _sauverProfil(profil);
      return profil;
    } catch (e) {
      // Hors ligne : on entre quand même, le profil sera relu plus tard.
      debugPrint('Profil indisponible : $e');
      return _profilParDefaut(uid, email);
    }
  }

  /// Écriture non bloquante : hors ligne, Firestore la garde et l'envoie dès le retour du réseau.
  void _sauverProfil(Agriculteur a) {
    _db
        .collection('utilisateurs')
        .doc(a.id)
        .set({...a.toMap(), 'role': a.role}, SetOptions(merge: true))
        .then((_) {}, onError: (Object e) => debugPrint('Profil non enregistré : $e'));
  }

  Agriculteur _profilParDefaut(String uid, String email) {
    final debut = email.split('@').first.replaceAll(RegExp(r'[._\-0-9]+'), ' ').trim();
    final nom = debut.isEmpty ? 'Agriculteur' : debut[0].toUpperCase() + debut.substring(1);
    return Agriculteur(id: uid, nomComplet: nom, email: email, gouvernorat: gouvernoratParDefaut);
  }

  Future<bool> _executer(Future<void> Function() action) async {
    if (chargement) return false; // évite les doubles appuis
    chargement = true;
    erreur = null;
    codeErreur = null;
    info = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('Erreur Firebase Auth : ${e.code} ${e.message}');
      codeErreur = e.code;
      erreur = _messageAuth(e.code);
      return false;
    } on FirebaseException catch (e) {
      debugPrint('Erreur Firebase : ${e.plugin} ${e.code} ${e.message}');
      codeErreur = e.code;
      erreur = e.code == 'unavailable'
          ? t('Pas de connexion Internet. Vérifiez votre réseau puis réessayez.')
          : e.code == 'permission-denied'
              ? t('Accès refusé par la base de données (règles Firestore).')
              : t('Une erreur est survenue ({code}). Réessayez.', {'code': e.code});
      return false;
    } on TimeoutException {
      erreur = t('Le serveur met trop de temps à répondre. Vérifiez votre connexion puis réessayez.');
      return false;
    } catch (e) {
      debugPrint('Erreur inattendue : $e');
      erreur = t('Une erreur inattendue est survenue. Réessayez.');
      return false;
    } finally {
      chargement = false;
      notifyListeners();
    }
  }

  String _messageAuth(String code) => switch (code) {
        'email-already-in-use' => t('Un compte existe déjà avec cet email.'),
        'requires-recent-login' => t('Par sécurité, déconnectez-vous puis reconnectez-vous, et recommencez.'),
        'invalid-credential' || 'wrong-password' || 'user-not-found' || 'INVALID_LOGIN_CREDENTIALS' =>
          t('Email ou mot de passe incorrect. Vérifiez puis réessayez.'),
        'invalid-email' => t('Adresse email invalide (exemple : nom@gmail.com).'),
        'weak-password' => t('Mot de passe trop simple : utilisez au moins 8 caractères.'),
        'too-many-requests' =>
          t('Trop de tentatives. Patientez quelques minutes ou utilisez « Mot de passe oublié ».'),
        'network-request-failed' => t('Pas de connexion Internet. Vérifiez votre réseau puis réessayez.'),
        'user-disabled' => t('Ce compte a été désactivé. Contactez le support AgriSmart.'),
        'operation-not-allowed' =>
          t("La connexion par email n'est pas activée (Firebase → Authentication → Sign-in method)."),
        _ => t('Connexion impossible ({code}). Réessayez.', {'code': code}),
      };
}
