import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

/// Base Firestore du projet. La console Firebase l'a créée sous le nom « default »
/// (sans parenthèses) : FirebaseFirestore.instance viserait « (default) », qui n'existe pas.
FirebaseFirestore get base => FirebaseFirestore.instanceFor(app: Firebase.app(), databaseId: 'default');
