import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/parcelle_controller.dart';
import '../controllers/recommandation_controller.dart';
import '../data/referentiel.dart';
import '../services/referentiel_service.dart';
import 'theme.dart';

/// Espace de l'expert agronome : référentiel des cultures (Kc), plans d'engrais (NPK)
/// et règles de recommandation. Les changements s'appliquent à tous les agriculteurs.
class ExpertScreen extends StatefulWidget {
  const ExpertScreen({super.key});
  @override
  State<ExpertScreen> createState() => _ExpertScreenState();
}

class _ExpertScreenState extends State<ExpertScreen> {
  final _champs = <String, TextEditingController>{};
  bool enregistrement = false;
  String? erreur;

  @override
  void initState() {
    super.initState();
    _remplir();
  }

  @override
  void dispose() {
    for (final c in _champs.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _c(String cle) => _champs.putIfAbsent(cle, TextEditingController.new);

  void _remplir() {
    for (final c in Referentiel.cultures.values) {
      _c('${c.code}.kcInitial').text = formatNombre(c.kcInitial, 2);
      _c('${c.code}.kcMilieu').text = formatNombre(c.kcMilieu, 2);
      _c('${c.code}.kcFin').text = formatNombre(c.kcFin, 2);
    }
    for (final p in Referentiel.plansFertilisation) {
      _c('${p.codeCulture}.dose').text = formatNombre(p.doseKgHa, 0);
    }
    _c('seuilReserve').text = formatNombre(Referentiel.seuilReserve * 100, 0);
    _c('reserveApresIrrigation').text = formatNombre(Referentiel.reserveApresIrrigation * 100, 0);
    _c('pluieAnnuleIrrigationMm').text = formatNombre(Referentiel.pluieAnnuleIrrigationMm, 1);
    _c('pluieForteMm').text = formatNombre(Referentiel.pluieForteMm, 1);
    _c('partPluieEfficace').text = formatNombre(Referentiel.partPluieEfficace * 100, 0);
  }

  double? _v(String cle) => double.tryParse(_c(cle).text.trim().replaceAll(',', '.'));

  Future<void> _enregistrer() async {
    final cultures = <String, dynamic>{};
    for (final c in Referentiel.cultures.values) {
      final kc = [_v('${c.code}.kcInitial'), _v('${c.code}.kcMilieu'), _v('${c.code}.kcFin')];
      if (kc.any((x) => x == null || x <= 0 || x >= 2)) {
        setState(() => erreur = t('Kc invalide pour {culture} : un nombre entre 0 et 2.', {'culture': t(c.nom)}));
        return;
      }
      cultures[c.code] = {'kcInitial': kc[0], 'kcMilieu': kc[1], 'kcFin': kc[2]};
    }
    final valeurs = {
      'cultures': cultures,
      'doses': {for (final p in Referentiel.plansFertilisation) p.codeCulture: _v('${p.codeCulture}.dose')},
      'regles': {
        'seuilReserve': (_v('seuilReserve') ?? -1) / 100,
        'reserveApresIrrigation': (_v('reserveApresIrrigation') ?? -1) / 100,
        'pluieAnnuleIrrigationMm': _v('pluieAnnuleIrrigationMm'),
        'pluieForteMm': _v('pluieForteMm'),
        'partPluieEfficace': (_v('partPluieEfficace') ?? -1) / 100,
      },
    };
    setState(() {
      enregistrement = true;
      erreur = null;
    });
    Referentiel.appliquer(valeurs);
    try {
      await ReferentielService().enregistrer();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        enregistrement = false;
        erreur = t("Enregistrement refusé : vérifiez votre connexion et que votre compte a bien le rôle « expert ».");
      });
      return;
    }
    if (!mounted) return;
    _remplir();
    setState(() => enregistrement = false);
    // Les conseils affichés sont recalculés avec les nouvelles valeurs.
    final conseils = context.read<RecommandationController>();
    for (final p in context.read<ParcelleController>().parcelles) {
      conseils.calculer(p);
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('Référentiel enregistré : il s’applique à tous les agriculteurs.'))));
  }

  Widget _champ(String cle, String libelle, {String? suffixe}) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: TextField(
            controller: _c(cle),
            enabled: !enregistrement,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: libelle, suffixText: suffixe, isDense: true),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(t('Référentiel agronomique')), backgroundColor: AgriColors.creme),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Text(t('Valeurs FAO-56 utilisées par le moteur de calcul. Vos modifications s’appliquent à tous les agriculteurs.'),
              style: const TextStyle(color: AgriColors.gris)),
          TitreSection(t('Cultures : coefficients Kc et dose d’engrais')),
          for (final c in Referentiel.cultures.values)
            CarteAgri(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t(c.nom), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 10),
                Row(children: [
                  _champ('${c.code}.kcInitial', t('Kc début')),
                  _champ('${c.code}.kcMilieu', t('Kc milieu')),
                  _champ('${c.code}.kcFin', t('Kc fin')),
                ]),
                if (_champs.containsKey('${c.code}.dose')) ...[
                  const SizedBox(height: 10),
                  Row(children: [_champ('${c.code}.dose', t('Engrais'), suffixe: t('kg/ha'))]),
                ],
              ]),
            ),
          TitreSection(t('Règles de recommandation')),
          CarteAgri(
            child: Column(children: [
              Row(children: [
                _champ('seuilReserve', t('Irriguer sous'), suffixe: '%'),
                _champ('reserveApresIrrigation', t('Réserve après irrigation'), suffixe: '%'),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                _champ('pluieAnnuleIrrigationMm', t('Pluie qui annule (48 h)'), suffixe: uMm),
                _champ('pluieForteMm', t('Forte pluie (engrais)'), suffixe: uMm),
              ]),
              const SizedBox(height: 12),
              Row(children: [_champ('partPluieEfficace', t('Part de pluie efficace'), suffixe: '%')]),
            ]),
          ),
          if (erreur != null) Bandeau(message: erreur!),
          const SizedBox(height: 16),
          FilledButton(onPressed: enregistrement ? null : _enregistrer, child: enregistrement ? const Rouage() : Text(t('Enregistrer pour tous'))),
          const SizedBox(height: 8),
          TextButton(
            onPressed: enregistrement
                ? null
                : () {
                    Referentiel.reinitialiser();
                    setState(_remplir);
                  },
            child: Text(t('Revenir aux valeurs FAO-56 de départ')),
          ),
        ],
      ),
    );
  }
}
