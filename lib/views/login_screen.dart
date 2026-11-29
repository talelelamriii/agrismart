import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/reglages_controller.dart';
import '../models/enums.dart';
import 'theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static final _regexEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  late bool inscription;
  final nom = TextEditingController();
  final telephone = TextEditingController();
  late final TextEditingController email;
  final mdp = TextEditingController();
  final focusEmail = FocusNode();
  final focusMdp = FocusNode();
  String gouvernorat = gouvernoratParDefaut;
  bool mdpVisible = false;
  String? errNom, errEmail, errMdp;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthController>();
    // Après une déconnexion, on propose directement de se reconnecter.
    inscription = auth.dernierEmail == null;
    email = TextEditingController(text: auth.dernierEmail ?? '');
  }

  @override
  void dispose() {
    nom.dispose();
    telephone.dispose();
    email.dispose();
    mdp.dispose();
    focusEmail.dispose();
    focusMdp.dispose();
    super.dispose();
  }

  void _changerMode(bool versInscription) {
    if (versInscription == inscription) return;
    setState(() {
      inscription = versInscription;
      errNom = errEmail = errMdp = null;
    });
    context.read<AuthController>().effacerMessages();
  }

  /// Chaque frappe efface l'erreur du champ et le message du serveur : on peut réessayer tout de suite.
  void _saisie(void Function() effacer) {
    setState(effacer);
    context.read<AuthController>().effacerMessages();
  }

  bool _champsValides({bool motDePasseRequis = true}) {
    final e = email.text.trim();
    setState(() {
      errNom = inscription && nom.text.trim().isEmpty ? t('Indiquez votre nom.') : null;
      errEmail = e.isEmpty
          ? t('Indiquez votre adresse email.')
          : !_regexEmail.hasMatch(e)
              ? t('Adresse email invalide (exemple : nom@gmail.com).')
              : null;
      errMdp = !motDePasseRequis
          ? null
          : mdp.text.isEmpty
              ? t('Indiquez votre mot de passe.')
              : inscription && mdp.text.length < 8
                  ? t('Au moins 8 caractères.')
                  : null;
    });
    return errNom == null && errEmail == null && errMdp == null;
  }

  Future<void> _valider() async {
    final auth = context.read<AuthController>();
    if (auth.chargement) return;
    FocusScope.of(context).unfocus();
    if (!_champsValides()) return;
    final ok = inscription
        ? await auth.inscrire(
            nom: nom.text,
            email: email.text,
            motDePasse: mdp.text,
            gouvernorat: gouvernorat,
            telephone: telephone.text,
            langue: langueActive,
          )
        : await auth.connecter(email.text, mdp.text);
    // En cas d'échec, le mot de passe est sélectionné : il suffit de le retaper.
    if (!ok && mounted && !inscription) {
      mdp.selection = TextSelection(baseOffset: 0, extentOffset: mdp.text.length);
      focusMdp.requestFocus();
    }
  }

  Future<void> _motDePasseOublie() async {
    if (!_champsValides(motDePasseRequis: false)) {
      focusEmail.requestFocus();
      return;
    }
    await context.read<AuthController>().motDePasseOublie(email.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final reglages = context.read<ReglagesController>();
    final occupe = auth.chargement;
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AutofillGroup(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        icon: const Icon(Icons.language, size: 18),
                        label: Text(estArabe ? 'Français' : 'العربية'),
                        onPressed: occupe ? null : () => reglages.choisirLangue(estArabe ? Langue.fr : Langue.ar),
                      ),
                    ),
                    const Icon(Icons.water_drop, size: 56, color: AgriColors.vert),
                    const SizedBox(height: 8),
                    Text('AgriSmart',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AgriColors.vert, fontWeight: FontWeight.bold)),
                    Text(t('Irriguez et fertilisez au bon moment.'), textAlign: TextAlign.center),
                    const SizedBox(height: 28),
                    SegmentedButton<bool>(
                      segments: [
                        ButtonSegment(value: true, label: Text(t('Créer un compte'))),
                        ButtonSegment(value: false, label: Text(t('Se connecter'))),
                      ],
                      selected: {inscription},
                      showSelectedIcon: false,
                      onSelectionChanged: occupe ? null : (s) => _changerMode(s.first),
                    ),
                    const SizedBox(height: 20),
                    if (inscription) ...[
                      TextField(
                        controller: nom,
                        enabled: !occupe,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                        decoration: InputDecoration(
                          labelText: t('Nom complet'),
                          hintText: t('Ex. : Amine Ben Salah'),
                          prefixIcon: const Icon(Icons.person_outline),
                          errorText: errNom,
                        ),
                        onChanged: (_) => _saisie(() => errNom = null),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: telephone,
                        enabled: !occupe,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        decoration: InputDecoration(
                          labelText: t('Téléphone (facultatif)'),
                          prefixIcon: const Icon(Icons.phone_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: gouvernorat,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: t('Gouvernorat'),
                          prefixIcon: const Icon(Icons.place_outlined),
                          helperText: t('Sert à la météo de vos parcelles.'),
                        ),
                        items: [for (final g in coordonneesGouvernorats.keys) DropdownMenuItem(value: g, child: Text(t(g)))],
                        onChanged: occupe ? null : (v) => setState(() => gouvernorat = v ?? gouvernorat),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: email,
                      focusNode: focusEmail,
                      enabled: !occupe,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      textDirection: TextDirection.ltr,
                      autocorrect: false,
                      autofillHints: const [AutofillHints.email],
                      decoration: InputDecoration(labelText: t('Email'), prefixIcon: const Icon(Icons.mail_outline), errorText: errEmail),
                      onChanged: (_) => _saisie(() => errEmail = null),
                      onSubmitted: (_) => focusMdp.requestFocus(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: mdp,
                      focusNode: focusMdp,
                      enabled: !occupe,
                      obscureText: !mdpVisible,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.done,
                      autofillHints: [inscription ? AutofillHints.newPassword : AutofillHints.password],
                      decoration: InputDecoration(
                        labelText: t('Mot de passe'),
                        prefixIcon: const Icon(Icons.lock_outline),
                        helperText: inscription ? t('8 caractères minimum') : null,
                        errorText: errMdp,
                        suffixIcon: IconButton(
                          tooltip: mdpVisible ? t('Masquer le mot de passe') : t('Afficher le mot de passe'),
                          icon: Icon(mdpVisible ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => mdpVisible = !mdpVisible),
                        ),
                      ),
                      onChanged: (_) => _saisie(() => errMdp = null),
                      onSubmitted: (_) => _valider(),
                    ),
                    if (!inscription)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(onPressed: occupe ? null : _motDePasseOublie, child: Text(t('Mot de passe oublié ?'))),
                      ),
                    if (auth.erreur != null)
                      Bandeau(
                        message: auth.erreur!,
                        action: auth.codeErreur == 'email-already-in-use'
                            ? TextButton(
                                onPressed: () {
                                  _changerMode(false);
                                  _valider();
                                },
                                child: Text(t('Se connecter avec cet email')),
                              )
                            : null,
                      ),
                    if (auth.info != null) Bandeau(message: auth.info!, erreur: false),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: occupe ? null : _valider,
                      child: occupe ? const Rouage() : Text(inscription ? t('Créer mon compte') : t('Se connecter')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
