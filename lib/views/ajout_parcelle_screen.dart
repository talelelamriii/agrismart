import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/parcelle_controller.dart';
import '../data/referentiel.dart';
import '../models/parcelle.dart';
import '../services/localisation_service.dart';
import 'carte_position.dart';
import 'theme.dart';

/// Ajout (ou modification si [parcelle] est fournie) en 3 étapes courtes :
/// emplacement sur la carte, culture, sol et irrigation.
class AjoutParcelleScreen extends StatefulWidget {
  final Parcelle? parcelle;
  const AjoutParcelleScreen({super.key, this.parcelle});
  @override
  State<AjoutParcelleScreen> createState() => _AjoutParcelleScreenState();
}

class _AjoutParcelleScreenState extends State<AjoutParcelleScreen> {
  static const _stades = ['Jeune plantation', 'Croissance', 'Floraison / récolte', 'Fin de cycle'];
  static const _arrosages = <(String, double)>[
    ("Aujourd'hui ou hier", 0.85),
    ('Il y a 2 à 4 jours', 0.6),
    ('Il y a 5 jours ou plus', 0.4),
    ('Je ne sais pas', 0.5),
  ];
  static const _aideSol = {
    'sable': "Léger, l'eau s'infiltre vite : arrosages plus fréquents.",
    'limon': "Équilibré, garde bien l'eau.",
    'argile': "Lourd et collant, garde l'eau longtemps.",
    'inconnu': 'Une valeur moyenne sera utilisée.',
  };

  int etape = 0;
  late double latitude, longitude;
  late String gouvernorat;
  final nom = TextEditingController();
  final surface = TextEditingController(text: '1');
  final debit = TextEditingController();
  String culture = 'tomate', sol = 'limon', irrigation = 'goutte';
  int stade = 2;
  int arrosage = 3;
  String? errSurface, errDebit, erreur, infoPosition;
  bool enregistrement = false;
  bool localisation = false;

  bool get _modification => widget.parcelle != null;

  @override
  void initState() {
    super.initState();
    final p = widget.parcelle;
    if (p != null) {
      latitude = p.latitude;
      longitude = p.longitude;
      gouvernorat = gouvernoratLePlusProche(latitude, longitude);
      nom.text = p.nom;
      surface.text = formatNombre(p.surfaceHa, 2);
      debit.text = p.debitPompeM3h > 0 ? formatNombre(p.debitPompeM3h, 1) : '';
      culture = p.codeCulture;
      sol = p.codeSol;
      irrigation = p.codeIrrigation;
      stade = _stadeDepuisDate(p) ?? 2;
    } else {
      gouvernorat = gouvernoratValide(context.read<AuthController>().utilisateur?.gouvernorat);
      final pos = positionGouvernorat(gouvernorat);
      latitude = pos.$1;
      longitude = pos.$2;
    }
  }

  @override
  void dispose() {
    nom.dispose();
    surface.dispose();
    debit.dispose();
    super.dispose();
  }

  int? _stadeDepuisDate(Parcelle p) {
    final d = Referentiel.cultures[p.codeCulture]?.dureesStades ?? const [];
    if (d.length != 4 || p.datePlantation == null) return null;
    var jours = DateTime.now().difference(p.datePlantation!).inDays;
    for (var i = 0; i < 4; i++) {
      if (jours < d[i]) return i;
      jours -= d[i];
    }
    return 3;
  }

  double? _nombre(String s) => double.tryParse(s.trim().replaceAll(' ', '').replaceAll(',', '.'));

  bool get _perenne => Referentiel.cultures[culture]!.dureesStades.length != 4;

  String get _localite => positionGouvernorat(gouvernorat).$3;

  String get _nomFinal {
    final saisi = nom.text.trim();
    return saisi.isNotEmpty ? saisi : '${t(Referentiel.cultures[culture]!.nom)} ${t(_localite)}';
  }

  void _deplacer(double lat, double lon) => setState(() {
        latitude = lat;
        longitude = lon;
        gouvernorat = gouvernoratLePlusProche(lat, lon);
        infoPosition = null;
      });

  Future<void> _maPosition() async {
    setState(() {
      localisation = true;
      infoPosition = null;
    });
    final res = await LocalisationService().positionActuelle();
    if (!mounted) return;
    setState(() => localisation = false);
    if (res.erreur != null) {
      setState(() => infoPosition = res.erreur);
    } else {
      _deplacer(res.latitude!, res.longitude!);
    }
  }

  bool _etapeValide(int i) {
    if (i == 0) {
      final s = _nombre(surface.text);
      setState(() => errSurface = s == null || s <= 0
          ? t('Indiquez une surface supérieure à 0, par exemple 1,5.')
          : s > 500
              ? t('Surface très grande : vérifiez qu’elle est bien en hectares.')
              : null);
      return errSurface == null;
    }
    if (i == 2) {
      final txt = debit.text.trim();
      final d = _nombre(txt);
      setState(() => errDebit = txt.isEmpty || (d != null && d > 0 && d < 2000) ? null : t('Indiquez un nombre en m³/h, par exemple 20.'));
      return errDebit == null;
    }
    return true;
  }

  void _suivant() {
    if (!_etapeValide(etape)) return;
    FocusScope.of(context).unfocus();
    if (etape < 2) {
      setState(() => etape++);
    } else {
      _enregistrer();
    }
  }

  /// Date de plantation estimée au milieu du stade choisi.
  DateTime? _datePlantation() {
    final d = Referentiel.cultures[culture]!.dureesStades;
    if (d.length != 4) return null;
    final debut = [0, d[0], d[0] + d[1], d[0] + d[1] + d[2]][stade];
    return DateTime.now().subtract(Duration(days: debut + d[stade] ~/ 2));
  }

  Future<void> _enregistrer() async {
    if (enregistrement) return;
    for (final i in [0, 2]) {
      if (!_etapeValide(i)) {
        setState(() => etape = i);
        return;
      }
    }
    final user = context.read<AuthController>().utilisateur;
    if (user == null) return;
    final ancienne = widget.parcelle;
    final p = Parcelle(
      id: ancienne?.id ?? '',
      nom: _nomFinal,
      codeCulture: culture,
      codeSol: sol,
      codeIrrigation: irrigation,
      surfaceHa: _nombre(surface.text) ?? 0,
      latitude: latitude,
      longitude: longitude,
      localite: _localite,
      // En modification, on garde la date réelle si le stade n'a pas changé.
      datePlantation: ancienne != null && ancienne.codeCulture == culture && _stadeDepuisDate(ancienne) == stade
          ? ancienne.datePlantation
          : _datePlantation(),
      debitPompeM3h: _nombre(debit.text) ?? 0,
      reserveEau: ancienne?.reserveEau ?? _arrosages[arrosage].$2,
    );
    setState(() {
      enregistrement = true;
      erreur = null;
    });
    final pc = context.read<ParcelleController>();
    if (_modification) {
      final err = await pc.modifier(user.id, p);
      if (!mounted) return;
      if (err != null) {
        setState(() {
          enregistrement = false;
          erreur = err;
        });
        return;
      }
      Navigator.pop(context, p);
      return;
    }
    final res = await pc.ajouter(user.id, p);
    if (!mounted) return;
    if (res.parcelle == null) {
      setState(() {
        enregistrement = false;
        erreur = res.erreur;
      });
      return;
    }
    Navigator.pop(context, res.parcelle);
  }

  Widget _titre(String texte) => Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: Text(texte, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
      );

  Widget _choix<T>(List<(T, String)> options, T valeur, ValueChanged<T> onChange) => Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final (v, libelle) in options)
            ChoiceChip(label: Text(libelle), selected: v == valeur, onSelected: enregistrement ? null : (_) => setState(() => onChange(v))),
        ],
      );

  /// Cultures rangées par famille (maraîchage, céréales, arbres) pour s'y retrouver parmi une trentaine.
  Widget _choixCulture() {
    final restants = Referentiel.cultures.keys.toSet();
    final groupes = <(String, List<String>)>[
      for (final e in Referentiel.groupes.entries) (e.key, [for (final c in e.value) if (restants.remove(c)) c]),
    ];
    if (restants.isNotEmpty) groupes.add(('Autres cultures', restants.toList()));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final (titre, codes) in groupes)
        if (codes.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Text(t(titre), style: const TextStyle(color: AgriColors.gris, fontWeight: FontWeight.w600, fontSize: 13)),
          ),
          _choix([for (final c in codes) (c, t(Referentiel.cultures[c]!.nom))], culture, (v) => culture = v),
        ],
    ]);
  }

  StepState _etat(int i) => etape > i ? StepState.complete : StepState.indexed;

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      // Le bouton retour du téléphone revient à l'étape précédente au lieu de tout perdre.
      canPop: etape == 0 && !enregistrement,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && etape > 0 && !enregistrement) setState(() => etape--);
      },
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          appBar: AppBar(
            title: Text(_modification ? t('Modifier la parcelle') : t('Nouvelle parcelle')),
            backgroundColor: AgriColors.creme,
          ),
          body: Stepper(
            currentStep: etape,
            onStepContinue: _suivant,
            onStepCancel: etape == 0 ? null : () => setState(() => etape--),
            onStepTapped: (i) {
              if (enregistrement) return;
              if (i < etape || (i == etape + 1 && _etapeValide(etape)) || _modification) setState(() => etape = i);
            },
            controlsBuilder: (context, details) => Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Row(children: [
                Expanded(
                  child: FilledButton(
                    onPressed: enregistrement ? null : (_modification && details.currentStep < 2 ? _enregistrer : details.onStepContinue),
                    child: enregistrement
                        ? const Rouage()
                        : Text(details.currentStep == 2 || _modification ? t('Enregistrer la parcelle') : t('Suivant')),
                  ),
                ),
                if (details.currentStep > 0) ...[
                  const SizedBox(width: 12),
                  TextButton(onPressed: enregistrement ? null : details.onStepCancel, child: Text(t('Retour'))),
                ],
              ]),
            ),
            steps: [
              Step(
                title: Text(t('Où se trouve la parcelle ?')),
                subtitle: etape > 0 ? Text('$_nomFinal · ${surface.text.trim()} $uHa') : null,
                isActive: etape >= 0,
                state: _etat(0),
                content: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t('Touchez la carte pour placer le repère, ou « Ma position » quand vous êtes dans le champ.'),
                      style: const TextStyle(color: AgriColors.gris, fontSize: 13)),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      height: 230,
                      child: CartePosition(latitude: latitude, longitude: longitude, onChange: _deplacer),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: Text(t('Près de : {lieu}', {'lieu': t(_localite)}), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    OutlinedButton.icon(
                      onPressed: localisation || enregistrement ? null : _maPosition,
                      icon: localisation ? const Rouage() : const Icon(Icons.my_location),
                      label: Text(t('Ma position')),
                    ),
                  ]),
                  if (infoPosition != null) Bandeau(message: infoPosition!),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey(gouvernorat),
                    initialValue: gouvernorat,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: t('Gouvernorat'), prefixIcon: const Icon(Icons.place_outlined)),
                    items: [for (final g in coordonneesGouvernorats.keys) DropdownMenuItem(value: g, child: Text(t(g)))],
                    onChanged: (v) {
                      if (v == null) return;
                      final pos = positionGouvernorat(v);
                      _deplacer(pos.$1, pos.$2);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nom,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: t('Nom de la parcelle (facultatif)'), hintText: t('Ex. : Tomates Bouzelfa')),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: surface,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: t('Surface'),
                      suffixText: uHa,
                      helperText: t('1 ha = 10 000 m²'),
                      errorText: errSurface,
                    ),
                    onChanged: (_) => setState(() => errSurface = null),
                    onSubmitted: (_) => _suivant(),
                  ),
                ]),
              ),
              Step(
                title: Text(t('Quelle culture ?')),
                subtitle: etape > 1 ? Text(t(Referentiel.cultures[culture]!.nom) + (_perenne ? '' : ' · ${t(_stades[stade])}')) : null,
                isActive: etape >= 1,
                state: _etat(1),
                content: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _choixCulture(),
                  if (!_perenne) ...[
                    const SizedBox(height: 12),
                    _titre(t('Où en est la culture ?')),
                    _choix([for (var i = 0; i < _stades.length; i++) (i, t(_stades[i]))], stade, (v) => stade = v),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(t('Elle sert à connaître le stade de la culture.'), style: const TextStyle(color: AgriColors.gris, fontSize: 13)),
                    ),
                  ],
                ]),
              ),
              Step(
                title: Text(t('Sol et irrigation')),
                isActive: etape >= 2,
                state: _etat(2),
                content: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _titre(t('Type de sol')),
                  _choix([for (final s in Referentiel.sols.values) (s.code, t(s.nom))], sol, (v) => sol = v),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(t(_aideSol[sol] ?? ''), style: const TextStyle(color: AgriColors.gris, fontSize: 13)),
                  ),
                  const SizedBox(height: 12),
                  _titre(t("Système d'irrigation")),
                  _choix([for (final i in Referentiel.irrigations.values) (i.code, t(i.nom))], irrigation, (v) => irrigation = v),
                  const SizedBox(height: 16),
                  TextField(
                    controller: debit,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: t('Débit de la pompe (facultatif)'),
                      hintText: t('Ex. : 115'),
                      suffixText: t('m³/h'),
                      helperText: t('Pour convertir les m³ en heures de pompage.'),
                      errorText: errDebit,
                    ),
                    onChanged: (_) => setState(() => errDebit = null),
                  ),
                  const SizedBox(height: 16),
                  if (!_modification) ...[
                    _titre(t('Dernier arrosage')),
                    _choix([for (var i = 0; i < _arrosages.length; i++) (i, t(_arrosages[i].$1))], arrosage, (v) => arrosage = v),
                  ] else
                    Text(t("Réserve d'eau actuelle conservée : {pct} %.", {'pct': (widget.parcelle!.reserveEau * 100).round()}),
                        style: const TextStyle(color: AgriColors.gris)),
                  if (erreur != null) Bandeau(message: erreur!),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
