import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../controllers/recommandation_controller.dart';
import '../l10n/l10n.dart';
import '../models/enums.dart';
import '../models/irrigation_prevue.dart';
import '../models/parcelle.dart';
import '../models/prevision_meteo.dart';
import 'alertes.dart';

/// Notifications programmées sur le téléphone, sans serveur (gratuit) :
/// - chaque matin à l'heure choisie : irrigations et engrais du jour ;
/// - la veille à 18 h : alerte sirocco, fortes pluies ou vent fort.
/// Elles sont recalculées à chaque mise à jour des conseils (7 jours d'avance).
class RappelService {
  RappelService._();
  static final instance = RappelService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _pret = false;
  bool _permissionDemandee = false;

  /// Appelé quand l'agriculteur touche une notification (identifiant de parcelle ou null).
  void Function(String? parcelleId)? surOuverture;
  String? _ouvertureEnAttente;

  static const _canalConseils = 'conseils_matin';
  static const _canalAlertes = 'alertes_meteo';

  Future<void> initialiser() async {
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Africa/Tunis'));
      const reglages = InitializationSettings(android: AndroidInitializationSettings('ic_stat_agrismart'));
      await _plugin.initialize(settings: reglages, onDidReceiveNotificationResponse: (r) => _ouvrir(r.payload));
      final lancement = await _plugin.getNotificationAppLaunchDetails();
      if (lancement?.didNotificationLaunchApp ?? false) {
        _ouvertureEnAttente = lancement!.notificationResponse?.payload;
      }
      _pret = true;
    } catch (e) {
      debugPrint('Notifications locales indisponibles : $e');
    }
  }

  void _ouvrir(String? payload) {
    final rappel = surOuverture;
    if (rappel == null) {
      _ouvertureEnAttente = payload;
    } else {
      rappel(payload == null || payload.isEmpty ? null : payload);
    }
  }

  /// Si l'application a été ouverte en touchant une notification.
  void traiterOuvertureInitiale() {
    final p = _ouvertureEnAttente;
    if (p == null) return;
    _ouvertureEnAttente = null;
    _ouvrir(p);
  }

  Future<void> _demanderPermission() async {
    if (_permissionDemandee) return;
    _permissionDemandee = true;
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  NotificationDetails _details(bool alerte, String corps) => NotificationDetails(
        android: AndroidNotificationDetails(
          alerte ? _canalAlertes : _canalConseils,
          alerte ? t('Alertes météo') : t('Conseils du matin'),
          channelDescription: alerte ? t('Sirocco, fortes pluies et vent fort, la veille.') : t('Quand et combien irriguer, chaque matin.'),
          importance: alerte ? Importance.high : Importance.defaultImportance,
          priority: alerte ? Priority.high : Priority.defaultPriority,
          styleInformation: BigTextStyleInformation(corps),
        ),
      );

  Future<void> planifierSemaine({
    required List<Parcelle> parcelles,
    required RecommandationController conseils,
    required UniteAffichage unite,
    required bool actives,
    required int heureMinutes,
  }) async {
    if (!_pret) return;
    try {
      await _plugin.cancelAll();
      if (!actives || parcelles.isEmpty) return;
      await _demanderPermission();
      final maintenant = tz.TZDateTime.now(tz.local);
      final aujourdhui = tz.TZDateTime(tz.local, maintenant.year, maintenant.month, maintenant.day);

      for (var jour = 0; jour < 7; jour++) {
        final date = aujourdhui.add(Duration(days: jour));
        final matin = date.add(Duration(minutes: heureMinutes));

        // Irrigations du jour, toutes parcelles.
        final aIrriguer = <(Parcelle, String)>[];
        for (final p in parcelles) {
          for (final i in conseils.plans[p.id] ?? const <IrrigationPrevue>[]) {
            if (i.jour == jour) {
              aIrriguer.add((p, _quantite(i.volumeM3, i.hauteurMm, i.dureeH, unite)));
            }
          }
        }
        if (aIrriguer.isNotEmpty && matin.isAfter(maintenant)) {
          final titre = aIrriguer.length == 1
              ? t("Irriguez {q} aujourd'hui", {'q': aIrriguer.first.$2})
              : t("{n} parcelles à irriguer aujourd'hui", {'n': aIrriguer.length});
          final corps = [for (final (p, q) in aIrriguer) '${p.nom} : $q'].join(' · ');
          await _programmer(100 + jour, titre, corps, matin, alerte: false, parcelleId: aIrriguer.length == 1 ? aIrriguer.first.$1.id : null);
        }

        // Engrais du jour.
        var n = 0;
        for (final p in parcelles) {
          final e = conseils.engrais[p.id];
          if (e == null || !_memeJour(e.datePrevue, date)) continue;
          final heure = matin.add(const Duration(minutes: 1));
          if (!heure.isAfter(maintenant)) continue;
          await _programmer(200 + jour * 20 + n++, t("Engrais aujourd'hui : {parcelle}", {'parcelle': p.nom}),
              '${t(e.engrais)} : ${e.doseKg.round()} ${t('kg')}.', heure,
              alerte: false, parcelleId: p.id);
        }
      }

      // Alertes météo la veille à 18 h (une par jour et par lieu).
      final vues = <String>{};
      var k = 0;
      for (final p in parcelles) {
        for (final a in detecterAlertes(conseils.previsions[p.id] ?? const <PrevisionMeteo>[], p.localite)) {
          final cle = '${a.type.name}-${a.localite}-${a.date.day}';
          if (!vues.add(cle)) continue;
          final veille = tz.TZDateTime(tz.local, a.date.year, a.date.month, a.date.day).subtract(const Duration(hours: 6));
          if (!veille.isAfter(maintenant)) continue;
          final lieu = t(a.localite);
          final (titre, corps) = switch (a.type) {
            TypeAlerte.sirocco => (t('Sirocco demain · {lieu}', {'lieu': lieu}), t("Irriguez tôt le matin, avant 8 h, et ne mettez pas d'engrais.")),
            TypeAlerte.fortePluie => (t('Fortes pluies demain · {lieu}', {'lieu': lieu}), t("Inutile d'irriguer, et pas d'engrais : la pluie le lessiverait.")),
            TypeAlerte.ventFort => (t('Vent fort demain · {lieu}', {'lieu': lieu}), t("Évitez l'aspersion et irriguez tôt le matin.")),
          };
          await _programmer(400 + k++, titre, corps, veille, alerte: true);
        }
      }
    } catch (e) {
      debugPrint('Programmation des notifications : $e');
    }
  }

  Future<void> _programmer(int id, String titre, String corps, tz.TZDateTime quand, {required bool alerte, String? parcelleId}) =>
      _plugin.zonedSchedule(
        id: id,
        title: titre,
        body: corps,
        scheduledDate: quand,
        notificationDetails: _details(alerte, corps),
        // Sans alarme exacte : pas d'autorisation spéciale à demander, quelques minutes d'écart au plus.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: parcelleId ?? '',
      );

  bool _memeJour(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  String _quantite(double m3, double mm, double? h, UniteAffichage unite) {
    String nombre(double v) => v.round().toString();
    if (unite == UniteAffichage.heures && h != null) {
      var minutes = ((h * 60) / 5).round() * 5;
      if (minutes < 5) minutes = 5;
      final hh = minutes ~/ 60, mn = minutes % 60;
      final uh = estArabe ? 'س' : 'h';
      if (hh == 0) return estArabe ? '$mn دق' : '$mn min';
      return mn == 0 ? '$hh $uh' : '$hh $uh ${mn.toString().padLeft(2, '0')}';
    }
    if (unite == UniteAffichage.mm) return '${nombre(mm)} ${t('mm')}';
    return '${nombre(m3)} ${t('m³')}';
  }
}
