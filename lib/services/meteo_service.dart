import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/prevision_meteo.dart';

/// Prévisions à 7 jours de l'API gratuite Open-Meteo (sans clé), ET0 FAO incluse.
class MeteoService {
  final http.Client _client;
  MeteoService([http.Client? client]) : _client = client ?? http.Client();

  Future<List<PrevisionMeteo>> previsions(double lat, double lon) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': lat.toString(),
      'longitude': lon.toString(),
      'daily': 'temperature_2m_max,precipitation_sum,et0_fao_evapotranspiration,wind_speed_10m_max',
      'timezone': 'Africa/Tunis',
      'forecast_days': '7',
    });
    final res = await _client.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Météo indisponible (${res.statusCode})');
    }
    return parse(jsonDecode(res.body) as Map<String, dynamic>);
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
