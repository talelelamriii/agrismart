import '../data/referentiel.dart';
import '../models/enums.dart';
import '../models/parcelle.dart';
import '../models/prevision_meteo.dart';
import '../models/recommandation.dart';

/// Consignes données à l'assistant agronome au début de chaque conversation.
/// Fonction pure (ni Flutter ni Firebase) : testée dans test/assistant_test.dart.
/// Le contexte des parcelles permet à l'agriculteur de parler de « mes tomates »
/// sans tout réexpliquer.
String consigneAssistant({
  required List<Parcelle> parcelles,
  Map<String, List<PrevisionMeteo>> previsions = const {},
  Map<String, Recommandation?> irrigation = const {},
  DateTime? aujourdhui,
}) {
  final date = aujourdhui ?? DateTime.now();
  final b = StringBuffer()
    ..writeln("Tu es « l'agronome AgriSmart », un ingénieur agronome tunisien qui conseille des agriculteurs "
        "(maraîchage, arboriculture, céréales) dans l'application AgriSmart.")
    ..writeln('Règles :')
    ..writeln("- Réponds dans la langue de l'agriculteur : français, arabe standard ou derja tunisienne.")
    ..writeln('- Sois concret et court : 4 à 8 lignes, des phrases simples, sans jargon.')
    ..writeln("- Pour une photo de plante : dis ce que tu vois, la maladie, le ravageur ou la carence le plus probable, "
        'ton niveau de confiance (élevé, moyen ou faible), ce qu\'il faut faire tout de suite '
        "(gestes de culture d'abord, puis type de traitement), et comment l'éviter la prochaine fois.")
    ..writeln("- Ne donne jamais de dose de pesticide inventée : dis de suivre l'étiquette d'un produit homologué en Tunisie "
        "et de demander conseil au CRDA ou à un vendeur agréé.")
    ..writeln("- Si la photo est floue, trop loin, ou ne montre pas une plante, demande une autre photo (feuille de près, à la lumière du jour).")
    ..writeln("- Si tu n'es pas sûr, dis-le et conseille de montrer la plante à un agronome ou au CRDA.")
    ..writeln("- Pour l'irrigation et l'engrais, rappelle que le conseil du jour d'AgriSmart est calculé avec la méthode FAO-56 et la météo.")
    ..writeln("- Réponds seulement aux questions d'agriculture ; sinon, ramène poliment la discussion aux cultures.")
    ..writeln()
    ..writeln('Date : ${_jj(date.day)}/${_jj(date.month)}/${date.year}.');
  if (parcelles.isEmpty) {
    b.writeln("L'agriculteur n'a pas encore enregistré de parcelle.");
    return b.toString();
  }
  b.writeln("Parcelles de l'agriculteur :");
  for (final p in parcelles) {
    final culture = Referentiel.cultures[p.codeCulture];
    final infos = <String>[
      culture?.nom ?? p.codeCulture,
      '${p.surfaceHa.toStringAsFixed(p.surfaceHa == p.surfaceHa.roundToDouble() ? 0 : 2)} ha',
      if (p.localite.isNotEmpty) p.localite,
      if (culture != null && culture.dureesStades.length == 4 && p.datePlantation != null)
        'stade : ${_stades[culture.stade(p.joursDepuisPlantation(date))]}',
      'sol ${(Referentiel.sols[p.codeSol]?.nom ?? p.codeSol).toLowerCase()}',
      (Referentiel.irrigations[p.codeIrrigation]?.nom ?? p.codeIrrigation).toLowerCase(),
      "réserve d'eau du sol ${(p.reserveEau * 100).round()} %",
    ];
    b.writeln('- « ${p.nom} » : ${infos.join(', ')}.');
    final prev = previsions[p.id];
    if (prev != null && prev.isNotEmpty) {
      final jours = prev.take(3).map((j) => '${_jj(j.date.day)}/${_jj(j.date.month)} : ${j.tempMax.round()} °C, '
          'pluie ${j.pluieMm.toStringAsFixed(0)} mm${j.estSirocco ? ', sirocco' : ''}');
      b.writeln('  Météo : ${jours.join(' ; ')}.');
      final r = irrigation[p.id];
      b.writeln(r == null
          ? "  Conseil AgriSmart du jour : pas d'irrigation nécessaire."
          : "  Conseil AgriSmart du jour : irriguer ${r.volumeM3.round()} m³"
              "${r.dureeH != null ? ' (environ ${r.dureeH!.toStringAsFixed(1)} h de pompage)' : ''}.");
    }
  }
  return b.toString();
}

const _stades = {
  StadeCulture.initial: 'jeune plantation',
  StadeCulture.developpement: 'croissance',
  StadeCulture.miSaison: 'floraison / récolte',
  StadeCulture.fin: 'fin de cycle',
};

String _jj(int n) => n.toString().padLeft(2, '0');

/// Le modèle répond parfois en Markdown : on garde un texte simple et lisible.
String texteSansMarkdown(String s) {
  var r = s.replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (m) => m[1]!);
  r = r.replaceAllMapped(RegExp(r'^#{1,6}[ \t]*', multiLine: true), (_) => '');
  r = r.replaceAllMapped(RegExp(r'^[ \t]*[\*\-][ \t]+', multiLine: true), (_) => '• ');
  r = r.replaceAllMapped(RegExp(r'\*(\S[^*\n]*?)\*'), (m) => m[1]!);
  return r.trim();
}
