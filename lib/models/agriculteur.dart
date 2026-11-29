import 'enums.dart';

class Agriculteur {
  final String id;
  final String nomComplet;
  final String email;
  final String telephone;
  final String gouvernorat;
  Langue langue;
  UniteAffichage unite;

  /// « agriculteur » ou « expert » (expert agronome : gère le référentiel).
  /// Attribué uniquement depuis la console Firebase, jamais par l'application.
  final String role;

  /// Pratique habituelle déclarée (m³ d'eau par semaine, toutes parcelles), 0 si non déclarée.
  /// Sert au tableau des économies.
  final double pratiqueM3Semaine;

  Agriculteur({
    required this.id,
    required this.nomComplet,
    required this.email,
    this.telephone = '',
    required this.gouvernorat,
    this.langue = Langue.fr,
    this.unite = UniteAffichage.heures,
    this.role = 'agriculteur',
    this.pratiqueM3Semaine = 0,
  });

  bool get estExpert => role == 'expert';

  String get prenom => nomComplet.trim().split(RegExp(r'\s+')).first;

  String get initiales {
    final mots = nomComplet.trim().split(RegExp(r'\s+')).where((m) => m.isNotEmpty).toList();
    if (mots.isEmpty) return '?';
    return mots.take(2).map((m) => m[0].toUpperCase()).join();
  }

  Agriculteur copie({
    String? nomComplet,
    String? telephone,
    String? gouvernorat,
    Langue? langue,
    UniteAffichage? unite,
    double? pratiqueM3Semaine,
  }) =>
      Agriculteur(
        id: id,
        nomComplet: nomComplet ?? this.nomComplet,
        email: email,
        telephone: telephone ?? this.telephone,
        gouvernorat: gouvernorat ?? this.gouvernorat,
        langue: langue ?? this.langue,
        unite: unite ?? this.unite,
        role: role,
        pratiqueM3Semaine: pratiqueM3Semaine ?? this.pratiqueM3Semaine,
      );

  factory Agriculteur.fromMap(String id, Map<String, dynamic> m) => Agriculteur(
        id: id,
        nomComplet: m['nomComplet'] as String,
        email: m['email'] as String? ?? '',
        telephone: m['telephone'] as String? ?? '',
        gouvernorat: m['gouvernorat'] as String? ?? '',
        langue: Langue.values.asNameMap()[m['langue']] ?? Langue.fr,
        unite: UniteAffichage.values.asNameMap()[m['unite']] ?? UniteAffichage.heures,
        role: m['role'] as String? ?? 'agriculteur',
        pratiqueM3Semaine: (m['pratiqueM3Semaine'] as num?)?.toDouble() ?? 0,
      );

  /// Le rôle n'est pas écrit ici : il ne change jamais depuis l'application
  /// (voir firestore.rules). Il est ajouté seulement à la création du profil.
  Map<String, dynamic> toMap() => {
        'nomComplet': nomComplet,
        'email': email,
        'telephone': telephone,
        'gouvernorat': gouvernorat,
        'langue': langue.name,
        'unite': unite.name,
        'pratiqueM3Semaine': pratiqueM3Semaine,
      };
}
