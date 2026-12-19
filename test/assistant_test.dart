import 'package:agrismart/models/parcelle.dart';
import 'package:agrismart/models/prevision_meteo.dart';
import 'package:agrismart/services/consigne_assistant.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final lundi = DateTime(2026, 12, 21);
  final tomates = Parcelle(
    id: 'p1', nom: 'Tomates Bouzelfa', codeCulture: 'tomate', codeSol: 'limon', codeIrrigation: 'goutte',
    surfaceHa: 1.5, latitude: 36.68, longitude: 10.58, localite: 'Menzel Bouzelfa',
    datePlantation: lundi.subtract(const Duration(days: 80)), reserveEau: 0.4,
  );

  test("les consignes décrivent les parcelles et la météo de l'agriculteur", () {
    final prev = [
      for (var i = 0; i < 7; i++)
        PrevisionMeteo(date: lundi.add(Duration(days: i)), tempMax: i == 1 ? 41 : 20, pluieMm: i == 2 ? 6 : 0, et0Mm: 4),
    ];
    final c = consigneAssistant(parcelles: [tomates], previsions: {'p1': prev}, aujourdhui: lundi);
    expect(c, contains('« Tomates Bouzelfa » : Tomate, 1.50 ha, Menzel Bouzelfa, stade : floraison / récolte'));
    expect(c, contains("réserve d'eau du sol 40 %"));
    expect(c, contains('22/12 : 41 °C, pluie 0 mm, sirocco'));
    expect(c, contains("pas d'irrigation nécessaire"));
    expect(c, contains('Ne donne jamais de dose de pesticide inventée'));
  });

  test('sans parcelle, les consignes le disent', () {
    expect(consigneAssistant(parcelles: const [], aujourdhui: lundi), contains("pas encore enregistré de parcelle"));
  });

  test('le Markdown du modèle devient du texte simple', () {
    expect(texteSansMarkdown('## Diagnostic\n**Mildiou** probable\n* retirez les feuilles\n- aérez'),
        'Diagnostic\nMildiou probable\n• retirez les feuilles\n• aérez');
  });
}
