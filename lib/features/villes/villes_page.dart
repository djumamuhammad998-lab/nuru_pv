import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/models/site_data.dart';

class VillesPage extends StatefulWidget {
  const VillesPage({super.key});

  @override
  State<VillesPage> createState() => _VillesPageState();
}

class _VillesPageState extends State<VillesPage> {
  late Box _box;
  List<Map<String, dynamic>> _villes = [];

  // CORRIGÉ : Contrôleurs explicites pour le défilement
  final ScrollController _scrollVertical = ScrollController();
  final ScrollController _scrollHorizontal = ScrollController();

  // Données complètes extraites de votre fichier Excel
  static const List<Map<String, dynamic>> _donneesInitiales = [
    {
      'nom': 'Kindu',
      'province': 'Maniema, RDC',
      'lat': -2.95,
      'lon': 25.92,
      'alt': 450,
      'pshMoy': 4.6,
      'pshFaible': 4.0,
      'pshStd': 4.0,
      'pshCrit': 3.6,
      'tAmbMoy': 25.5,
      'tMax': 34.0,
      'tMin': 15.0
    },
    {
      'nom': 'Kinshasa',
      'province': 'Kinshasa, RDC',
      'lat': -4.32,
      'lon': 15.31,
      'alt': 310,
      'pshMoy': 4.5,
      'pshFaible': 3.6,
      'pshStd': 4.0,
      'pshCrit': 3.6,
      'tAmbMoy': 25.5,
      'tMax': 33.0,
      'tMin': 16.0
    },
    {
      'nom': 'Lubumbashi',
      'province': 'Haut-Katanga, RDC',
      'lat': -11.66,
      'lon': 27.48,
      'alt': 1230,
      'pshMoy': 5.5,
      'pshFaible': 4.6,
      'pshStd': 4.9,
      'pshCrit': 4.5,
      'tAmbMoy': 20.5,
      'tMax': 32.0,
      'tMin': 5.0
    },
    {
      'nom': 'Kolwezi',
      'province': 'Lualaba, RDC',
      'lat': -10.72,
      'lon': 25.47,
      'alt': 1450,
      'pshMoy': 5.5,
      'pshFaible': 4.6,
      'pshStd': 4.9,
      'pshCrit': 4.5,
      'tAmbMoy': 20.5,
      'tMax': 31.0,
      'tMin': 5.0
    },
    {
      'nom': 'Goma',
      'province': 'Nord-Kivu, RDC',
      'lat': -1.68,
      'lon': 29.22,
      'alt': 1500,
      'pshMoy': 5.0,
      'pshFaible': 4.3,
      'pshStd': 4.6,
      'pshCrit': 4.2,
      'tAmbMoy': 20.0,
      'tMax': 28.0,
      'tMin': 12.0
    },
    {
      'nom': 'Bukavu',
      'province': 'Sud-Kivu, RDC',
      'lat': -2.50,
      'lon': 28.86,
      'alt': 1500,
      'pshMoy': 4.9,
      'pshFaible': 4.2,
      'pshStd': 4.5,
      'pshCrit': 4.1,
      'tAmbMoy': 19.5,
      'tMax': 27.0,
      'tMin': 12.0
    },
    {
      'nom': 'Kisangani',
      'province': 'Tshopo, RDC',
      'lat': 0.52,
      'lon': 25.19,
      'alt': 400,
      'pshMoy': 4.4,
      'pshFaible': 3.7,
      'pshStd': 4.0,
      'pshCrit': 3.6,
      'tAmbMoy': 25.0,
      'tMax': 33.0,
      'tMin': 17.0
    },
    {
      'nom': 'Mbuji-Mayi',
      'province': 'Kasaï-Oriental, RDC',
      'lat': -6.15,
      'lon': 23.60,
      'alt': 700,
      'pshMoy': 5.0,
      'pshFaible': 4.1,
      'pshStd': 4.5,
      'pshCrit': 4.0,
      'tAmbMoy': 24.0,
      'tMax': 32.0,
      'tMin': 14.0
    },
    {
      'nom': 'Kananga',
      'province': 'Kasaï-Central, RDC',
      'lat': -5.90,
      'lon': 22.42,
      'alt': 650,
      'pshMoy': 4.9,
      'pshFaible': 4.0,
      'pshStd': 4.4,
      'pshCrit': 3.9,
      'tAmbMoy': 24.0,
      'tMax': 32.0,
      'tMin': 14.0
    },
    {
      'nom': 'Kalemie',
      'province': 'Tanganyika, RDC',
      'lat': -5.93,
      'lon': 29.19,
      'alt': 780,
      'pshMoy': 5.3,
      'pshFaible': 4.5,
      'pshStd': 4.8,
      'pshCrit': 4.4,
      'tAmbMoy': 25.0,
      'tMax': 33.0,
      'tMin': 16.0
    },
    {
      'nom': 'Bunia',
      'province': 'Ituri, RDC',
      'lat': 1.56,
      'lon': 30.25,
      'alt': 1280,
      'pshMoy': 5.0,
      'pshFaible': 4.2,
      'pshStd': 4.5,
      'pshCrit': 4.1,
      'tAmbMoy': 22.0,
      'tMax': 30.0,
      'tMin': 13.0
    },
    {
      'nom': 'Matadi',
      'province': 'Kongo-Central, RDC',
      'lat': -5.82,
      'lon': 13.45,
      'alt': 30,
      'pshMoy': 4.7,
      'pshFaible': 3.7,
      'pshStd': 4.1,
      'pshCrit': 3.6,
      'tAmbMoy': 26.0,
      'tMax': 33.0,
      'tMin': 18.0
    },
  ];

  @override
  void initState() {
    super.initState();
    _box = Hive.box('nuru_db_v2');
    _initialiserVilles();
  }

  @override
  void dispose() {
    // CORRIGÉ : On libère les contrôleurs
    _scrollVertical.dispose();
    _scrollHorizontal.dispose();
    super.dispose();
  }

  void _initialiserVilles() {
    final List<dynamic> data = _box.get('villes', defaultValue: []);
    List<Map<String, dynamic>> villesHive = [];

    // 1. CONVERSION SÉCURISÉE
    for (var item in data) {
      if (item is Map) {
        villesHive.add(Map<String, dynamic>.from(item));
      } else if (item is SiteData) {
        villesHive.add(item.toMap());
      }
    }

    // 2. AJOUT DES VILLES MANQUANTES
    bool aChange = false;
    for (var ville in _donneesInitiales) {
      if (!villesHive.any((v) => v['nom'] == ville['nom'])) {
        villesHive.add({
          'nom': ville['nom'],
          'province': ville['province'],
          'latitude': ville['lat'],
          'longitude': ville['lon'],
          'altitude': ville['alt'],
          'pshMoyen': ville['pshMoy'],
          'pshDefavorable': ville['pshFaible'],
          'pshStandard': ville['pshStd'],
          'pshCritique': ville['pshCrit'],
          'tempAmbMoy': ville['tAmbMoy'],
          'tempMax': ville['tMax'],
          'tempMin': ville['tMin'],
          'fiabilite': 'Estimation indicative — à vérifier avec PVGIS',
        });
        aChange = true;
      }
    }

    // 3. SAUVEGARDE SI NÉCESSAIRE
    if (aChange || data.isEmpty) {
      _box.put('villes', villesHive);
    }

    _chargerVilles();
  }

  void _chargerVilles() {
    setState(() {
      final List<dynamic> data = _box.get('villes', defaultValue: []);
      _villes = [];

      for (var item in data) {
        if (item is Map) {
          _villes.add(Map<String, dynamic>.from(item));
        } else if (item is SiteData) {
          _villes.add(item.toMap());
        }
      }

      // Tri alphabétique
      _villes
          .sort((a, b) => (a['nom'] as String).compareTo(b['nom'] as String));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.location_city, size: 36, color: Color(0xFF1E3A5F)),
              SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Données des sites (villes)',
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E3A5F))),
                    Text(
                        'Kindu = valeurs du guide. Autres villes = estimations indicatives.',
                        style: TextStyle(
                            fontSize: 13,
                            color: Colors.black54,
                            fontStyle: FontStyle.italic)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Card(
              elevation: 4,
              shadowColor: Colors.black12,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                // CORRIGÉ : Utilisation de ScrollControllers explicites
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Scrollbar(
                      controller: _scrollVertical,
                      thumbVisibility: true,
                      trackVisibility: true,
                      child: SingleChildScrollView(
                        controller: _scrollVertical,
                        scrollDirection: Axis.vertical,
                        child: Scrollbar(
                          controller: _scrollHorizontal,
                          thumbVisibility: true,
                          trackVisibility: true,
                          notificationPredicate: (notification) =>
                              notification.metrics.axis == Axis.horizontal,
                          child: SingleChildScrollView(
                            controller: _scrollHorizontal,
                            scrollDirection: Axis.horizontal,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                  minWidth: constraints.maxWidth),
                              child: DataTable(
                                horizontalMargin: 15,
                                columnSpacing: 20,
                                headingRowColor: WidgetStateProperty.all(
                                    const Color(0xFF2C3E50)),
                                headingTextStyle: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13),
                                columns: const [
                                  DataColumn(label: Text('Ville')),
                                  DataColumn(label: Text('Province')),
                                  DataColumn(label: Text('Lat.')),
                                  DataColumn(label: Text('Long.')),
                                  DataColumn(label: Text('Alt. (m)')),
                                  DataColumn(label: Text('PSH Moy')),
                                  DataColumn(label: Text('PSH Faible')),
                                  DataColumn(label: Text('PSH Std')),
                                  DataColumn(label: Text('PSH Crit')),
                                  DataColumn(label: Text('T° Moy')),
                                  DataColumn(label: Text('T° Max')),
                                  DataColumn(label: Text('T° Min')),
                                  DataColumn(label: Text('Fiabilité')),
                                ],
                                rows: List<DataRow>.generate(_villes.length,
                                    (index) {
                                  final v = _villes[index];
                                  return DataRow(
                                    color:
                                        WidgetStateProperty.resolveWith<Color?>(
                                            (states) => index % 2 == 0
                                                ? Colors.white
                                                : const Color(0xFFF8F9FA)),
                                    cells: [
                                      DataCell(Text(v['nom'] ?? '',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF1E3A5F)))),
                                      DataCell(Text(v['province'] ?? '')),
                                      DataCell(Text((v['latitude'] as num?)
                                              ?.toStringAsFixed(2) ??
                                          '')),
                                      DataCell(Text((v['longitude'] as num?)
                                              ?.toStringAsFixed(2) ??
                                          '')),
                                      DataCell(Text((v['altitude'] as num?)
                                              ?.toStringAsFixed(0) ??
                                          '')),
                                      DataCell(Text((v['pshMoyen'] as num?)
                                              ?.toStringAsFixed(1) ??
                                          '')),
                                      DataCell(Text(
                                          (v['pshDefavorable'] as num?)
                                                  ?.toStringAsFixed(1) ??
                                              '')),
                                      DataCell(Text((v['pshStandard'] as num?)
                                              ?.toStringAsFixed(1) ??
                                          '-')),
                                      DataCell(Text((v['pshCritique'] as num?)
                                              ?.toStringAsFixed(1) ??
                                          '-')),
                                      DataCell(Text((v['tempAmbMoy'] as num?)
                                              ?.toStringAsFixed(1) ??
                                          '-')),
                                      DataCell(Text((v['tempMax'] as num?)
                                              ?.toStringAsFixed(0) ??
                                          '')),
                                      DataCell(Text((v['tempMin'] as num?)
                                              ?.toStringAsFixed(0) ??
                                          '')),
                                      DataCell(Text(v['fiabilite'] ?? '',
                                          style: const TextStyle(
                                              fontSize: 11,
                                              fontStyle: FontStyle.italic))),
                                    ],
                                  );
                                }),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
