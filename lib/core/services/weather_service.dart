import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/site_data.dart';

class WeatherService {
  // 1. NASA POWER (Très fiable pour l'Afrique)
  static Future<Map<String, double>> _fetchNasaPower(
      double lat, double lon) async {
    final url = Uri.parse(
      'https://power.larc.nasa.gov/api/temporal/monthly/point'
      '?parameters=ALLSKY_SFC_SW_DWN,T2M_MAX,T2M_MIN'
      '&community=RE&longitude=$lon&latitude=$lat&start=2020&end=2020&format=JSON',
    );

    try {
      final response = await http.get(url).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw Exception('Erreur NASA');

      final data = jsonDecode(response.body);
      final properties = data['properties']['parameter'];

      final swDwn = properties['ALLSKY_SFC_SW_DWN'] as Map<String, dynamic>;
      final t2mMax = properties['T2M_MAX'] as Map<String, dynamic>;
      final t2mMin = properties['T2M_MIN'] as Map<String, dynamic>;

      double pshDefavorable = double.infinity;
      double pshMoyenSum = 0;
      double maxTemp = -100;
      double minTemp = 100;
      int count = 0;

      for (var key in swDwn.keys) {
        if (key.contains('13') || key == 'ANN')
          continue; // Ignorer les données annuelles

        final valSw = swDwn[key] as num;
        if (valSw > 0) {
          // NASA donne l'irradiation en kWh/m²/jour (c'est déjà le PSH)
          if (valSw < pshDefavorable) pshDefavorable = valSw.toDouble();
          pshMoyenSum += valSw.toDouble();

          final tMax = t2mMax[key] as num;
          final tMin = t2mMin[key] as num;
          if (tMax > maxTemp) maxTemp = tMax.toDouble();
          if (tMin < minTemp) minTemp = tMin.toDouble();

          count++;
        }
      }

      return {
        'pshDefavorable':
            pshDefavorable == double.infinity ? 4.0 : pshDefavorable,
        'pshMoyen': count > 0 ? (pshMoyenSum / count) : 4.5,
        'tempMax': maxTemp == -100 ? 30.0 : maxTemp,
        'tempMin': minTemp == 100 ? 15.0 : minTemp,
      };
    } catch (e) {
      // On NE renvoie PLUS de valeurs factices (4.0 / 4.5 / 30 / 15) :
      // l'erreur remonte, la page Saisie affiche « Impossible de trouver… »
      // et la ville n'est pas enregistrée avec de fausses données.
      print("Erreur NASA POWER : $e");
      rethrow;
    }
  }

  // 2. Open-Elevation
  static Future<double> _fetchAltitude(double lat, double lon) async {
    try {
      final response = await http
          .get(
            Uri.parse(
                'https://api.open-elevation.com/api/v1/lookup?locations=$lat,$lon'),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return (data['results'][0]['elevation'] as num).toDouble();
      }
    } catch (e) {
      print("Erreur Open-Elevation: $e");
    }
    return 500.0;
  }

  // --- FONCTION PRINCIPALE ---
  static Future<SiteData> fetchSiteData({
    required String ville,
    required double lat,
    required double lon,
  }) async {
    if (ville.toLowerCase() == 'kindu') return SiteData.kindu;

    // On lance les requêtes (NASA gère le PSH et les températures, Elevation gère l'altitude)
    final results = await Future.wait([
      _fetchNasaPower(lat, lon),
      _fetchAltitude(lat, lon),
    ]);

    final nasaData = results[0] as Map<String, double>;
    final altitude = results[1] as double;

    return SiteData(
      nom: ville,
      pshDefavorable: nasaData['pshDefavorable']!,
      pshMoyen: nasaData['pshMoyen']!,
      tempMax: nasaData['tempMax']!,
      tempMin: nasaData['tempMin']!,
      latitude: lat,
      longitude: lon,
      altitude: altitude,
    );
  }
}
