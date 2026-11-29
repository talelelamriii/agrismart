/// Position par défaut de chaque gouvernorat (latitude, longitude, localité),
/// utilisée pour la météo en attendant la carte Google Maps (semaine 5).
const coordonneesGouvernorats = <String, (double, double, String)>{
  'Ariana': (36.86, 10.19, 'Ariana'),
  'Béja': (36.73, 9.18, 'Béja'),
  'Ben Arous': (36.75, 10.23, 'Ben Arous'),
  'Bizerte': (37.27, 9.87, 'Bizerte'),
  'Gabès': (33.88, 10.10, 'Gabès'),
  'Gafsa': (34.43, 8.78, 'Gafsa'),
  'Jendouba': (36.50, 8.78, 'Jendouba'),
  'Kairouan': (35.68, 10.10, 'Kairouan'),
  'Kasserine': (35.17, 8.83, 'Kasserine'),
  'Kébili': (33.70, 8.97, 'Kébili'),
  'Le Kef': (36.17, 8.70, 'Le Kef'),
  'Mahdia': (35.50, 11.06, 'Mahdia'),
  'Manouba': (36.81, 10.10, 'Manouba'),
  'Médenine': (33.35, 10.50, 'Médenine'),
  'Monastir': (35.77, 10.83, 'Monastir'),
  'Nabeul (Cap Bon)': (36.68, 10.58, 'Menzel Bouzelfa'),
  'Sfax': (34.74, 10.76, 'Sfax'),
  'Sidi Bouzid': (35.04, 9.48, 'Sidi Bouzid'),
  'Siliana': (36.08, 9.37, 'Siliana'),
  'Sousse': (35.83, 10.64, 'Sousse'),
  'Tataouine': (32.93, 10.45, 'Tataouine'),
  'Tozeur': (33.92, 8.13, 'Tozeur'),
  'Tunis': (36.80, 10.18, 'Tunis'),
  'Zaghouan': (36.40, 10.14, 'Zaghouan'),
};

const gouvernoratParDefaut = 'Nabeul (Cap Bon)';

/// Renvoie le gouvernorat s'il est connu, sinon celui par défaut.
String gouvernoratValide(String? g) =>
    g != null && coordonneesGouvernorats.containsKey(g) ? g : gouvernoratParDefaut;

(double, double, String) positionGouvernorat(String? g) => coordonneesGouvernorats[gouvernoratValide(g)]!;

/// Gouvernorat dont le centre est le plus proche d'un point (repère posé sur la carte).
String gouvernoratLePlusProche(double lat, double lon) {
  var meilleur = gouvernoratParDefaut;
  var distance = double.infinity;
  coordonneesGouvernorats.forEach((nom, pos) {
    final d = (pos.$1 - lat) * (pos.$1 - lat) + (pos.$2 - lon) * (pos.$2 - lon);
    if (d < distance) {
      distance = d;
      meilleur = nom;
    }
  });
  return meilleur;
}
