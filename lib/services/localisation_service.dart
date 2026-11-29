import 'package:geolocator/geolocator.dart';

import '../l10n/l10n.dart';

/// Position GPS du téléphone, pour placer la parcelle quand l'agriculteur est dans son champ.
class LocalisationService {
  Future<({double? latitude, double? longitude, String? erreur})> positionActuelle() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return (latitude: null, longitude: null, erreur: t('Activez la localisation (GPS) du téléphone, puis réessayez.'));
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return (
          latitude: null,
          longitude: null,
          erreur: t('Autorisation refusée définitivement : activez-la dans les réglages du téléphone, ou placez le repère à la main.'),
        );
      }
      if (permission == LocationPermission.denied) {
        return (
          latitude: null,
          longitude: null,
          erreur: t("AgriSmart n'a pas l'autorisation d'utiliser votre position. Placez le repère à la main sur la carte."),
        );
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
      );
      return (latitude: pos.latitude, longitude: pos.longitude, erreur: null);
    } catch (e) {
      return (latitude: null, longitude: null, erreur: t('Position introuvable. Placez le repère à la main sur la carte.'));
    }
  }
}
