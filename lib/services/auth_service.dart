import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<User?> get changements => _auth.authStateChanges();
  String? get uid => _auth.currentUser?.uid;

  Future<String> inscrire(String email, String motDePasse) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: motDePasse);
    return cred.user!.uid;
  }

  Future<String> connecter(String email, String motDePasse) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email, password: motDePasse);
    return cred.user!.uid;
  }

  Future<void> deconnecter() => _auth.signOut();
}
