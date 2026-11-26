import 'enums.dart';

class Agriculteur {
  final String id;
  final String nomComplet;
  final String email;
  final String telephone;
  final String gouvernorat;
  Langue langue;
  UniteAffichage unite;

  Agriculteur({
    required this.id,
    required this.nomComplet,
    required this.email,
    this.telephone = '',
    required this.gouvernorat,
    this.langue = Langue.fr,
    this.unite = UniteAffichage.heures,
  });

  String get prenom => nomComplet.trim().split(RegExp(r'\s+')).first;

  factory Agriculteur.fromMap(String id, Map<String, dynamic> m) => Agriculteur(
        id: id,
        nomComplet: m['nomComplet'] as String,
        email: m['email'] as String? ?? '',
        telephone: m['telephone'] as String? ?? '',
        gouvernorat: m['gouvernorat'] as String? ?? '',
        langue: Langue.values.byName(m['langue'] as String? ?? 'fr'),
        unite: UniteAffichage.values.byName(m['unite'] as String? ?? 'heures'),
      );

  Map<String, dynamic> toMap() => {
        'nomComplet': nomComplet,
        'email': email,
        'telephone': telephone,
        'gouvernorat': gouvernorat,
        'langue': langue.name,
        'unite': unite.name,
        'role': 'agriculteur',
      };
}
