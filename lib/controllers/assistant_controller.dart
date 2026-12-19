import 'dart:async';

import 'package:flutter/foundation.dart';

import '../l10n/l10n.dart';
import '../services/assistant_service.dart';

/// Un message de la conversation.
class MessageAssistant {
  final bool deLAgriculteur;
  final String texte;
  final Uint8List? photo;
  final bool erreur;
  const MessageAssistant({required this.deLAgriculteur, required this.texte, this.photo, this.erreur = false});
}

/// Contrôleur du chatbot : garde la conversation et l'état « en cours ».
class AssistantController extends ChangeNotifier {
  AssistantController(this._service);
  final AssistantService _service;

  final List<MessageAssistant> messages = [];
  bool enCours = false;
  String? _uid;

  /// Sur un téléphone partagé, la conversation d'un autre compte est effacée.
  void pourUtilisateur(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    messages.clear();
    _service.arreter();
  }

  void nouvelleConversation() {
    if (enCours) return;
    messages.clear();
    _service.arreter();
    notifyListeners();
  }

  /// [consigne] (règles + parcelles + météo) n'est calculée qu'au premier message.
  Future<void> envoyer({required String texte, Uint8List? photo, required String Function() consigne}) async {
    final question = texte.trim();
    if (enCours || (question.isEmpty && photo == null)) return;
    messages.add(MessageAssistant(deLAgriculteur: true, texte: question, photo: photo));
    enCours = true;
    notifyListeners();
    try {
      if (!_service.demarre) _service.demarrer(consigne());
      final envoye = question.isNotEmpty ? question : t('Que voyez-vous sur cette photo ? Ma plante est-elle malade, et que dois-je faire ?');
      final reponse = await _service.envoyer(envoye, photo: photo);
      messages.add(MessageAssistant(
        deLAgriculteur: false,
        texte: reponse.isNotEmpty ? reponse : t("Je n'ai pas pu répondre. Reformulez votre question."),
      ));
    } catch (e) {
      debugPrint('AgriSmart assistant : $e');
      messages.add(MessageAssistant(deLAgriculteur: false, texte: messageErreurAssistant(e), erreur: true));
    } finally {
      enCours = false;
      notifyListeners();
    }
  }
}

/// Message compréhensible pour l'agriculteur, d'après l'erreur reçue.
String messageErreurAssistant(Object e) {
  if (e is TimeoutException) return t('Le serveur met trop de temps à répondre. Vérifiez votre connexion puis réessayez.');
  final s = e.toString().toLowerCase();
  if (s.contains('socket') || s.contains('host lookup') || s.contains('network') || s.contains('connection')) {
    return t('Pas de connexion Internet. Vérifiez votre réseau puis réessayez.');
  }
  if (s.contains('quota') || s.contains('resource_exhausted') || s.contains('429')) {
    return t("L'assistant a reçu trop de questions. Réessayez dans quelques minutes.");
  }
  if (s.contains('has not been used') || s.contains('not enabled') || s.contains('disabled') || s.contains('permission') || s.contains('403')) {
    return t("L'assistant n'est pas encore activé (console Firebase → AI Logic).");
  }
  if (s.contains('not found') || s.contains('404')) {
    return t("Le modèle d'IA n'est plus disponible. Mettez à jour l'application.");
  }
  return t('Une erreur inattendue est survenue. Réessayez.');
}
