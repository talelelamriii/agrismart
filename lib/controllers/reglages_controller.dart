import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';
import '../models/enums.dart';

/// Réglages gardés sur le téléphone : langue, notifications du matin.
class ReglagesController extends ChangeNotifier {
  final SharedPreferences _prefs;

  ReglagesController(this._prefs) {
    langueActive = langue;
  }

  /// Null tant que la langue n'a pas été choisie (premier lancement).
  Langue? get langueChoisie => Langue.values.asNameMap()[_prefs.getString('langue')];
  Langue get langue => langueChoisie ?? Langue.fr;

  Future<void> choisirLangue(Langue l) async {
    langueActive = l;
    notifyListeners();
    await _prefs.setString('langue', l.name);
  }

  bool get notificationsActives => _prefs.getBool('notifications') ?? true;

  /// Heure du conseil du matin, en minutes depuis minuit (6 h 30 par défaut).
  int get heureNotification => _prefs.getInt('heureNotification') ?? 6 * 60 + 30;

  Future<void> activerNotifications(bool actives) async {
    await _prefs.setBool('notifications', actives);
    notifyListeners();
  }

  Future<void> changerHeureNotification(int minutes) async {
    await _prefs.setInt('heureNotification', minutes);
    notifyListeners();
  }
}
