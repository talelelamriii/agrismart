import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  AuthService() {
    // Emails de réinitialisation envoyés en français.
    _auth.setLanguageCode('fr');
  }

  /// Session gardée par Firebase depuis la dernière ouverture (null si déconnecté).
  Future<User?> sessionInitiale() => _auth
      .authStateChanges()
      .first
      .timeout(const Duration(seconds: 5), onTimeout: () => _auth.currentUser);

  Future<User> inscrire(String email, String motDePasse) async =>
      (await _auth.createUserWithEmailAndPassword(email: email, password: motDePasse)).user!;

  Future<User> connecter(String email, String motDePasse) async =>
      (await _auth.signInWithEmailAndPassword(email: email, password: motDePasse)).user!;

  Future<void> reinitialiserMotDePasse(String email) => _auth.sendPasswordResetEmail(email: email);

  Future<void> deconnecter() => _auth.signOut();

  /// Suppression définitive : le mot de passe est redemandé (exigence de sécurité de Firebase),
  /// puis les données sont effacées avant le compte lui-même.
  Future<void> supprimerCompte(String motDePasse, Future<void> Function() effacerDonnees) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) throw FirebaseAuthException(code: 'requires-recent-login');
    await user
        .reauthenticateWithCredential(EmailAuthProvider.credential(email: user.email!, password: motDePasse))
        .timeout(const Duration(seconds: 20));
    await effacerDonnees();
    await user.delete().timeout(const Duration(seconds: 20));
  }
}
