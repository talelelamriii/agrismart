import '../models/enums.dart';
import 'arabe.dart';

/// Langue de l'interface, choisie au premier lancement ou dans le profil.
Langue langueActive = Langue.fr;

bool get estArabe => langueActive == Langue.ar;

/// Traduit un texte écrit en français. Les valeurs remplacent les {repères} :
/// t('Bonjour {nom}', {'nom': 'Amine'}).
/// Sans traduction connue, le français est affiché (jamais d'écran vide).
String t(String fr, [Map<String, Object> valeurs = const {}]) {
  var s = estArabe ? (arabe[fr] ?? fr) : fr;
  valeurs.forEach((cle, v) => s = s.replaceAll('{$cle}', '$v'));
  return s;
}

const joursFr = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
const joursAr = ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
const moisFr = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];
// Noms des mois utilisés en Tunisie.
const moisAr = ['جانفي', 'فيفري', 'مارس', 'أفريل', 'ماي', 'جوان', 'جويلية', 'أوت', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];

String nomJour(DateTime d) => (estArabe ? joursAr : joursFr)[d.weekday - 1];
String nomMois(int mois) => (estArabe ? moisAr : moisFr)[mois - 1];
