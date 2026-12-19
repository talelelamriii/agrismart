import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';

/// Assistant agronome : modèle Gemini appelé par Firebase AI Logic.
/// Aucune clé d'API n'est dans l'application : Firebase relaie la requête.
/// À activer une fois dans la console Firebase : AI Logic → « Gemini Developer API ».
class AssistantService {
  /// Modèle multimodal (texte + photo). Si Google le retire, changer ce nom suffit.
  static const modele = 'gemini-3.6-flash';

  ChatSession? _chat;

  bool get demarre => _chat != null;

  /// Nouvelle conversation, avec les consignes et le contexte des parcelles.
  void demarrer(String consigne) {
    final model = FirebaseAI.googleAI().generativeModel(
      model: modele,
      systemInstruction: Content.system(consigne),
    );
    _chat = model.startChat();
  }

  void arreter() => _chat = null;

  /// Envoie une question, avec ou sans photo, et renvoie la réponse en texte.
  Future<String> envoyer(String texte, {Uint8List? photo}) async {
    final chat = _chat;
    if (chat == null) throw StateError('Conversation non démarrée.');
    final parties = <Part>[
      if (photo != null) InlineDataPart(typeImage(photo), photo),
      TextPart(texte),
    ];
    final reponse = await chat.sendMessage(Content.multi(parties)).timeout(const Duration(seconds: 90));
    return reponse.text?.trim() ?? '';
  }
}

/// Type MIME d'après les premiers octets du fichier (JPEG par défaut).
String typeImage(Uint8List o) {
  if (o.length > 4 && o[0] == 0x89 && o[1] == 0x50 && o[2] == 0x4E && o[3] == 0x47) return 'image/png';
  if (o.length > 12 && o[0] == 0x52 && o[1] == 0x49 && o[8] == 0x57 && o[9] == 0x45) return 'image/webp';
  return 'image/jpeg';
}
