# AgriSmart : premier code (semaine 4)

Squelette de l'application Flutter, organisé comme le diagramme de classes (architecture MVC).

## Lancer le projet

1. Créer un projet Flutter vide et copier ce dossier par-dessus :
   `flutter create agrismart` puis remplacer `lib/`, `test/` et `pubspec.yaml`.
2. `flutter pub get`
3. Lier Firebase (crée `lib/firebase_options.dart`, absent de ce dossier) :
   `dart pub global activate flutterfire_cli` puis `flutterfire configure`.
4. Dans la console Firebase : activer **Authentication > Email/Mot de passe** et créer la base **Cloud Firestore**.
5. `flutter run`

Tester le moteur agronomique seul (sans Firebase ni téléphone) : `flutter test`.

## Structure (correspond au diagramme de classes)

| Dossier | Couche MVC | Contenu |
| --- | --- | --- |
| `lib/models/` | Modèle | Parcelle, Culture, TypeSol, SystemeIrrigation, PrevisionMeteo, Recommandation, Intervention, Agriculteur, énumérations |
| `lib/data/referentiel.dart` | Modèle | Coefficients FAO-56, sols, systèmes, plans de fertilisation, règles (à valider par l'expert agronome) |
| `lib/services/` | Modèle | MoteurAgronomique (calcul), MeteoService (Open-Meteo), AuthService, NotificationService |
| `lib/repositories/` | Modèle | Accès à Cloud Firestore : parcelles, interventions |
| `lib/controllers/` | Contrôleur | AuthController, ParcelleController, RecommandationController (Provider) |
| `lib/views/` | Vue | Connexion, tableau de bord, ajout de parcelle (3 étapes), conseil expliqué, charte graphique |
| `test/` | | Tests unitaires du moteur agronomique |

## Données dans Firestore

```
utilisateurs/{uid}                      profil de l'agriculteur, tokenFcm
utilisateurs/{uid}/parcelles/{id}       parcelles et réserve d'eau du sol
utilisateurs/{uid}/interventions/{id}   journal des irrigations et engrais
```

## Fait / à faire

- Fait : inscription et connexion, ajout et liste des parcelles, prévisions Open-Meteo, calcul du conseil d'irrigation et de la date d'engrais, « J'ai irrigué » enregistré dans le journal, test du moteur.
- Semaine 5 : carte Google Maps à l'étape 1, écrans journal, calendrier et profil, interface en arabe.
- Semaine 6 : notification quotidienne (tâche planifiée), alerte sirocco, tests sur téléphone.

Ce code n'a pas encore été compilé : lancer `flutter analyze` après l'installation et corriger les éventuels avertissements de version.
