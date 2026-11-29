import '../models/prevision_meteo.dart';

enum TypeAlerte { sirocco, fortePluie, ventFort }

/// Événement météo extrême à venir (V2 : alertes météo extrêmes).
class AlerteMeteo {
  final TypeAlerte type;
  final DateTime date;
  final String localite;
  final PrevisionMeteo jour;

  const AlerteMeteo({required this.type, required this.date, required this.localite, required this.jour});
}

/// Seuils d'alerte (Institut national de la météorologie, simplifiés).
const seuilSiroccoC = 40.0;
const seuilFortePluieMm = 20.0;
const seuilVentFortKmh = 50.0;

/// Une seule alerte par jour et par lieu, la plus grave d'abord.
List<AlerteMeteo> detecterAlertes(List<PrevisionMeteo> prev, String localite) => [
      for (final j in prev)
        if (j.tempMax >= seuilSiroccoC)
          AlerteMeteo(type: TypeAlerte.sirocco, date: j.date, localite: localite, jour: j)
        else if (j.pluieMm >= seuilFortePluieMm)
          AlerteMeteo(type: TypeAlerte.fortePluie, date: j.date, localite: localite, jour: j)
        else if (j.ventKmh >= seuilVentFortKmh)
          AlerteMeteo(type: TypeAlerte.ventFort, date: j.date, localite: localite, jour: j),
    ];
