import 'package:cloud_firestore/cloud_firestore.dart';

class Parcelle {
  final String id;
  final String nom;
  final String codeCulture;
  final String codeSol;
  final String codeIrrigation;
  final double surfaceHa;
  final double latitude;
  final double longitude;
  final String localite;
  final DateTime? datePlantation;

  /// Débit de la pompe en m³/h, 0 si inconnu.
  final double debitPompeM3h;

  /// Réserve d'eau du sol, de 0 (sec) à 1 (pleine).
  double reserveEau;

  Parcelle({
    required this.id,
    required this.nom,
    required this.codeCulture,
    required this.codeSol,
    required this.codeIrrigation,
    required this.surfaceHa,
    required this.latitude,
    required this.longitude,
    required this.localite,
    this.datePlantation,
    this.debitPompeM3h = 0,
    this.reserveEau = 0.5,
  });

  int joursDepuisPlantation(DateTime aujourdhui) =>
      datePlantation == null ? 9999 : aujourdhui.difference(datePlantation!).inDays;

  /// Copie de la parcelle avec l'identifiant attribué par Firestore.
  Parcelle avecId(String nouvelId) => Parcelle(
        id: nouvelId, nom: nom, codeCulture: codeCulture, codeSol: codeSol, codeIrrigation: codeIrrigation,
        surfaceHa: surfaceHa, latitude: latitude, longitude: longitude, localite: localite,
        datePlantation: datePlantation, debitPompeM3h: debitPompeM3h, reserveEau: reserveEau,
      );

  factory Parcelle.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data()!;
    return Parcelle(
      id: doc.id,
      nom: m['nom'] as String,
      codeCulture: m['culture'] as String,
      codeSol: m['sol'] as String,
      codeIrrigation: m['irrigation'] as String,
      surfaceHa: (m['surfaceHa'] as num).toDouble(),
      latitude: (m['latitude'] as num).toDouble(),
      longitude: (m['longitude'] as num).toDouble(),
      localite: m['localite'] as String? ?? '',
      datePlantation: (m['datePlantation'] as Timestamp?)?.toDate(),
      debitPompeM3h: (m['debitPompeM3h'] as num?)?.toDouble() ?? 0,
      reserveEau: (m['reserveEau'] as num?)?.toDouble() ?? 0.5,
    );
  }

  Map<String, dynamic> toMap() => {
        'nom': nom,
        'culture': codeCulture,
        'sol': codeSol,
        'irrigation': codeIrrigation,
        'surfaceHa': surfaceHa,
        'latitude': latitude,
        'longitude': longitude,
        'localite': localite,
        'datePlantation': datePlantation == null ? null : Timestamp.fromDate(datePlantation!),
        'debitPompeM3h': debitPompeM3h,
        'reserveEau': reserveEau,
      };
}
