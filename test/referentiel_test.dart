import 'package:agrismart/data/referentiel.dart';
import 'package:agrismart/l10n/arabe.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(Referentiel.reinitialiser);

  test('le référentiel couvre les principales cultures tunisiennes', () {
    expect(Referentiel.cultures.length, greaterThanOrEqualTo(25));
  });

  test('chaque culture a des Kc plausibles (FAO-56) et 0 ou 4 stades', () {
    for (final c in Referentiel.cultures.values) {
      for (final kc in [c.kcInitial, c.kcMilieu, c.kcFin]) {
        expect(kc, inInclusiveRange(0.2, 1.3), reason: c.code);
      }
      expect(c.dureesStades.length, anyOf(0, 4), reason: c.code);
      expect(c.dureesStades.every((j) => j > 0), isTrue, reason: c.code);
    }
  });

  test('chaque culture est rangée dans une famille et a un plan d\'engrais', () {
    final rangees = Referentiel.groupes.values.expand((codes) => codes).toList();
    expect(rangees.toSet().length, rangees.length, reason: 'une culture rangée deux fois');
    for (final code in Referentiel.cultures.keys) {
      expect(rangees, contains(code));
      expect(Referentiel.plansFertilisation.where((p) => p.codeCulture == code), hasLength(1), reason: code);
    }
  });

  test('chaque culture, famille et engrais est traduit en arabe', () {
    final textes = {
      ...Referentiel.cultures.values.map((c) => c.nom),
      ...Referentiel.groupes.keys,
      ...Referentiel.plansFertilisation.map((p) => p.engrais),
    };
    for (final fr in textes) {
      expect(arabe.containsKey(fr), isTrue, reason: fr);
    }
  });
}
