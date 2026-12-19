import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/assistant_controller.dart';
import '../controllers/auth_controller.dart';
import '../controllers/parcelle_controller.dart';
import '../controllers/recommandation_controller.dart';
import '../services/consigne_assistant.dart';
import 'theme.dart';

/// Chatbot agronome : questions sur ses parcelles et diagnostic d'une plante malade en photo.
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  static const _exemples = [
    'Les feuilles de mes tomates ont des taches brunes. Qu’est-ce que c’est ?',
    'Quand traiter mes oliviers contre la mouche de l’olive ?',
    'Quel engrais pour mes agrumes au printemps ?',
  ];

  final _texte = TextEditingController();
  Uint8List? _photo;

  @override
  void initState() {
    super.initState();
    context.read<AssistantController>().pourUtilisateur(context.read<AuthController>().utilisateur?.id);
  }

  @override
  void dispose() {
    _texte.dispose();
    super.dispose();
  }

  Future<void> _choisirPhoto(ImageSource source) async {
    try {
      // Photo réduite : plus rapide à envoyer, même avec une connexion faible.
      final f = await ImagePicker().pickImage(source: source, maxWidth: 1280, maxHeight: 1280, imageQuality: 80);
      if (f == null) return;
      final octets = await f.readAsBytes();
      if (mounted) setState(() => _photo = octets);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t("Impossible d'ouvrir l'appareil photo ou la galerie."))));
    }
  }

  Future<void> _envoyer([String? exemple]) async {
    final question = exemple ?? _texte.text;
    final photo = exemple == null ? _photo : null;
    if (question.trim().isEmpty && photo == null) return;
    FocusScope.of(context).unfocus();
    if (exemple == null) {
      _texte.clear();
      setState(() => _photo = null);
    }
    final parcelles = context.read<ParcelleController>().parcelles;
    final conseils = context.read<RecommandationController>();
    await context.read<AssistantController>().envoyer(
          texte: question,
          photo: photo,
          consigne: () => consigneAssistant(parcelles: parcelles, previsions: conseils.previsions, irrigation: conseils.irrigation),
        );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AssistantController>();
    final n = c.messages.length + (c.enCours ? 1 : 0);
    return Scaffold(
      appBar: AppBar(
        title: Text(t('Assistant agronome')),
        backgroundColor: AgriColors.creme,
        actions: [
          IconButton(
            tooltip: t('Nouvelle conversation'),
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: c.messages.isEmpty || c.enCours ? null : c.nouvelleConversation,
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: c.messages.isEmpty
              ? _accueil(c.enCours)
              : ListView.builder(
                  reverse: true, // le dernier message reste en bas, au-dessus du clavier
                  padding: const EdgeInsets.all(12),
                  itemCount: n,
                  itemBuilder: (_, i) {
                    if (c.enCours && i == 0) return const _Reflexion();
                    final k = c.enCours ? i - 1 : i;
                    return _Bulle(c.messages[c.messages.length - 1 - k]);
                  },
                ),
        ),
        _saisie(c.enCours),
      ]),
    );
  }

  Widget _accueil(bool occupe) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(Icons.eco, size: 64, color: AgriColors.vertClair),
          const SizedBox(height: 12),
          Text(t("Posez vos questions à l'agronome AgriSmart"),
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AgriColors.vert)),
          const SizedBox(height: 8),
          Text(t("Il connaît vos parcelles et la météo. Envoyez la photo d'une plante malade pour avoir un diagnostic."),
              textAlign: TextAlign.center, style: const TextStyle(color: AgriColors.gris)),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: occupe ? null : () => _choisirPhoto(ImageSource.camera),
            icon: const Icon(Icons.photo_camera),
            label: Text(t('Photographier une plante malade')),
          ),
          const SizedBox(height: 24),
          TitreSection(t('Exemples de questions')),
          for (final e in _exemples)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton(
                onPressed: occupe ? null : () => _envoyer(t(e)),
                style: OutlinedButton.styleFrom(alignment: AlignmentDirectional.centerStart, padding: const EdgeInsets.all(14)),
                child: Text(t(e)),
              ),
            ),
        ],
      );

  Widget _saisie(bool occupe) => Material(
        color: Colors.white,
        elevation: 4,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 8, 4),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (_photo != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8, bottom: 6),
                    child: Stack(clipBehavior: Clip.none, children: [
                      ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(_photo!, width: 76, height: 76, fit: BoxFit.cover)),
                      PositionedDirectional(
                        top: -6,
                        end: -6,
                        child: IconButton(
                          tooltip: t('Retirer la photo'),
                          icon: const Icon(Icons.cancel, color: AgriColors.rouge),
                          onPressed: () => setState(() => _photo = null),
                        ),
                      ),
                    ]),
                  ),
                ),
              Row(children: [
                IconButton(
                  tooltip: t('Prendre une photo'),
                  icon: const Icon(Icons.photo_camera_outlined),
                  onPressed: occupe ? null : () => _choisirPhoto(ImageSource.camera),
                ),
                IconButton(
                  tooltip: t('Choisir dans la galerie'),
                  icon: const Icon(Icons.photo_library_outlined),
                  onPressed: occupe ? null : () => _choisirPhoto(ImageSource.gallery),
                ),
                Expanded(
                  child: TextField(
                    controller: _texte,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _envoyer(),
                    decoration: InputDecoration(hintText: t('Votre question…'), isDense: true),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  tooltip: t('Envoyer'),
                  icon: const Icon(Icons.send),
                  onPressed: occupe ? null : () => _envoyer(),
                ),
              ]),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  t('Diagnostic indicatif : en cas de doute, demandez à un agronome ou au CRDA.'),
                  style: const TextStyle(fontSize: 11, color: AgriColors.gris),
                ),
              ),
            ]),
          ),
        ),
      );
}

class _Bulle extends StatelessWidget {
  final MessageAssistant m;
  const _Bulle(this.m);

  @override
  Widget build(BuildContext context) {
    final moi = m.deLAgriculteur;
    return Align(
      alignment: moi ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: moi ? AgriColors.vert : (m.erreur ? const Color(0xFFFDECEA) : Colors.white),
            borderRadius: BorderRadius.circular(16),
            border: moi ? null : Border.all(color: m.erreur ? const Color(0xFFEDB7B0) : AgriColors.bordure),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            if (m.photo != null)
              ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(m.photo!, height: 180, fit: BoxFit.cover)),
            if (m.photo != null && m.texte.isNotEmpty) const SizedBox(height: 8),
            if (m.texte.isNotEmpty)
              SelectableText(
                moi ? m.texte : texteSansMarkdown(m.texte),
                style: TextStyle(color: moi ? Colors.white : Colors.black87, height: 1.35, fontSize: 15),
              ),
          ]),
        ),
      ),
    );
  }
}

class _Reflexion extends StatelessWidget {
  const _Reflexion();
  @override
  Widget build(BuildContext context) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 10),
            Text(t("L'agronome AgriSmart réfléchit…"), style: const TextStyle(color: AgriColors.gris)),
          ]),
        ),
      );
}
