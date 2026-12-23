# AgriSmart

**AgriSmart** est une application mobile Flutter d'aide à la décision agricole destinée aux agriculteurs tunisiens. Elle fournit des recommandations quotidiennes et expliquées d'**irrigation** et de **fertilisation**, calculées à partir de la méthode agronomique **FAO-56**, du bilan hydrique du sol et des prévisions météorologiques locales.

---

## Fonctionnalités

- **Authentification & profil agriculteur** : inscription et connexion par email/mot de passe (Firebase Auth), choix du gouvernorat et enregistrement du jeton FCM pour les notifications.
- **Gestion des parcelles** : création guidée en 3 étapes (localisation par gouvernorat, culture, type de sol, système d'irrigation, surface et débit de pompe) et suivi en temps réel de la réserve hydrique.
- **Conseils d'irrigation expliqués** : calcul de la hauteur d'eau (mm), du volume ($\text{m}^3$) et de la durée de pompage (arrondie à 5 minutes), accompagné des justifications (*« Pourquoi ce conseil ? »*).
- **Planification de la fertilisation** : recommandation de l'engrais et de la dose adaptée à la surface, avec report automatique en cas de forte pluie ($\ge 10\text{ mm}$) ou de sirocco ($\ge 40\,^\circ\text{C}$).
- **Journal des interventions** : confirmation en un clic (*« J'ai irrigué »*) qui enregistre l'intervention dans Firestore et met à jour la réserve d'eau du sol.
- **Prévisions météo à 7 jours** : récupération automatique via l'API gratuite **Open-Meteo** (sans clé API), incluant $ET_0$ FAO, précipitations, température maximale et vent (fuseau `Africa/Tunis`).
- **29 cultures tunisiennes** rangées par famille (maraîchage, céréales et fourrages, arbres et vigne), avec coefficients Kc FAO-56 et plans d'engrais.
- **Assistant agronome (chatbot IA)** : questions sur ses parcelles et cultures, **diagnostic d'une plante malade à partir d'une photo** (appareil photo ou galerie), réponses en français, en arabe ou en derja (Gemini via Firebase AI Logic).
- **Interface bilingue français / arabe** (de droite à gauche), carte OpenStreetMap et GPS, calendrier de la semaine, notifications du matin et alertes météo (sirocco, fortes pluies, vent), suivi des économies d'eau, espace expert agronome, fonctionnement hors ligne.

---

## Stack technique

| Composant | Technologie |
| --- | --- |
| Framework mobile | Flutter (Dart `>=3.4.0 <4.0.0`) |
| Gestion d'état | `provider` (`^6.1.2`) |
| Backend & Auth | `firebase_core`, `firebase_auth`, `cloud_firestore` |
| Notifications | `firebase_messaging` (FCM) |
| Météo | API [Open-Meteo](https://open-meteo.com/) via `http` (`^1.2.2`) |
| Interface | Material 3 (`material_ui`) |
| Assistant IA | `firebase_ai` (Gemini Developer API via Firebase AI Logic), `image_picker` |
| Carte et position | `flutter_map` (OpenStreetMap), `geolocator` |
| Rappels locaux | `flutter_local_notifications`, `timezone`, `shared_preferences` |

---

## Prérequis

- [Flutter SDK](https://docs.flutter.dev/get-started/install) compatible avec Dart `>=3.4.0 <4.0.0`
- Android Studio / SDK Android (ou un appareil physique en mode développeur)
- *(Optionnel, pour utiliser votre propre projet Firebase)* [Firebase CLI](https://firebase.google.com/docs/cli) et `flutterfire_cli`

---

## Installation et lancement

### 1. Cloner le dépôt et installer les dépendances

```bash
git clone https://github.com/talelelamriii/agrismart.git
cd agrismart
flutter pub get
```

### 2. Configuration Firebase

Le projet inclut déjà une configuration Android (`firebase.json`, `lib/firebase_options.dart`, `android/app/google-services.json`).  
Si vous souhaitez connecter **votre propre projet Firebase** :

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

Dans la console Firebase, vérifiez que les services suivants sont activés :
- **Authentication** : fournisseur **Email/Mot de passe**
- **Cloud Firestore** : base de données créée (identifiant `default`)
- **Règles de sécurité** : Firestore Database → onglet **Règles** → coller le contenu de `firestore.rules` → **Publier**
- **Firebase AI Logic** (chatbot) : **AI Logic** → **Commencer** → **Gemini Developer API** (gratuit, plan Spark). Aucune clé à copier dans le code ; le nom du modèle est dans `lib/services/assistant_service.dart`. Pour la démonstration, App Check n'est pas imposé (App Check → APIs → Firebase AI Logic → *Unenforce*).
- **Compte expert agronome** : Firestore → `utilisateurs/{uid}` → champ `role` = `expert` (impossible depuis l'application, les règles l'interdisent)

### 3. Lancer l'application

```bash
flutter run
```

### 4. Vérification statique et tests unitaires

Le moteur agronomique est totalement découplé de Flutter et de Firebase. Il peut être testé hors ligne sans émulateur :

```bash
flutter analyze
flutter test
```

---

## Architecture du projet (MVC)

Le projet suit une architecture **Modèle-Vue-Contrôleur (MVC)** alignée sur le diagramme de classes :

```text
lib/
├── main.dart                     # Point d'entrée : Firebase, Providers, langue
├── firebase_options.dart         # Configuration générée par FlutterFire
├── models/                       # Entités métier : Parcelle, Culture (Kc FAO-56), Recommandation, Intervention…
├── data/
│   ├── referentiel.dart          # 29 cultures, sols, systèmes, plans d'engrais, seuils métier
│   ├── gouvernorats.dart         # 24 gouvernorats et coordonnées
│   └── base.dart                 # Base Firestore « default »
├── l10n/                         # Traductions arabes, t('…')
├── services/                     # Logique métier et intégrations externes
│   ├── moteur_agronomique.dart   # ★ Calculs FAO-56 : bilan hydrique, irrigation, engrais
│   ├── meteo_service.dart        # Open-Meteo (7 jours) + cache hors ligne
│   ├── assistant_service.dart    # Chatbot : Gemini via Firebase AI Logic (texte + photo)
│   ├── consigne_assistant.dart   # Consignes et contexte des parcelles envoyés au chatbot
│   ├── alertes.dart              # Sirocco, fortes pluies, vent fort
│   ├── rappel_service.dart       # Notifications locales du matin et de la veille
│   ├── referentiel_service.dart  # Valeurs de l'expert (Firestore)
│   ├── localisation_service.dart # GPS
│   ├── auth_service.dart
│   └── notification_service.dart # Jeton FCM
├── repositories/                 # Accès Cloud Firestore : parcelles, interventions
├── controllers/                  # ChangeNotifier / Provider
│   ├── auth_controller.dart
│   ├── parcelle_controller.dart
│   ├── recommandation_controller.dart  # Appelle le moteur agronomique
│   ├── journal_controller.dart
│   ├── reglages_controller.dart
│   └── assistant_controller.dart       # Conversation du chatbot
└── views/                        # Écrans : connexion, accueil, parcelle (carte), conseil, calendrier,
                                  # journal, assistant, alertes, économies, profil, expert
test/
├── moteur_agronomique_test.dart  # Calculs FAO-56
├── referentiel_test.dart         # Cultures, Kc, engrais, traductions
└── assistant_test.dart           # Consignes du chatbot
```

---

## Moteur agronomique (FAO-56)

**Où est le code ?** Tout le calcul est dans `lib/services/moteur_agronomique.dart` (classe `MoteurAgronomique`, sans Flutter ni Firebase), appelé par `RecommandationController` :

1. `MeteoService` lit l'$ET_0$ du jour sur Open-Meteo ;
2. `Culture.kcAuJour()` (`lib/models/culture.dart`) donne le Kc selon le stade de la culture ;
3. `calculerETc()` : $ET_c = K_c \times ET_0$ ;
4. `besoinIrrigation()` : décision et dose du jour ; `planIrrigation()` : programme de la semaine ; `planifierEngrais()` : date de l'engrais.

Les calculs implémentés dans `lib/services/moteur_agronomique.dart` s'appuient sur le référentiel de `lib/data/referentiel.dart` *(valeurs de référence à valider par un expert agronome)* :

- **Évapotranspiration culturale** : $ET_c = K_c(\text{jour}) \times ET_0$
- **Déclenchement de l'irrigation** : conseillée si la réserve d'eau du sol passe sous **45 %** et que les précipitations prévues sous 48 h sont inférieures à **5 mm**.
- **Volume à apporter** : besoin net sur les 3 prochains jours (en déduisant **80 %** de pluie efficace, minimum 4 mm), divisé par l'efficience du système d'irrigation, puis converti en $\text{m}^3$ ($1\text{ mm} \times 1\text{ ha} = 10\text{ m}^3$) et en heures de pompage si le débit est renseigné.
- **Mise à jour post-irrigation** : la confirmation remonte la réserve du sol à **85 %**.

### Référentiel intégré

- **29 cultures** (Kc : FAO-56, tableau 12 ; stades : tableau 11, climat méditerranéen) :
  - *Maraîchage* : tomate, piment, pomme de terre, pastèque, melon, oignon, ail, carotte, laitue, artichaut, fraise, fève, petit pois, concombre, courgette, aubergine ;
  - *Céréales et fourrages* : blé, orge, maïs, luzerne ;
  - *Arbres et vigne* : olivier, agrumes, palmier dattier, vigne, amandier, pêcher et abricotier, pommier et poirier, grenadier, figuier (Kc moyen annuel).
- **Sols (réserve utile)** : Sableux (`60 mm`), Limoneux (`100 mm`), Argileux (`140 mm`), Non précisé (`90 mm`).
- **Systèmes d'irrigation (efficience)** : Goutte-à-goutte (`90 %`), Aspersion (`75 %`), Gravitaire (`60 %`).
- **Gouvernorats** : les 24 gouvernorats de Tunisie, avec détection du plus proche par GPS.

---

## Modèle de données Firestore

```text
utilisateurs/{uid}                      # Profil de l'agriculteur (nom, email, gouvernorat, langue, unité, tokenFcm)
utilisateurs/{uid}/parcelles/{id}       # Caractéristiques des parcelles et réserve d'eau actuelle
utilisateurs/{uid}/interventions/{id}   # Historique des irrigations et apports d'engrais
referentiel/actuel                      # Coefficients et règles modifiés par l'expert agronome
```

---
