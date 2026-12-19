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
| `lib/services/` | Modèle | MoteurAgronomique (**calcul des conseils**, `moteur_agronomique.dart`), MeteoService (Open-Meteo), AssistantService (chatbot Gemini), AuthService, NotificationService |
| `lib/repositories/` | Modèle | Accès à Cloud Firestore : parcelles, interventions |
| `lib/controllers/` | Contrôleur | AuthController, ParcelleController, RecommandationController, JournalController, AssistantController (Provider) |
| `lib/views/` | Vue | Connexion, tableau de bord, ajout de parcelle (3 étapes), conseil expliqué, charte graphique |
| `test/` | | Tests unitaires : moteur agronomique, référentiel des cultures, consignes du chatbot |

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

## Fonctionnalités (version 1.0)

| Domaine | Ce que fait l'application |
|---|---|
| Langue | Choix au premier lancement, français ou arabe (interface de droite à gauche), modifiable dans le profil |
| Compte | Inscription (connexion automatique), connexion, mot de passe oublié, profil, déconnexion, suppression du compte |
| Parcelles | Ajout en 3 étapes avec carte OpenStreetMap et bouton « Ma position » (GPS), 29 cultures rangées par famille (maraîchage, céréales et fourrages, arbres et vigne), modification, suppression |
| Conseils | Irrigation du jour (FAO-56), engrais décalé avant pluie ou sirocco, météo 7 jours, « J'ai irrigué » avec annulation |
| Calendrier | Programme des 7 prochains jours, toutes parcelles |
| Journal | Historique, bilan du mois, ajout manuel, modification, suppression |
| Notifications | Conseil du matin à l'heure choisie, alertes météo la veille à 18 h (programmées sur le téléphone, sans serveur) |
| Alertes météo (V2) | Sirocco, fortes pluies, vent fort, avec conseils adaptés |
| Économies (V2) | Eau utilisée par semaine comparée à la pratique habituelle, m³ et dinars économisés |
| Assistant agronome | Chatbot (Gemini via Firebase AI Logic) qui connaît les parcelles et la météo de l'agriculteur ; diagnostic d'une plante malade à partir d'une photo (appareil photo ou galerie) ; réponses en français, en arabe ou en derja |
| Expert agronome | Modifie les coefficients Kc, les doses d'engrais et les règles de calcul pour tous les agriculteurs |
| Hors ligne | Dernière météo et données Firestore gardées sur le téléphone |

## Où se trouve le calcul des conseils ?

Tout le calcul est dans `lib/services/moteur_agronomique.dart` (classe `MoteurAgronomique`), sans Flutter ni Firebase :

1. `MeteoService` lit l'ET0 du jour sur Open-Meteo (évapotranspiration de référence, mm).
2. `Culture.kcAuJour()` (`lib/models/culture.dart`) donne le coefficient Kc selon le stade de la culture.
3. `calculerETc()` : **ETc = Kc × ET0** (méthode FAO-56).
4. `besoinIrrigation()` : pas d'irrigation si la réserve du sol est à 45 % ou plus, ou si 5 mm de pluie ou plus sont prévus sous 48 h ;
   sinon besoin des 3 prochains jours − 80 % de la pluie, ÷ efficience du système, × 10 × surface = m³, ÷ débit de la pompe = heures.
5. `planIrrigation()` : programme de la semaine ; `planifierEngrais()` : engrais décalé avant une forte pluie ou un sirocco.

Les valeurs (Kc, sols, seuils) sont dans `lib/data/referentiel.dart`. `RecommandationController` appelle le moteur ;
`test/moteur_agronomique_test.dart` vérifie les calculs.

## Mise en place sur Firebase (une seule fois)

1. **Règles de sécurité** : console Firebase → Firestore Database → onglet **Règles** → coller le contenu de `firestore.rules` → **Publier**.
2. **Compte expert agronome** : Firestore → collection `utilisateurs` → document du compte → champ `role` → valeur `expert`.
   Ce rôle ne peut pas être obtenu depuis l'application (les règles l'interdisent).
3. **Assistant agronome (chatbot)** : console Firebase → **AI Logic** → **Commencer** → choisir **Gemini Developer API**
   (gratuit, plan Spark). Aucune clé n'est à copier dans le code. Le nom du modèle est dans `lib/services/assistant_service.dart`.
