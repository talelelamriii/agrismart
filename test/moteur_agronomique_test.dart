import 'package:agrismart/models/parcelle.dart';
import 'package:agrismart/models/prevision_meteo.dart';
import 'package:agrismart/services/moteur_agronomique.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const moteur = MoteurAgronomique();
  final lundi = DateTime(2026, 11, 16);
  // Semaine de la démonstration : sirocco jeudi, 12 mm de pluie samedi.
  final et0 = <double>[5.5, 5.8, 5.0, 7.5, 6.0, 2.5, 3.5];
  final pluie = <double>[0, 0, 0, 0, 0, 12, 0];
  final temp = <double>[27, 28, 26, 42, 30, 21, 22];
  final prev = [
    for (var i = 0; i < 7; i++)
      PrevisionMeteo(date: lundi.add(Duration(days: i)), tempMax: temp[i], pluieMm: pluie[i], et0Mm: et0[i]),
  ];

  Parcelle tomates({double reserve = 0.35, double debit = 115}) => Parcelle(
        id: 'p1', nom: 'Tomates Bouzelfa', codeCulture: 'tomate', codeSol: 'limon', codeIrrigation: 'goutte',
        surfaceHa: 1, latitude: 36.68, longitude: 10.58, localite: 'Menzel Bouzelfa',
        datePlantation: lundi.subtract(const Duration(days: 80)), // mi-saison : Kc = 1,15
        debitPompeM3h: debit, reserveEau: reserve,
      );

  test('sol sec : conseil d\'irrigation de 1 h 50 environ', () {
    final r = moteur.besoinIrrigation(tomates(), prev)!;
    expect(r.hauteurMm, closeTo(20.8, 0.1)); // 1,15 × (5,5 + 5,8 + 5,0) / 0,9
    expect(r.volumeM3, closeTo(208, 1)); // 1 mm sur 1 ha = 10 m³
    expect(r.dureeH, closeTo(1.81, 0.01)); // 208 m³ / 115 m³/h
  });

  test('réserve suffisante : pas d\'irrigation aujourd\'hui', () {
    expect(moteur.besoinIrrigation(tomates(reserve: 0.62), prev), isNull);
  });

  test('sans débit de pompe : pas de durée, seulement des m³', () {
    expect(moteur.besoinIrrigation(tomates(debit: 0), prev)!.dureeH, isNull);
  });

  test('engrais décalé après la pluie de samedi', () {
    final r = moteur.planifierEngrais(tomates(), prev)!;
    expect(r.datePrevue, lundi.add(const Duration(days: 6))); // dimanche
    expect(r.doseKg, 50);
  });
  test('programme de la semaine : aujourd\'hui en premier, même dose que le conseil', () {
    final plan = moteur.planIrrigation(tomates(), prev);
    expect(plan.first.jour, 0);
    expect(plan.first.volumeM3, closeTo(moteur.besoinIrrigation(tomates(), prev)!.volumeM3, 0.01));
    expect(plan.map((i) => i.jour).toSet().length, plan.length); // un seul arrosage par jour
  });

  test('programme de la semaine : rien aujourd\'hui si la réserve est pleine', () {
    final plan = moteur.planIrrigation(tomates(reserve: 0.85), prev);
    expect(plan.where((i) => i.jour == 0), isEmpty);
  });
}
