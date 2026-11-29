import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/prevision_meteo.dart';

/// Prévisions à 7 jours de l'API gratuite Open-Meteo (sans clé), ET0 FAO incluse.
/// La dernière réponse est gardée sur le téléphone : sans réseau, les conseils restent disponibles.
class MeteoService {
  final http.Client _client;
  final SharedPreferences? _prefs;
  MeteoService([http.Client? client, this._prefs]) : _client = client ?? http.Client();

  Future<List<PrevisionMeteo>> previsions(double lat, double lon) async => parse(await _telecharger(lat, lon));

  /// Comme [previsions], mais revient à la dernière météo enregistrée si le réseau manque.
  /// [depuis] est la date de cette sauvegarde (null si la météo est fraîche).
  Future<({List<PrevisionMeteo> jours, DateTime? depuis})> previsionsAvecCache(double lat, double lon) async {
    final cle = 'meteo_${lat.toStringAsFixed(2)}_${lon.toStringAsFixed(2)}';
    try {
      final corps = await _telecharger(lat, lon);
      await _prefs?.setString(cle, jsonEncode({'date': DateTime.now().toIso8601String(), 'corps': corps}));
      return (jours: parse(corps), depuis: null);
    } catch (e) {
      final sauve = _prefs?.getString(cle);
      if (sauve == null) rethrow;
      final m = jsonDecode(sauve) as Map<String, dynamic>;
      final aujourdhui = DateTime.now();
      final debut = DateTime(aujourdhui.year, aujourdhui.month, aujourdhui.day);
      // On garde les jours à venir : il en faut au moins 3 pour calculer un conseil.
      final jours = parse(m['corps'] as Map<String, dynamic>).where((j) => !j.date.isBefore(debut)).toList();
      if (jours.length < 3) rethrow;
      return (jours: jours, depuis: DateTime.parse(m['date'] as String));
    }
  }

  Future<Map<String, dynamic>> _telecharger(double lat, double lon) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': lat.toString(),
      'longitude': lon.toString(),
      'daily': 'temperature_2m_max,precipitation_sum,et0_fao_evapotranspiration,wind_speed_10m_max',
      'timezone': 'Africa/Tunis',
      'forecast_days': '7',
    });
    final res = await _client.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw Exception('Météo indisponible (${res.statusCode})');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static List<PrevisionMeteo> parse(Map<String, dynamic> json) {
    final d = json['daily'] as Map<String, dynamic>;
    final dates = List<String>.from(d['time']);
    double v(String k, int i) => ((d[k] as List)[i] as num?)?.toDouble() ?? 0;
    return [
      for (var i = 0; i < dates.length; i++)
        PrevisionMeteo(
          date: DateTime.parse(dates[i]),
          tempMax: v('temperature_2m_max', i),
          pluieMm: v('precipitation_sum', i),
          et0Mm: v('et0_fao_evapotranspiration', i),
          ventKmh: v('wind_speed_10m_max', i),
        ),
    ];
  }
}
