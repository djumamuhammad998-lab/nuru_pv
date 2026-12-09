import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'dart:convert';
import '../../core/services/weather_service.dart';
import '../../core/models/site_data.dart';

// Imports conditionnels pour éviter les crashs Windows
import 'package:geolocator/geolocator.dart';
import 'package:universal_html/html.dart' as html;

class SaisiePage extends StatefulWidget {
  const SaisiePage({super.key});

  @override
  State<SaisiePage> createState() => _SaisiePageState();
}

class _SaisiePageState extends State<SaisiePage> {
  static const Map<String, List<double>> villesRDC = {
    'Kindu': [-2.9437, 25.9224],
    'Kinshasa': [-4.4419, 15.2663],
    'Lubumbashi': [-11.6609, 27.4794],
    'Mbuji-Mayi': [-6.1360, 23.5898],
    'Kisangani': [0.5153, 25.1910],
    'Kananga': [-5.8962, 22.4166],
    'Goma': [-1.6741, 29.2285],
    'Bukavu': [-2.5083, 28.8608],
    'Kolwezi': [-10.7167, 25.4500],
    'Likasi': [-10.9833, 26.7333],
    'Matadi': [-5.8386, 13.4631],
    'Uvira': [-3.3953, 29.1378],
    'Bunia': [1.5594, 30.2522],
    'Boma': [-5.8500, 13.0500],
    'Beni': [0.4919, 29.4731],
    'Kikwit': [-5.0414, 18.8167],
    'Butembo': [0.1416, 29.2911],
    'Mwene-Ditu': [-7.0091, 23.4528],
    'Isiro': [2.7739, 27.6167],
    'Kipushi': [-11.7667, 27.2500],
    'Kabinda': [-6.1333, 24.4833],
    'Kamina': [-8.7386, 24.9906],
    'Mbandaka': [0.0478, 18.2603],
    'Bandundu': [-3.3167, 17.3667],
    'Gemena': [3.2500, 19.7667],
    'Kenge': [-4.8167, 16.9000],
    'Inongo': [-1.9500, 18.2667],
    'Lisala': [2.1500, 21.5167],
    'Lodja': [-3.4833, 23.4333],
    'Boende': [-0.2167, 20.8667],
  };

  late Box _box;
  List<String> _villesList = [];

  List<String> _modulesPvList = ['Auto'];
  List<String> _batteriesList = ['Auto'];
  List<String> _onduleursList = ['Auto'];
  List<String> _regulateursList = ['Auto'];

  Map<String, dynamic>? _moduleSelectionneDetails;
  Map<String, dynamic>? _batterieSelectionneeDetails;
  Map<String, dynamic>? _regulateurSelectionneDetails;
  Map<String, dynamic>? _onduleurSelectionneDetails;

  final _nomProjetController = TextEditingController(text: "Maison Uvira");
  final _margeController = TextEditingController(text: "0");
  final _facteurSimultaneiteController = TextEditingController(text: "1.00");

  final _pshDefavorableController = TextEditingController();
  final _pshMoyenController = TextEditingController();
  final _tempMaxController = TextEditingController();
  final _tempMinController = TextEditingController();
  final _altitudeController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();
  final _performanceRatioController = TextEditingController(text: "0.65");
  final _autonomieController = TextEditingController(text: "1.00");

  final _longueurPvController = TextEditingController(text: "7.0");
  final _longueurBatterieController = TextEditingController(text: "1.5");
  final _longueurAcController = TextEditingController(text: "1.0");

  bool _isLoadingApi = false;

  final List<String> _typesSysteme = ['Autonome', 'Hybride'];
  final List<String> _secoursList = [
    'Réseau',
    'Groupe',
    'Réseau + groupe',
    'Aucun'
  ];
  final List<String> _chargeCritiqueList = ['Non', 'Oui'];
  final List<String> _technoBatterie = [
    'LiFePO4',
    'AGM',
    'Gel',
    'OPzS',
    'OPzV'
  ];
  final List<String> _implantationList = ['Toiture', 'Sol'];
  final List<String> _tensionBusList = ['Auto', '12', '24', '48'];

  String? _selectedVille = 'Kindu';
  String _selectedTypeSysteme = 'Autonome';
  String _selectedSecours = 'Aucun';
  String _selectedChargeCritique = 'Non';
  String _selectedTechno = 'LiFePO4';
  String _selectedImplantation = 'Toiture';
  String _selectedModulePv = 'Auto';
  String _selectedBatterie = 'Auto';
  String _selectedOnduleur = 'Auto';
  String _selectedRegulateur = 'Auto';
  String _selectedTensionBus = 'Auto';

  int _activeTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _box = Hive.box('nuru_db_v2');
    _initialiserVillesRDC();
    _chargerComposantsCatalogue();
    _chargerParametresExistants();
  }

  bool get _isMobilePlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  void _chargerParametresExistants() {
    final Map? params = _box.get('parametres', defaultValue: null);
    if (params != null) {
      if (params['nomProjet'] != null)
        _nomProjetController.text = params['nomProjet'].toString();
      if (params['marge'] != null)
        _margeController.text = params['marge'].toString();
      if (params['simultaneite'] != null)
        _facteurSimultaneiteController.text = params['simultaneite'].toString();
      if (params['performanceRatio'] != null)
        _performanceRatioController.text =
            params['performanceRatio'].toString();
      if (params['autonomie'] != null)
        _autonomieController.text = params['autonomie'].toString();
      if (params['longueurPv'] != null)
        _longueurPvController.text = params['longueurPv'].toString();
      if (params['longueurBatterie'] != null)
        _longueurBatterieController.text =
            params['longueurBatterie'].toString();
      if (params['longueurAc'] != null)
        _longueurAcController.text = params['longueurAc'].toString();
      if (params['technoBatterie'] != null)
        _selectedTechno = params['technoBatterie'].toString();
      if (params['typeSysteme'] != null)
        _selectedTypeSysteme = params['typeSysteme'].toString();
      if (params['secours'] != null)
        _selectedSecours = params['secours'].toString();
      if (params['chargeCritique'] != null)
        _selectedChargeCritique = params['chargeCritique'].toString();
      if (_selectedTypeSysteme == 'Autonome') _selectedSecours = 'Aucun';
    }
  }

  void _chargerComposantsCatalogue() {
    final List<dynamic> catalogue = _box.get('catalogue', defaultValue: []);
    setState(() {
      _modulesPvList = [
        'Auto',
        ...catalogue
            .where((e) => e['categorie'] == 'Panneaux solaires')
            .map((e) => e['nom'].toString())
      ];
      _batteriesList = [
        'Auto',
        ...catalogue
            .where((e) => e['categorie'] == 'Batteries')
            .map((e) => e['nom'].toString())
      ];
      _onduleursList = [
        'Auto',
        ...catalogue
            .where((e) => e['categorie'] == 'Onduleurs')
            .map((e) => e['nom'].toString())
      ];
      _regulateursList = [
        'Auto',
        ...catalogue
            .where((e) => e['categorie'] == 'Régulateurs')
            .map((e) => e['nom'].toString())
      ];
    });
  }

  void _initialiserVillesRDC() {
    final List<dynamic> data = _box.get('villes', defaultValue: []);
    List<dynamic> nouvellesVilles = List.from(data);
    bool aChange = false;

    for (var entry in villesRDC.entries) {
      bool existe = nouvellesVilles.any((v) => v['nom'] == entry.key);
      if (!existe) {
        nouvellesVilles.add({
          'nom': entry.key,
          'pshDefavorable': 4.0,
          'pshMoyen': 4.5,
          'tempMax': 30.0,
          'tempMin': 15.0,
          'latitude': entry.value[0],
          'longitude': entry.value[1],
          'altitude': 500.0,
        });
        aChange = true;
      }
    }
    if (aChange) _box.put('villes', nouvellesVilles);
    _chargerVillesHive();
  }

  void _chargerVillesHive() {
    final List<dynamic> data = _box.get('villes', defaultValue: []);
    setState(() {
      _villesList = data.map((e) => e['nom'].toString()).toList();
      _villesList.sort();
      if (_villesList.isEmpty) _villesList = ['Kindu'];
      if (_selectedVille == null || !_villesList.contains(_selectedVille)) {
        _selectedVille = _villesList.first;
      }
      _chargerDonneesVilleDepuisHive(_selectedVille!);
    });
  }

  void _chargerDonneesVilleDepuisHive(String nomVille) {
    final List<dynamic> villes = _box.get('villes', defaultValue: []);
    final ville = villes.firstWhere((v) => v['nom'] == nomVille,
        orElse: () => <String, dynamic>{});
    if (ville.isNotEmpty) {
      setState(() {
        _pshDefavorableController.text =
            (ville['pshDefavorable'] as num?)?.toStringAsFixed(2) ?? '4.00';
        _pshMoyenController.text =
            (ville['pshMoyen'] as num?)?.toStringAsFixed(2) ?? '4.50';
        _tempMaxController.text =
            (ville['tempMax'] as num?)?.toStringAsFixed(1) ?? '30.0';
        _tempMinController.text =
            (ville['tempMin'] as num?)?.toStringAsFixed(1) ?? '15.0';
        _altitudeController.text =
            (ville['altitude'] as num?)?.toStringAsFixed(0) ?? '500';
        _latitudeController.text =
            (ville['latitude'] as num?)?.toStringAsFixed(2) ?? '-2.95';
        _longitudeController.text =
            (ville['longitude'] as num?)?.toStringAsFixed(2) ?? '25.92';
      });
    }
  }

  Future<void> _chargerDonneesApi(String villeNom,
      [double lat = -2.95, double lon = 25.92]) async {
    if (villeNom.isEmpty) return;
    setState(() => _isLoadingApi = true);
    try {
      final site = await WeatherService.fetchSiteData(
          ville: villeNom, lat: lat, lon: lon);
      setState(() {
        _pshDefavorableController.text = site.pshDefavorable.toStringAsFixed(2);
        _pshMoyenController.text = site.pshMoyen.toStringAsFixed(2);
        _tempMaxController.text = site.tempMax.toStringAsFixed(1);
        _tempMinController.text = site.tempMin.toStringAsFixed(1);
        _altitudeController.text = site.altitude.toStringAsFixed(0);
        _latitudeController.text = site.latitude.toStringAsFixed(2);
        _longitudeController.text = site.longitude.toStringAsFixed(2);
        _isLoadingApi = false;
        _selectedVille = site.nom;
      });
      await _enregistrerVilleDansHive(site);
    } catch (e) {
      setState(() => _isLoadingApi = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Erreur : Impossible de trouver $villeNom.'),
            backgroundColor: Colors.red));
      }
    }
  }

  void _sauvegarderEtCalculer() {
    if (_selectedVille == null || _selectedVille!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Veuillez sélectionner une ville.'),
          backgroundColor: Colors.red));
      return;
    }
    if (_selectedTypeSysteme == 'Autonome') _selectedSecours = 'Aucun';

    _box.put('parametres', {
      'nomProjet': _nomProjetController.text,
      'marge': double.tryParse(_margeController.text) ?? 0.0,
      'simultaneite':
          double.tryParse(_facteurSimultaneiteController.text) ?? 1.0,
      'performanceRatio':
          double.tryParse(_performanceRatioController.text) ?? 0.65,
      'autonomie': double.tryParse(_autonomieController.text) ?? 1.0,
      'tensionBus': _selectedTensionBus == 'Auto'
          ? 48.0
          : double.tryParse(_selectedTensionBus) ?? 48.0,
      'typeSysteme': _selectedTypeSysteme,
      'secours': _selectedSecours,
      'chargeCritique': _selectedChargeCritique,
      'technoBatterie': _selectedTechno,
      'implantation': _selectedImplantation,
      'longueurPv': double.tryParse(_longueurPvController.text) ?? 7.0,
      'longueurBatterie':
          double.tryParse(_longueurBatterieController.text) ?? 1.5,
      'longueurAc': double.tryParse(_longueurAcController.text) ?? 1.0,
    });

    final List<dynamic> villes = _box.get('villes', defaultValue: []);
    Map<String, dynamic> villeActive = <String, dynamic>{};
    for (var v in villes) {
      if (v is Map && v['nom'] == _selectedVille) {
        villeActive = Map<String, dynamic>.from(v);
        break;
      }
    }
    if (villeActive.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Ville "$_selectedVille" introuvable dans Hive.'),
          backgroundColor: Colors.red));
      return;
    }
    _box.put('site_actif', villeActive);

    _box.put(
        'module_choisi',
        _moduleSelectionneDetails != null
            ? Map<String, dynamic>.from(_moduleSelectionneDetails!)
            : <String, dynamic>{'nom': 'Auto'});
    _box.put(
        'batterie_choisie',
        _batterieSelectionneeDetails != null
            ? Map<String, dynamic>.from(_batterieSelectionneeDetails!)
            : <String, dynamic>{'nom': 'Auto'});
    _box.put(
        'regulateur_choisi',
        _regulateurSelectionneDetails != null
            ? Map<String, dynamic>.from(_regulateurSelectionneDetails!)
            : <String, dynamic>{'nom': 'Auto'});
    _box.put(
        'onduleur_choisi',
        _onduleurSelectionneDetails != null
            ? Map<String, dynamic>.from(_onduleurSelectionneDetails!)
            : <String, dynamic>{'nom': 'Auto'});

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'Données enregistrées ! Le mode Auto va choisir les composants.'),
        backgroundColor: Color(0xFF00C853)));
  }

  Future<Map<String, double>?> _obtenirPositionGps() async {
    if (kIsWeb) {
      try {
        final position =
            await html.window.navigator.geolocation.getCurrentPosition();
        final coords = position.coords;
        if (coords?.latitude != null && coords?.longitude != null)
          return {
            'lat': coords!.latitude!.toDouble(),
            'lon': coords.longitude!.toDouble()
          };
        return null;
      } catch (e) {
        return null;
      }
    }
    if (_isMobilePlatform) {
      try {
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) return null;
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          if (permission == LocationPermission.denied) return null;
        }
        if (permission == LocationPermission.deniedForever) return null;
        Position position = await Geolocator.getCurrentPosition(
            timeLimit: const Duration(seconds: 15));
        return {'lat': position.latitude, 'lon': position.longitude};
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  void _ouvrirDialogueNouvelleVille() {
    final nouvelleVilleController = TextEditingController();
    final latController = TextEditingController(text: "-2.95");
    final lonController = TextEditingController(text: "25.92");

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              title: const Text('Ajouter un lieu'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white),
                        onPressed: () async {
                          final position = await _obtenirPositionGps();
                          if (!context.mounted) return;
                          if (position == null) {
                            String message = kIsWeb
                                ? 'Autorisez la localisation.'
                                : (_isMobilePlatform
                                    ? 'Activez le GPS.'
                                    : 'GPS non disponible sur Windows.');
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text(message)));
                            return;
                          }
                          setStateDialog(() {
                            latController.text =
                                position['lat']!.toStringAsFixed(4);
                            lonController.text =
                                position['lon']!.toStringAsFixed(4);
                            nouvelleVilleController.text = "Ma maison";
                          });
                        },
                        icon: const Icon(Icons.my_location),
                        label: const Text('Utiliser ma position GPS'),
                      ),
                    ),
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: nouvelleVilleController,
                            decoration: const InputDecoration(
                                labelText: 'Recherche (Monde)',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.search)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white),
                          onPressed: () async {
                            String query = nouvelleVilleController.text.trim();
                            if (query.isEmpty) return;
                            final url = Uri.parse(
                                'https://geocoding-api.open-meteo.com/v1/search?name=$query&count=1&language=fr&format=json');
                            try {
                              final response = await http.get(url);
                              if (response.statusCode == 200) {
                                final data = jsonDecode(response.body);
                                if (data['results'] != null &&
                                    data['results'].isNotEmpty) {
                                  final result = data['results'][0];
                                  if (!context.mounted) return;
                                  setStateDialog(() {
                                    nouvelleVilleController.text =
                                        result['name'];
                                    latController.text =
                                        result['latitude'].toString();
                                    lonController.text =
                                        result['longitude'].toString();
                                  });
                                } else {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content:
                                              Text('Aucun résultat trouvé.'),
                                          backgroundColor: Colors.orange));
                                }
                              }
                            } catch (e) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('Erreur réseau.'),
                                      backgroundColor: Colors.red));
                            }
                          },
                          child: const Text('GPS Auto'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    const Row(children: [
                      Expanded(child: Divider()),
                      Text(' OU RDC ', style: TextStyle(color: Colors.grey)),
                      Expanded(child: Divider())
                    ]),
                    const SizedBox(height: 15),
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                          labelText: 'Villes prédéfinies (RDC)',
                          border: OutlineInputBorder()),
                      items: villesRDC.keys
                          .map((String key) => DropdownMenuItem<String>(
                              value: key, child: Text(key)))
                          .toList(),
                      onChanged: (String? newValue) {
                        if (newValue != null) {
                          setStateDialog(() {
                            nouvelleVilleController.text = newValue;
                            latController.text =
                                villesRDC[newValue]![0].toString();
                            lonController.text =
                                villesRDC[newValue]![1].toString();
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        Expanded(
                            child: TextField(
                                controller: latController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true, signed: true),
                                decoration: const InputDecoration(
                                    labelText: 'Lat',
                                    border: OutlineInputBorder()))),
                        const SizedBox(width: 10),
                        Expanded(
                            child: TextField(
                                controller: lonController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true, signed: true),
                                decoration: const InputDecoration(
                                    labelText: 'Lon',
                                    border: OutlineInputBorder()))),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler',
                        style: TextStyle(color: Colors.grey))),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00C853),
                      foregroundColor: Colors.white),
                  onPressed: () {
                    final nomVille = nouvelleVilleController.text.trim();
                    final lat = double.tryParse(latController.text) ?? -2.95;
                    final lon = double.tryParse(lonController.text) ?? 25.92;
                    if (nomVille.isNotEmpty) {
                      Navigator.pop(context);
                      _chargerDonneesApi(nomVille, lat, lon);
                    }
                  },
                  child: const Text('Chercher & Ajouter'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _enregistrerVilleDansHive(SiteData site) async {
    final List<dynamic> currentVilles =
        List.from(_box.get('villes', defaultValue: []));
    int index = currentVilles.indexWhere(
        (v) => v['nom'].toString().toLowerCase() == site.nom.toLowerCase());

    final nouvelleVilleData = {
      'nom': site.nom,
      'pshDefavorable': site.pshDefavorable,
      'pshMoyen': site.pshMoyen,
      'tempMax': site.tempMax,
      'tempMin': site.tempMin,
      'latitude': site.latitude,
      'longitude': site.longitude,
      'altitude': site.altitude,
    };

    if (index != -1) {
      currentVilles[index] = nouvelleVilleData;
    } else {
      currentVilles.add(nouvelleVilleData);
    }

    await _box.put('villes', currentVilles);
    _chargerVillesHive();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Données de ${site.nom} enregistrées !')));
    }
  }

  // ==================== UI ====================
  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF8F9FA),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 900;

          return SingleChildScrollView(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ✅ 1. EN-TÊTE VISUEL (Image de la maison)
                Container(
                  width: double.infinity,
                  height: isWide ? 300 : 200,
                  decoration: const BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage('assets/images/header_solar.jpg'),
                      fit: BoxFit.cover,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withOpacity(0.2),
                          Colors.black.withOpacity(0.7)
                        ],
                      ),
                    ),
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Saisie du Projet',
                          style: TextStyle(
                            fontSize: isWide ? 40 : 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Remplissez les détails de votre installation pour un dimensionnement précis.',
                          style: TextStyle(
                            fontSize: isWide ? 18 : 14,
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ✅ 2. CONTENU PRINCIPAL (Carte blanche avec onglets)
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4)),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ✅ CORRECTION : Barre d'onglets défilable
                        Container(
                          decoration: const BoxDecoration(
                            border: Border(
                                bottom: BorderSide(color: Colors.black12)),
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _buildTabItem(0, '1. PROJET', Icons.business),
                                _buildTabItem(1, '2. SITE', Icons.wb_sunny),
                                _buildTabItem(
                                    2, '3. COMPOSANTS', Icons.solar_power),
                                _buildTabItem(3, '4. CÂBLES', Icons.cable),
                              ],
                            ),
                          ),
                        ),

                        // Zone de contenu
                        Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: _buildActiveTabContent(),
                        ),
                      ],
                    ),
                  ),
                ),

                // ✅ 3. BANDEAU DE PIED DE PAGE (Images + Textes)
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24.0, vertical: 12.0),
                  child: isWide
                      ? Row(
                          children: [
                            Expanded(
                                child: _buildFooterItem(
                                    'assets/images/solar_plan.jpg',
                                    'Panneaux Photovoltaïques',
                                    'Convertissez la lumière du soleil en énergie.')),
                            const SizedBox(width: 24),
                            Expanded(
                                child: _buildFooterItem(
                                    'assets/images/solar_plan.jpg',
                                    'Dimensionnement Précis',
                                    'Calculs basés sur les normes internationales.')),
                          ],
                        )
                      : Column(
                          children: [
                            _buildFooterItem(
                                'assets/images/solar_plan.jpg',
                                'Panneaux Photovoltaïques',
                                'Convertissez la lumière du soleil en énergie.'),
                            const SizedBox(height: 16),
                            _buildFooterItem(
                                'assets/images/solar_plan.jpg',
                                'Dimensionnement Précis',
                                'Calculs basés sur les normes internationales.'),
                          ],
                        ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // GESTION DES ONGLETS ET DU CONTENU
  // ============================================================

  Widget _buildTabItem(int index, String title, IconData icon) {
    final isSelected = _activeTabIndex == index;
    return InkWell(
      onTap: () => setState(() => _activeTabIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? const Color(0xFF00C853) : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: isSelected ? const Color(0xFF00C853) : Colors.grey,
                size: 20),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? const Color(0xFF00C853) : Colors.grey,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveTabContent() {
    switch (_activeTabIndex) {
      case 0:
        return _buildSectionProjet();
      case 1:
        return _buildSectionSite();
      case 2:
        return _buildSectionComposants();
      case 3:
        return _buildSectionCables();
      default:
        return _buildSectionProjet();
    }
  }

  // ============================================================
  // WIDGETS DES SECTIONS (SANS CARD, CAR DÉJÀ DANS LE CONTENEUR BLANC)
  // ============================================================

  Widget _buildSectionProjet() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTextField('Nom du client / projet', _nomProjetController),
        const SizedBox(height: 16),
        _buildDropdown('Site (Ville)', _villesList, _selectedVille, (val) {
          setState(() => _selectedVille = val);
          if (val != null) _chargerDonneesVilleDepuisHive(val);
        }),
        const SizedBox(height: 16),
        _buildDropdown('Type de système', _typesSysteme, _selectedTypeSysteme,
            (val) {
          setState(() {
            _selectedTypeSysteme = val!;
            if (_selectedTypeSysteme == 'Autonome') _selectedSecours = 'Aucun';
          });
        }),
        const SizedBox(height: 16),
        _buildDropdown(
            'Secours (si hybride)',
            _selectedTypeSysteme == 'Autonome' ? ['Aucun'] : _secoursList,
            _selectedSecours,
            (val) => setState(() => _selectedSecours = val!)),
        const SizedBox(height: 16),
        _buildDropdown('Technologie de batterie', _technoBatterie,
            _selectedTechno, (val) => setState(() => _selectedTechno = val!)),
        const SizedBox(height: 16),
        _buildTextField('Marge de croissance des besoins (%)', _margeController,
            suffixText: 'Conseillé 10-25 %'),
        const SizedBox(height: 16),
        _buildTextField('Facteur de simultanéité des charges',
            _facteurSimultaneiteController,
            suffixText: '0,5–0,9 ; 1 = tout allumé'),
        const SizedBox(height: 24),
        // ✅ Bouton de validation dans l'onglet
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00C853),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 20),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: _sauvegarderEtCalculer,
            icon: const Icon(Icons.calculate, size: 24),
            label: const Text('Enregistrer & Calculer',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionSite() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _buildDropdown('Site (Ville)', _villesList, _selectedVille,
                  (val) {
                setState(() => _selectedVille = val);
                if (val != null) _chargerDonneesVilleDepuisHive(val);
              }),
            ),
            const SizedBox(width: 10),
            IconButton(
              onPressed: _ouvrirDialogueNouvelleVille,
              icon: const Icon(Icons.add_circle,
                  color: Color(0xFF1E3A5F), size: 32),
              tooltip: 'Ajouter un nouveau lieu',
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A5F),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: _isLoadingApi
                ? null
                : () {
                    if (_selectedVille != null) {
                      final lat =
                          double.tryParse(_latitudeController.text) ?? -2.95;
                      final lon =
                          double.tryParse(_longitudeController.text) ?? 25.92;
                      _chargerDonneesApi(_selectedVille!, lat, lon);
                    }
                  },
            icon: _isLoadingApi
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.cloud_download),
            label: const Text('Actualiser les données météo (API)'),
          ),
        ),
        const SizedBox(height: 16),
        _buildTextField('PSH Défavorable (h/j)', _pshDefavorableController),
        const SizedBox(height: 16),
        _buildTextField('PSH Moyen annuel (h/j)', _pshMoyenController),
        const SizedBox(height: 16),
        _buildTextField('Température Max (°C)', _tempMaxController),
        const SizedBox(height: 16),
        _buildTextField('Température Min (°C)', _tempMinController),
        const SizedBox(height: 16),
        _buildTextField('Latitude (°)', _latitudeController),
        const SizedBox(height: 16),
        _buildTextField('Longitude (°)', _longitudeController),
        const SizedBox(height: 16),
        _buildTextField('Altitude (m)', _altitudeController),
        const SizedBox(height: 16),
        _buildTextField('Performance Ratio (PR)', _performanceRatioController,
            suffixText: '0,62–0,72'),
        const SizedBox(height: 16),
        _buildTextField('Jours d\'autonomie', _autonomieController,
            suffixText: 'ex: 1,00 j'),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00C853),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 20),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: _sauvegarderEtCalculer,
            icon: const Icon(Icons.calculate, size: 24),
            label: const Text('Enregistrer & Calculer',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionComposants() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () {
              _chargerComposantsCatalogue();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Liste des composants rafraîchie !')));
            },
            icon: const Icon(Icons.refresh, color: Colors.blue),
            label: const Text('Rafraîchir le catalogue',
                style: TextStyle(color: Colors.blue)),
          ),
        ),
        _buildDropdown('Module PV', _modulesPvList, _selectedModulePv, (val) {
          setState(() {
            _selectedModulePv = val!;
            if (val != 'Auto') {
              final catalogue = _box.get('catalogue', defaultValue: []);
              final trouve = catalogue.firstWhere((e) => e['nom'] == val,
                  orElse: () => <String, dynamic>{});
              _moduleSelectionneDetails = trouve.isEmpty ? null : trouve;
            } else {
              _moduleSelectionneDetails = null;
            }
          });
        }),
        const SizedBox(height: 16),
        _buildDropdown('Unité de batterie', _batteriesList, _selectedBatterie,
            (val) {
          setState(() {
            _selectedBatterie = val!;
            if (val != 'Auto') {
              final catalogue = _box.get('catalogue', defaultValue: []);
              final trouve = catalogue.firstWhere((e) => e['nom'] == val,
                  orElse: () => <String, dynamic>{});
              _batterieSelectionneeDetails = trouve.isEmpty ? null : trouve;
            } else {
              _batterieSelectionneeDetails = null;
            }
          });
        }),
        if (_moduleSelectionneDetails != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200)),
            child: Text(
                'Détails du panneau : Voc ${_moduleSelectionneDetails!['voc']} V • Vmp ${_moduleSelectionneDetails!['vmp']} V • Isc ${_moduleSelectionneDetails!['isc']} A',
                style: TextStyle(
                    fontSize: 12,
                    color: Colors.blue.shade900,
                    fontWeight: FontWeight.w500)),
          ),
        ],
        const SizedBox(height: 16),
        _buildDropdown('Onduleur-chargeur', _onduleursList, _selectedOnduleur,
            (val) {
          setState(() {
            _selectedOnduleur = val!;
            if (val != 'Auto') {
              final catalogue = _box.get('catalogue', defaultValue: []);
              final trouve = catalogue.firstWhere((e) => e['nom'] == val,
                  orElse: () => <String, dynamic>{});
              _onduleurSelectionneDetails = trouve.isEmpty ? null : trouve;
            } else {
              _onduleurSelectionneDetails = null;
            }
          });
        }),
        const SizedBox(height: 16),
        _buildDropdown('Régulateur MPPT', _regulateursList, _selectedRegulateur,
            (val) {
          setState(() {
            _selectedRegulateur = val!;
            if (val != 'Auto') {
              final catalogue = _box.get('catalogue', defaultValue: []);
              final trouve = catalogue.firstWhere((e) => e['nom'] == val,
                  orElse: () => <String, dynamic>{});
              _regulateurSelectionneDetails = trouve.isEmpty ? null : trouve;
            } else {
              _regulateurSelectionneDetails = null;
            }
          });
        }),
        const SizedBox(height: 16),
        _buildDropdown(
            'Tension du bus batterie (V)',
            _tensionBusList,
            _selectedTensionBus,
            (val) => setState(() => _selectedTensionBus = val!)),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00C853),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 20),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: _sauvegarderEtCalculer,
            icon: const Icon(Icons.calculate, size: 24),
            label: const Text('Enregistrer & Calculer',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionCables() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTextField(
            'Longueur string PV → régulateur', _longueurPvController,
            suffixText: 'Guide : chute ≤ 1,5 %'),
        const SizedBox(height: 16),
        _buildTextField(
            'Longueur batterie ↔ onduleur', _longueurBatterieController,
            suffixText: 'Le plus court possible'),
        const SizedBox(height: 16),
        _buildTextField(
            'Longueur AC onduleur → tableau', _longueurAcController),
        const SizedBox(height: 24),
        // ✅ Informations techniques
        if (_selectedTypeSysteme == 'Hybride')
          _buildInfoCard()
        else if (_selectedTypeSysteme == 'Autonome')
          _buildInfoAutonomeCard(),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00C853),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 20),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: _sauvegarderEtCalculer,
            icon: const Icon(Icons.calculate, size: 24),
            label: const Text('Enregistrer & Calculer',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // WIDGETS DE PIED DE PAGE (Images)
  // ============================================================

  Widget _buildFooterItem(String imagePath, String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
      ),
      child: Row(
        children: [
          Image.asset(imagePath, height: 60, fit: BoxFit.contain),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: Color(0xFF1E3A5F))),
                const SizedBox(height: 4),
                Text(subtitle,
                    style:
                        const TextStyle(fontSize: 12, color: Colors.black54)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // WIDGETS UTILITAIRES (CHAMPS DE SAISIE)
  // ============================================================

  Widget _buildTextField(String label, TextEditingController controller,
      {String? suffixText}) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffixText,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        labelStyle: const TextStyle(color: Colors.black54),
      ),
    );
  }

  Widget _buildDropdown(String label, List<String> items, String? currentValue,
      ValueChanged<String?> onChanged) {
    String? safeValue = (currentValue != null && items.contains(currentValue))
        ? currentValue
        : (items.isNotEmpty ? items.first : null);
    return DropdownButtonFormField<String>(
      value: safeValue,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        labelStyle: const TextStyle(color: Colors.black54),
      ),
      items: items
          .map((value) => DropdownMenuItem(
              value: value,
              child: Text(value, overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildInfoCard() {
    bool isReseau = _selectedSecours == 'Réseau';
    bool isGroupe =
        _selectedSecours == 'Groupe' || _selectedSecours == 'Réseau + groupe';
    final isLithium = _selectedTechno.contains('LiFePO4');
    final courantMin = isLithium ? '0,5' : '0,2';
    final technoText = isLithium ? 'LiFePO4' : 'Plomb';

    return Card(
      color: Colors.blue.shade50,
      elevation: 0,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: Colors.blue.shade200)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.info_outline, color: Colors.blue.shade700),
              const SizedBox(width: 8),
              Expanded(
                  child: Text('Recommandations techniques (Hybride)',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade800)))
            ]),
            const SizedBox(height: 12),
            if (isReseau || _selectedSecours == 'Réseau + groupe') ...[
              Text(
                  'Pour un hybride réseau + batterie : le courant de charge de l\'onduleur-chargeur doit être ≥ $courantMin × C_batterie (pour les batteries $technoText).',
                  style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 8)
            ],
            if (isGroupe) ...[
              Text(
                  'Pour un hybride avec groupe : le groupe doit pouvoir fournir à la fois la puissance des charges ET le courant de charge de la batterie. La règle du §11.1 est : P_gen ≥ 1,25 × (P_charges + P_charge batterie).',
                  style: const TextStyle(fontSize: 13))
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoAutonomeCard() {
    final isLithium = _selectedTechno.contains('LiFePO4');
    final autonomieConseillee = isLithium ? '1–2 jours' : '2–3 jours';
    final technoText = isLithium ? 'LiFePO4' : 'Plomb';

    return Card(
      color: Colors.orange.shade50,
      elevation: 0,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: Colors.orange.shade200)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.wb_sunny_outlined, color: Colors.orange.shade800),
              const SizedBox(width: 8),
              Expanded(
                  child: Text('Recommandations techniques (Autonome)',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.orange.shade900)))
            ]),
            const SizedBox(height: 12),
            Text(
                'Pour un autonome sans secours : l\'autonomie doit être augmentée ($autonomieConseillee en $technoText) pour pallier les jours sans soleil.',
                style: const TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
