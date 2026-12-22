import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'dart:convert';
import '../../core/services/weather_service.dart';
import '../../core/models/site_data.dart';
import '../../core/calculs/battery_calculator.dart';
import '../../core/calculs/groupe_calculator.dart';
import '../../core/calculs/couplage_ac_calc.dart';
import '../../core/constants/calc_constants.dart';
import '../../core/data/villes_rdc_data.dart';
import '../../core/services/villes_service.dart';

import 'package:geolocator/geolocator.dart';
import 'package:universal_html/html.dart' as html;
import 'onduleur_champ_selector.dart';

enum _Niveau { ok, avertissement, bloquant }

/// Résultat d'une analyse de compatibilité d'un composant.
class _AlerteComposant {
  final _Niveau niveau;
  final String titre;
  final String message;
  final String suggestion;
  final String image;
  const _AlerteComposant({
    required this.niveau,
    required this.titre,
    required this.message,
    this.suggestion = '',
    this.image = 'regulateur.jpg',
  });
}

/// Bilan simplifié des charges saisies dans la page Charges.
class _BilanCharges {
  final double energieBase; // Wh/j avant marge
  final double puissanceInstallee; // W
  final double puissanceSimultanee; // W (installée × simultanéité)
  final double pic; // W (surcharge de démarrage max)
  final int nbCharges;
  const _BilanCharges({
    required this.energieBase,
    required this.puissanceInstallee,
    required this.puissanceSimultanee,
    required this.pic,
    required this.nbCharges,
  });

  bool get vide => nbCharges == 0 || energieBase <= 0;

  /// Même règle que EnergyCalculator.powerForInverter
  double get puissanceOnduleur => puissanceSimultanee + pic;
}

/// Estimation du parc batterie (mêmes formules que BatteryCalculator).
class _EstBatterie {
  final double capaciteNecessaireAh;
  final double capaciteInstalleeAh;
  final int series;
  final int branches;
  final double tensionReelle;
  final double coefChargeMax;
  final double coefDechargeMax;
  const _EstBatterie({
    required this.capaciteNecessaireAh,
    required this.capaciteInstalleeAh,
    required this.series,
    required this.branches,
    required this.tensionReelle,
    required this.coefChargeMax,
    required this.coefDechargeMax,
  });
}

class SaisiePage extends StatefulWidget {
  const SaisiePage({super.key});

  @override
  State<SaisiePage> createState() => _SaisiePageState();
}

class _SaisiePageState extends State<SaisiePage> {
  /// Toutes les villes du référentiel RDC (nom -> [latitude, longitude]).
  static final Map<String, List<double>> villesRDC = {
    for (final v in VillesRDCData.liste) v.nom: [v.lat, v.lon],
  };

  final Map<String, List<String>> famillesBatteries = {
    'Plomb-Acide': ['AGM', 'Gel', 'OPzS', 'OPzV', 'Plomb ouvert'],
    'Lithium-Ion': ['LiFePO4', 'NMC', 'NCA', 'LTO'],
    'Nickel-Cadmium': ['NiCd'],
    'Sodium-Ion': ['Sodium-Ion'],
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
  final _clientNomController = TextEditingController();
  final _clientContactController = TextEditingController();
  final _installateurNomController = TextEditingController();
  final _installateurContactController = TextEditingController();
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
  final _reseauHeuresController = TextEditingController(text: "12");
  final _reseauDebutController = TextEditingController(text: "18");

  bool _isLoadingApi = false;

  // --- Architecture : couplage DC / couplage AC ---
  final List<String> _architectures = ['Couplage DC', 'Couplage AC'];
  String _selectedArchitecture = 'Couplage DC';
  final _partAcController = TextEditingController(); // vide = Auto
  Map<String, dynamic>? _champChoisi;
  Map? _ancienChamp;

  final List<String> _typesSysteme = ['Autonome', 'Hybride'];
  final List<String> _secoursList = [
    'Réseau',
    'Groupe',
    'Réseau + groupe',
    'Aucun'
  ];
  final List<String> _chargeCritiqueList = ['Non', 'Oui'];
  final List<String> _implantationList = ['Toiture', 'Sol'];
  final List<String> _tensionBusList = ['Auto', '12', '24', '48'];

  String? _selectedVille = 'Kindu';
  String _selectedTypeSysteme = 'Autonome';
  String _selectedSecours = 'Aucun';
  String _selectedChargeCritique = 'Non';

  String _familleSelectionnee = 'Lithium-Ion';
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
    // Retrouve la ville déjà choisie (sinon on retombait toujours sur Kindu)
    final siteActif = _box.get('site_actif', defaultValue: null);
    if (siteActif is Map && siteActif['nom'] != null) {
      _selectedVille = siteActif['nom'].toString();
    }
    final Map? params = _box.get('parametres', defaultValue: null);
    if (params != null) {
      if (params['architecture'] != null &&
          _architectures.contains(params['architecture'].toString())) {
        _selectedArchitecture = params['architecture'].toString();
      }
      _partAcController.text =
          params['partAcPct'] == null ? '' : params['partAcPct'].toString();
      _ancienChamp = params['champ'] is Map ? params['champ'] as Map : null;
      _champChoisi =
          trouverOnduleurChamp(_box, _ancienChamp?['nom']?.toString());
      if (params['nomProjet'] != null)
        _nomProjetController.text = params['nomProjet'].toString();
      _clientNomController.text = (params['clientNom'] ?? '').toString();
      _clientContactController.text =
          (params['clientContact'] ?? '').toString();
      _installateurNomController.text =
          (params['installateurNom'] ?? '').toString();
      _installateurContactController.text =
          (params['installateurContact'] ?? '').toString();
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
      if (params['reseauHeures'] != null)
        _reseauHeuresController.text = params['reseauHeures'].toString();
      if (params['reseauDebut'] != null)
        _reseauDebutController.text = params['reseauDebut'].toString();
      if (params['tensionBus'] != null) {
        double tb = (params['tensionBus'] as num).toDouble();
        _selectedTensionBus = tb == 0 || params['tensionBusAuto'] == true
            ? 'Auto'
            : tb.toStringAsFixed(0);
        if (!_tensionBusList.contains(_selectedTensionBus))
          _selectedTensionBus = 'Auto';
      }

      if (params['technoBatterie'] != null) {
        _selectedTechno = params['technoBatterie'].toString();
        for (var entry in famillesBatteries.entries) {
          if (entry.value.contains(_selectedTechno)) {
            _familleSelectionnee = entry.key;
            break;
          }
        }
        final savedModule = _box.get('module_choisi', defaultValue: null);
        if (savedModule is Map) {
          _selectedModulePv = savedModule['nom']?.toString() ?? 'Auto';
          _moduleSelectionneDetails = savedModule['details'] is Map
              ? Map<String, dynamic>.from(savedModule['details'])
              : null;
        }
      }

      if (params['typeSysteme'] != null)
        _selectedTypeSysteme = params['typeSysteme'].toString();
      if (params['secours'] != null)
        _selectedSecours = params['secours'].toString();
      if (params['chargeCritique'] != null)
        _selectedChargeCritique = params['chargeCritique'].toString();
      if (_selectedTypeSysteme == 'Autonome') _selectedSecours = 'Aucun';
    }

    final savedModule = _box.get('module_choisi', defaultValue: null);
    if (savedModule is Map) {
      _selectedModulePv = savedModule['nom']?.toString() ?? 'Auto';
      _moduleSelectionneDetails = savedModule['details'] is Map
          ? Map<String, dynamic>.from(savedModule['details'])
          : null;
    }

    final savedBatterie = _box.get('batterie_choisie', defaultValue: null);
    if (savedBatterie is Map) {
      _selectedBatterie = savedBatterie['nom']?.toString() ?? 'Auto';
      _batterieSelectionneeDetails = savedBatterie['details'] is Map
          ? Map<String, dynamic>.from(savedBatterie['details'])
          : null;
    }

    final savedRegulateur = _box.get('regulateur_choisi', defaultValue: null);
    if (savedRegulateur is Map) {
      _selectedRegulateur = savedRegulateur['nom']?.toString() ?? 'Auto';
      _regulateurSelectionneDetails = savedRegulateur['details'] is Map
          ? Map<String, dynamic>.from(savedRegulateur['details'])
          : null;
    }

    final savedOnduleur = _box.get('onduleur_choisi', defaultValue: null);
    if (savedOnduleur is Map) {
      _selectedOnduleur = savedOnduleur['nom']?.toString() ?? 'Auto';
      _onduleurSelectionneDetails = savedOnduleur['details'] is Map
          ? Map<String, dynamic>.from(savedOnduleur['details'])
          : null;
    }

    _chargerComposantsCatalogue();
  }

  /// Relit toujours les caractéristiques depuis le catalogue (source de vérité).
  Map<String, dynamic>? _trouverDansCatalogue(String nom) {
    final catalogue = _box.get('catalogue', defaultValue: []) as List;
    for (final e in catalogue) {
      if (e is Map && e['nom'] == nom) {
        return Map<String, dynamic>.from(e);
      }
    }
    return null;
  }

  void _chargerComposantsCatalogue() {
    final List<dynamic> catalogue = _box.get('catalogue', defaultValue: []);
    final double tensionBusCible = _busEffectif;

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
            .where((e) =>
                e['categorie'] == 'Batteries' &&
                e['technologie'].toString().toLowerCase() ==
                    _selectedTechno.toLowerCase())
            .map((e) => e['nom'].toString())
      ];

      _onduleursList = [
        'Auto',
        ...catalogue
            .where((e) =>
                e['categorie'] == 'Onduleurs' &&
                (e['tension'] as num?)?.toDouble() == tensionBusCible)
            .map((e) => e['nom'].toString())
      ];

      _regulateursList = [
        'Auto',
        ...catalogue
            .where((e) =>
                e['categorie'] == 'Régulateurs' &&
                (e['tension'] == null ||
                    (e['tension'] as num?)?.toDouble() == tensionBusCible))
            .map((e) => e['nom'].toString())
      ];

      if (!_modulesPvList.contains(_selectedModulePv)) {
        _selectedModulePv = 'Auto';
        _moduleSelectionneDetails = null;
      }
      if (!_batteriesList.contains(_selectedBatterie)) {
        _selectedBatterie = 'Auto';
        _batterieSelectionneeDetails = null;
      }
      if (!_onduleursList.contains(_selectedOnduleur)) {
        _selectedOnduleur = 'Auto';
        _onduleurSelectionneDetails = null;
      }
      if (!_regulateursList.contains(_selectedRegulateur)) {
        _selectedRegulateur = 'Auto';
        _regulateurSelectionneDetails = null;
      }

      // ✅ Resynchronise les détails avec le catalogue actuel
      if (_selectedModulePv != 'Auto') {
        _moduleSelectionneDetails = _trouverDansCatalogue(_selectedModulePv);
      }
      if (_selectedBatterie != 'Auto') {
        _batterieSelectionneeDetails = _trouverDansCatalogue(_selectedBatterie);
      }
      if (_selectedOnduleur != 'Auto') {
        _onduleurSelectionneDetails = _trouverDansCatalogue(_selectedOnduleur);
      }
      if (_selectedRegulateur != 'Auto') {
        _regulateurSelectionneDetails =
            _trouverDansCatalogue(_selectedRegulateur);
      }
    });
  }

  Future<void> _initialiserVillesRDC() async {
    // Ajoute toutes les villes manquantes, répare les anciennes lignes
    // incomplètes, et ATTEND l'écriture avant de relire.
    await VillesService.initialiser(_box);
    if (!mounted) return;
    _chargerVillesHive();
  }

  void _chargerVillesHive() {
    final data = VillesService.lireVilles(_box);
    setState(() {
      _villesList = data.map((e) => e['nom'].toString()).toList();
      _villesList.sort();
      if (_villesList.isEmpty) _villesList = ['Kindu'];
      if (_selectedVille == null || !_villesList.contains(_selectedVille)) {
        _selectedVille =
            _villesList.contains('Kindu') ? 'Kindu' : _villesList.first;
      }
      _chargerDonneesVilleDepuisHive(_selectedVille!);
    });
  }

  void _chargerDonneesVilleDepuisHive(String nomVille) {
    final ville = VillesService.trouver(_box, nomVille);
    if (ville != null && ville.isNotEmpty) {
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

  /// Enregistre tout de suite la ville choisie comme site actif, pour que la
  /// page Résultats et le PDF utilisent cette ville.
  Future<void> _enregistrerSiteActif() async {
    final nom = _selectedVille;
    if (nom == null || nom.isEmpty) return;
    final trouvee = VillesService.trouver(_box, nom);
    if (trouvee == null) return;
    final site = Map<String, dynamic>.from(trouvee);

    void surcharge(String cle, TextEditingController c) {
      final v = _lireNombre(c);
      if (v != null) site[cle] = v;
    }

    surcharge('pshDefavorable', _pshDefavorableController);
    surcharge('pshMoyen', _pshMoyenController);
    surcharge('tempMax', _tempMaxController);
    surcharge('tempMin', _tempMinController);
    surcharge('altitude', _altitudeController);
    surcharge('latitude', _latitudeController);
    surcharge('longitude', _longitudeController);
    site['nom'] = nom;
    await _box.put('site_actif', site);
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

  void _afficherAlerteSuggestion({
    required String titre,
    required String message,
    required String suggestion,
    required String image,
  }) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded,
                  color: Colors.orange.shade700, size: 28),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(titre,
                      style: TextStyle(color: Colors.orange.shade900))),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message, style: const TextStyle(fontSize: 14, height: 1.4)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Image.asset(
                        'assets/images/$image',
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 60,
                          height: 60,
                          color: Colors.grey.shade200,
                          child: const Icon(Icons.broken_image,
                              color: Colors.grey),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        suggestion,
                        style: TextStyle(
                            fontSize: 13,
                            color: Colors.orange.shade900,
                            fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Compris')),
          ],
        );
      },
    );
  }

  // ============================================================
  // ✅ VÉRIFICATION DU RÉGULATEUR (basée sur les CHARGES)
  // ============================================================
  double _valNum(Map<String, dynamic>? m, String k) {
    final v = m?[k];
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.replaceAll(',', '.')) ?? 0.0;
    return 0.0;
  }

  // ============================================================
  // ✅ OUTILS DE CONTRÔLE (lecture des charges, estimations)
  // ============================================================
  double? _lireNombre(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  /// Tension de bus réellement enregistrée (Auto = 48 V, comme à l'enregistrement).
  double get _busEffectif {
    if (_selectedTensionBus == 'Auto') {
      return tensionBusConseillee(_bilanCharges().puissanceInstallee);
    }
    return double.tryParse(_selectedTensionBus) ?? 48.0;
  }

  BatteryParams get _batterie => BatteryParams.pour(_selectedTechno);

  bool get _secoursReseau =>
      _selectedTypeSysteme == 'Hybride' &&
      (_selectedSecours == 'Réseau' || _selectedSecours == 'Réseau + groupe');

  bool get _secoursGroupe =>
      _selectedTypeSysteme == 'Hybride' &&
      (_selectedSecours == 'Groupe' || _selectedSecours == 'Réseau + groupe');

  bool get _hybrideAvecChargeur => _secoursReseau || _secoursGroupe;

  /// Paramètres batterie (mêmes que BatteryCalculator).
  Map<String, double> _paramsTechno() => {
        'dod': _batterie.dod,
        'rend': _batterie.rendement,
        'kT': _batterie.kT,
        'cCharge': _batterie.cRateCharge,
        'cDecharge': _batterie.cRateDecharge,
      };

  _BilanCharges _bilanCharges() {
    final charges = _box.get('projet_charges', defaultValue: []) as List;
    double eBase = 0.0, pInst = 0.0, pic = 0.0;
    int n = 0;
    for (final item in charges) {
      if (item is! Map) continue;
      final p = ((item['puissancePerso'] ?? item['puissanceBiblio']) as num?)
              ?.toDouble() ??
          0.0;
      final q = (item['quantite'] as num?)?.toDouble() ?? 0.0;
      final t = ((item['tauxCyclePerso'] ?? item['tauxCycleBiblio']) as num?)
              ?.toDouble() ??
          1.0;
      final hj = (item['heuresJour'] as num?)?.toDouble() ?? 0.0;
      final hn = (item['heuresNuit'] as num?)?.toDouble() ?? 0.0;
      final dem = (item['demarrage'] as num?)?.toDouble() ?? 1.0;
      final inst = p * q;
      eBase += inst * t * (hj + hn);
      pInst += inst;
      if (inst * (dem - 1) > pic) pic = inst * (dem - 1);
      n++;
    }
    double sim = _lireNombre(_facteurSimultaneiteController) ?? 1.0;
    if (sim <= 0 || sim > 1) sim = 1.0;
    return _BilanCharges(
      energieBase: eBase,
      puissanceInstallee: pInst,
      puissanceSimultanee: pInst * sim,
      pic: pic,
      nbCharges: n,
    );
  }

  _EstBatterie? _estimerBatterie() {
    final b = _bilanCharges();
    if (b.vide) return null;
    final bus = _busEffectif;
    final marge =
        (_lireNombre(_margeController) ?? 0.0).clamp(0.0, 200.0).toDouble();
    final autonomie = _lireNombre(_autonomieController) ?? 1.0;
    if (autonomie <= 0) return null;

    final p = _paramsTechno();
    final eDC = b.energieBase * (1 + marge / 100) / 0.90;
    final capWh = (eDC * autonomie) / (p['dod']! * p['rend']! * p['kT']!);
    final capAh = capWh / bus;

    double tUnite = 12.8;
    double cUnite = 100.0;
    final d =
        (_selectedBatterie != 'Auto') ? _batterieSelectionneeDetails : null;
    if (d != null) {
      final t = _valNum(d, 'tension');
      final c = _valNum(d, 'capacite');
      if (t > 0) tUnite = t;
      if (c > 0) cUnite = c;
    }

    int series = (bus / tUnite).ceil();
    if (series < 1) series = 1;
    int branches = (capAh / cUnite).ceil();
    if (branches < 1) branches = 1;
    final capInstallee = (d != null) ? branches * cUnite : capAh;
    final tReelle = (d != null) ? series * tUnite : bus;

    return _EstBatterie(
      capaciteNecessaireAh: capAh,
      capaciteInstalleeAh: capInstallee,
      series: series,
      branches: branches,
      tensionReelle: tReelle,
      coefChargeMax: p['cCharge']!,
      coefDechargeMax: p['cDecharge']!,
    );
  }

  /// Estimation de la puissance PV nécessaire (Wc) à partir des charges
  /// (avec marge de croissance, PSH défavorable et PR saisis).
  double _estimerPuissancePvNecessaire() {
    final b = _bilanCharges();
    if (b.vide) return 0.0;
    final marge =
        (_lireNombre(_margeController) ?? 0.0).clamp(0.0, 200.0).toDouble();
    final energie = b.energieBase * (1 + marge / 100);
    double psh = _lireNombre(_pshDefavorableController) ?? 0.0;
    if (psh <= 0) psh = 4.0;
    final pr = _lireNombre(_performanceRatioController) ?? 0.65;
    if (pr <= 0) return 0.0;
    return energie / (psh * pr);
  }

  // ---------- Couplage AC : répartition estimée du champ ----------
  bool get _couplageAcActif =>
      _selectedArchitecture == 'Couplage AC' && _champChoisi != null;

  /// Wc raccordés à l'onduleur de champ (même règle que CouplageAcCalculator).
  double _estimerPvAcWc() {
    if (!_couplageAcActif) return 0.0;
    final pv = _estimerPuissancePvNecessaire();
    final part = _lireNombre(_partAcController);
    if (part != null) return pv * part.clamp(0.0, 100.0) / 100;
    return math.min(
        pv,
        _valNum(_champChoisi, 'puissanceAcW') *
            CouplageAcCalculator.ratioDcAcMax);
  }

  /// Seuls ces Wc passent par les régulateurs MPPT.
  double _estimerPvDcWc() =>
      math.max(0.0, _estimerPuissancePvNecessaire() - _estimerPvAcWc());

  /// Puissance PV qui charge la batterie : DC + part AC limitée au chargeur.
  double _estimerPvChargeWc(double tension) {
    double ac = _estimerPvAcWc();
    final d = _onduleurSelectionneDetails;
    if (_selectedOnduleur != 'Auto' && d != null) {
      final p = _valNum(d, 'puissance');
      final chg = _valNum(d, 'courantChargeur');
      if (p > 0 && chg > 0) {
        final b = _bilanCharges();
        final s = _valNum(d, 'surchargeMax');
        final n = math.max(
            1,
            math.max((b.puissanceSimultanee * 1.10 / p).ceil(),
                (b.puissanceOnduleur / (p * (s >= 1 ? s : 2.0))).ceil()));
        ac = math.min(ac, chg * n * tension);
      }
    }
    return _estimerPvDcWc() + ac;
  }

  _AlerteComposant _ok(String titre, String message,
          {String suggestion = '', String image = 'regulateur.jpg'}) =>
      _AlerteComposant(
          niveau: _Niveau.ok,
          titre: titre,
          message: message,
          suggestion: suggestion,
          image: image);

  _AlerteComposant _warn(String titre, String message,
          {String suggestion = '', String image = 'regulateur.jpg'}) =>
      _AlerteComposant(
          niveau: _Niveau.avertissement,
          titre: titre,
          message: message,
          suggestion: suggestion,
          image: image);

  _AlerteComposant _bloq(String titre, String message,
          {String suggestion = '', String image = 'regulateur.jpg'}) =>
      _AlerteComposant(
          niveau: _Niveau.bloquant,
          titre: titre,
          message: message,
          suggestion: suggestion,
          image: image);

  /// Analyse la compatibilité panneau / régulateur / bus / charges.
  /// Retourne null si rien à vérifier (panneau ou régulateur en "Auto").
  _AlerteComposant? _analyserRegulateur() {
    if (_selectedRegulateur == 'Auto' || _selectedModulePv == 'Auto') {
      return null;
    }

    final reg = _regulateurSelectionneDetails;
    final mod = _moduleSelectionneDetails;

    // 1. Données du catalogue incomplètes → bloquant
    final manquants = <String>[];
    if (reg == null || _valNum(reg, 'courant') <= 0) {
      manquants.add('courant de sortie du régulateur');
    }
    if (reg == null || _valNum(reg, 'vMpptMax') <= 0) {
      manquants.add('tension PV max du régulateur');
    }
    if (mod == null || _valNum(mod, 'puissance') <= 0) {
      manquants.add('puissance du panneau');
    }
    if (mod == null || _valNum(mod, 'voc') <= 0) {
      manquants.add('Voc du panneau');
    }
    if (manquants.isNotEmpty) {
      return _AlerteComposant(
        niveau: _Niveau.bloquant,
        titre: 'Caractéristiques incomplètes',
        message:
            'Impossible de vérifier la compatibilité : il manque dans le catalogue → ${manquants.join(', ')}.',
        suggestion:
            'Complétez ces champs dans l\'onglet Catalogue, puis cliquez sur « Rafraîchir le catalogue ».',
      );
    }

    final double tensionBus = _busEffectif;

    final iMaxReg = _valNum(reg, 'courant');
    final vMaxReg = _valNum(reg, 'vMpptMax');
    final pPanneau = _valNum(mod, 'puissance');
    final voc = _valNum(mod, 'voc');
    final coefVoc = _valNum(mod, 'coefTempVoc'); // en %/°C, négatif
    final nomReg = _selectedRegulateur;

    // 2. Tension : Voc corrigé à froid (25 °C → ~10 °C) → bloquant
    final vocFroid =
        coefVoc < 0 ? voc * (1 + (-coefVoc / 100) * 15) : voc * 1.1;
    if (vocFroid > vMaxReg) {
      return _AlerteComposant(
        niveau: _Niveau.bloquant,
        titre: 'Régulateur incompatible (Tension)',
        message:
            'Voc du panneau à froid ≈ ${vocFroid.toStringAsFixed(1)} V, supérieure à la tension PV max du régulateur (${vMaxReg.toStringAsFixed(0)} V).\n'
            'Risque : destruction du régulateur, même avec un seul panneau.',
        suggestion:
            'Choisissez un régulateur avec une tension PV max d\'au moins ${(vocFroid * 1.1).toStringAsFixed(0)} V.',
      );
    }

    // 3. Courant : basé sur les charges (nombre de panneaux × courant)
    final pvNecessaireWc = _estimerPuissancePvNecessaire();
    final chargesSaisies = pvNecessaireWc > 0;
    final pvDcWc = _estimerPvDcWc();
    if (chargesSaisies && pvDcWc <= 0) {
      return _ok('Régulateur non nécessaire (couplage AC)',
          'Tout le champ passe par l\'onduleur de champ.');
    }
    final nbPanneaux =
        chargesSaisies ? (pvDcWc / pPanneau).ceil().clamp(1, 100000) : 1;
    final puissanceChamp = nbPanneaux * pPanneau;
    final courantChamp = puissanceChamp / tensionBus;
    final nbRegulateurs =
        ((courantChamp * 1.25) / iMaxReg).ceil().clamp(1, 100000);
    final courantUnPanneau = pPanneau / tensionBus;

    final infoCharges = chargesSaisies
        ? '${_couplageAcActif ? 'Partie DC (hors onduleur de champ) : il' : 'Pour vos charges, il'} faudrait ≈ $nbPanneaux panneau(x), soit ≈ ${courantChamp.toStringAsFixed(0)} A et $nbRegulateurs régulateur(s) de ce type en parallèle.'
        : 'Aucune charge saisie : vérification faite sur 1 panneau. Renseignez la page Charges pour une estimation complète.';

    if (courantUnPanneau > iMaxReg) {
      return _AlerteComposant(
        niveau: _Niveau.avertissement,
        titre: 'Régulateur sous-dimensionné',
        message:
            'À ${tensionBus.toStringAsFixed(0)} V, un seul panneau de ${pPanneau.toStringAsFixed(0)} Wc débite déjà ≈ ${courantUnPanneau.toStringAsFixed(1)} A, alors que le régulateur est limité à ${iMaxReg.toStringAsFixed(0)} A.\n$infoCharges',
        suggestion:
            'Passez à une tension de bus plus élevée (24 ou 48 V) ou choisissez un régulateur d\'au moins ${(courantUnPanneau * 1.25).toStringAsFixed(0)} A.',
      );
    }

    if (nbRegulateurs > 4) {
      return _AlerteComposant(
        niveau: _Niveau.avertissement,
        titre: 'Charges élevées pour ce régulateur',
        message:
            'Vos charges demandent ≈ $nbPanneaux panneau(x) (${puissanceChamp.toStringAsFixed(0)} Wc), soit ≈ ${courantChamp.toStringAsFixed(0)} A à ${tensionBus.toStringAsFixed(0)} V. Avec un régulateur de ${iMaxReg.toStringAsFixed(0)} A, il en faudrait $nbRegulateurs en parallèle.',
        suggestion: _couplageAcActif
            ? 'Augmentez la part du champ sur l\'onduleur de champ, ou prenez un régulateur plus puissant.'
            : 'Au-delà de 4 régulateurs, préférez un modèle plus puissant, un bus 24/48 V ou le couplage AC.',
      );
    }

    return _AlerteComposant(
      niveau: _Niveau.ok,
      titre: 'Régulateur compatible',
      message:
          '$nbRegulateurs × $nomReg pour ≈ $nbPanneaux panneau(x) (${courantChamp.toStringAsFixed(0)} A à ${tensionBus.toStringAsFixed(0)} V).'
          '${chargesSaisies ? '' : ' (Aucune charge saisie : estimation sur 1 panneau.)'}',
    );
  }

  // ============================================================
  // ✅ CONTRÔLES — PARAMÈTRES DU PROJET
  // ============================================================
  List<_AlerteComposant> _alertesParametresProjet() {
    final l = <_AlerteComposant>[];
    final marge = _lireNombre(_margeController);
    final sim = _lireNombre(_facteurSimultaneiteController);

    if (marge == null || marge < 0) {
      l.add(_bloq('Marge de croissance invalide',
          'La marge doit être un nombre positif (ex : 15).',
          suggestion: 'Saisissez une valeur entre 10 et 25 %.'));
    } else if (marge < 10) {
      l.add(_warn('Marge de croissance faible',
          'Marge de ${marge.toStringAsFixed(1)} % : aucune réserve pour l\'évolution des besoins.',
          suggestion: 'Conseillé : 10 à 25 %.'));
    } else if (marge > 30) {
      l.add(_warn('Marge de croissance élevée',
          'Marge de ${marge.toStringAsFixed(1)} % : risque de surdimensionnement et de surcoût.',
          suggestion: 'Conseillé : 10 à 25 %.'));
    }

    if (sim == null || sim <= 0 || sim > 1) {
      l.add(_bloq('Facteur de simultanéité invalide',
          'Le facteur doit être compris entre 0 et 1 (1 = tout allumé en même temps).',
          suggestion: 'Saisissez une valeur entre 0,5 et 1.'));
    } else if (sim < 0.5) {
      l.add(_warn('Simultanéité très faible',
          'Avec un facteur de ${sim.toStringAsFixed(2)}, l\'onduleur risque d\'être sous-dimensionné si plusieurs appareils fonctionnent ensemble.',
          suggestion: 'Conseillé : 0,5 à 0,9.'));
    }

    if (l.isEmpty) {
      l.add(_ok('Paramètres de charge cohérents',
          'Marge ${marge!.toStringAsFixed(1)} % • simultanéité ${sim!.toStringAsFixed(2)}.'));
    }
    return l;
  }

  // ============================================================
  // ✅ CONTRÔLES — SITE ET PARAMÈTRES SOLAIRES
  // ============================================================
  List<_AlerteComposant> _alertesSite() {
    final l = <_AlerteComposant>[];
    final pshD = _lireNombre(_pshDefavorableController);
    final pshM = _lireNombre(_pshMoyenController);
    final tMax = _lireNombre(_tempMaxController);
    final tMin = _lireNombre(_tempMinController);
    final pr = _lireNombre(_performanceRatioController);
    final aut = _lireNombre(_autonomieController);

    if (pshD == null || pshD <= 0) {
      l.add(_bloq('PSH défavorable invalide',
          'Le PSH défavorable doit être supérieur à 0 (h/j).',
          suggestion:
              'Cliquez sur « Actualiser les données météo (API) » ou saisissez la valeur.'));
    } else if (pshM != null && pshD > pshM) {
      l.add(_warn('PSH incohérent',
          'Le PSH défavorable (${pshD.toStringAsFixed(2)}) est supérieur au PSH moyen (${pshM.toStringAsFixed(2)}).',
          suggestion: 'Le mois défavorable doit être inférieur à la moyenne.'));
    } else if (pshD > 7) {
      l.add(_warn('PSH très élevé',
          'Un PSH de ${pshD.toStringAsFixed(2)} h/j est peu réaliste.',
          suggestion: 'Vérifiez la valeur (la RDC se situe entre 3,5 et 6).'));
    }
    if (pshM == null || pshM <= 0) {
      l.add(_bloq(
          'PSH moyen invalide', 'Le PSH moyen doit être supérieur à 0 (h/j).'));
    }

    if (tMax == null || tMin == null || tMax <= tMin) {
      l.add(_bloq('Températures incohérentes',
          'La température max doit être supérieure à la température min.',
          suggestion:
              'Les températures servent à calculer Voc à froid et Vmp à chaud.'));
    }

    if (pr == null || pr <= 0 || pr > 1) {
      l.add(_bloq(
          'Performance Ratio invalide', 'Le PR doit être compris entre 0 et 1.',
          suggestion: 'Valeur usuelle : 0,62 à 0,72.'));
    } else if (pr < 0.62 || pr > 0.72) {
      l.add(_warn('Performance Ratio hors plage usuelle',
          'PR = ${pr.toStringAsFixed(2)} (plage du guide : 0,62 – 0,72).',
          suggestion:
              'Un PR trop optimiste sous-dimensionne le champ PV ; trop bas, il le surdimensionne.'));
    }

    if (aut == null || aut <= 0) {
      l.add(_bloq('Autonomie invalide',
          'Le nombre de jours d\'autonomie doit être supérieur à 0.',
          suggestion: 'Exemple : 1,00 j.'));
    }

    if (l.isEmpty) {
      l.add(_ok('Site et paramètres solaires cohérents',
          'PSH défavorable ${pshD!.toStringAsFixed(2)} h/j • PR ${pr!.toStringAsFixed(2)} • T ${tMin!.toStringAsFixed(0)} à ${tMax!.toStringAsFixed(0)} °C.'));
    }
    return l;
  }

  // ============================================================
  // ✅ CONTRÔLES — TECHNOLOGIE DE BATTERIE
  // ============================================================
  List<_AlerteComposant> _alertesTechnologie() {
    final p = _paramsTechno();
    return [
      _ok('Technologie ${_selectedTechno} modélisée',
          'DoD ${(p['dod']! * 100).toStringAsFixed(0)} % • rendement ${(p['rend']! * 100).toStringAsFixed(0)} % • charge max ${p['cCharge']!.toStringAsFixed(2)} C.',
          image: 'batterie.jpg')
    ];
  }

  // ============================================================
  // ✅ CONTRÔLES — TYPE DE SYSTÈME / SECOURS / AUTONOMIE
  // ============================================================
  List<_AlerteComposant> _alertesSecours() {
    final l = <_AlerteComposant>[];
    final aut = _lireNombre(_autonomieController) ?? 1.0;
    final lith = _batterie.autonomieCourte;
    final technoTxt = _batterie.famille;
    final critique = _selectedChargeCritique == 'Oui';

    if (_selectedTypeSysteme == 'Autonome') {
      final mini = lith ? 1.0 : 2.0;
      final maxi = lith ? 3.0 : 4.0;
      if (aut < mini) {
        l.add(_warn('Autonomie insuffisante (système autonome)',
            'Sans aucun secours, ${aut.toStringAsFixed(2)} j d\'autonomie est trop court pour une batterie $technoTxt : une période nuageuse suffit à couper l\'installation.',
            suggestion:
                'Augmentez à ${lith ? '1–2 jours' : '2–3 jours'} dans l\'onglet Site.'));
      } else if (aut > maxi) {
        l.add(_warn('Autonomie très élevée',
            '${aut.toStringAsFixed(2)} j d\'autonomie : la batterie sera très volumineuse et coûteuse.',
            suggestion:
                'Un secours (réseau ou groupe) coûte souvent moins cher que ${aut.toStringAsFixed(0)} jours de batterie.'));
      } else {
        l.add(_ok('Système autonome cohérent',
            'Autonomie de ${aut.toStringAsFixed(2)} j adaptée à une batterie $technoTxt (recommandé : ${lith ? '1–2 jours' : '2–3 jours'}).'));
      }
      if (critique && aut < 2) {
        l.add(_warn('Charges critiques sans secours',
            'Vous avez indiqué des charges critiques mais l\'autonomie est de ${aut.toStringAsFixed(2)} j sans aucune source de secours.',
            suggestion:
                'Prévoyez au moins 2 jours d\'autonomie ou passez en système hybride avec un secours.'));
      }
      return l;
    }

    // ---------- HYBRIDE ----------
    switch (_selectedSecours) {
      case 'Aucun':
        l.add(_warn('Hybride sans source de secours',
            'Vous avez choisi un système hybride mais aucun secours : l\'installation se comporte comme un système autonome et le chargeur de l\'onduleur ne sert à rien.',
            suggestion:
                'Choisissez Réseau, Groupe ou Réseau + groupe, ou repassez en « Autonome ».'));
        final mini = lith ? 1.0 : 2.0;
        if (aut < mini) {
          l.add(_warn('Autonomie insuffisante (aucun secours)',
              'Sans secours, ${aut.toStringAsFixed(2)} j est trop court pour une batterie $technoTxt.',
              suggestion:
                  'Augmentez à ${lith ? '1–2 jours' : '2–3 jours'} ou ajoutez un secours.'));
        }
        if (critique && aut < 2) {
          l.add(_warn('Charges critiques sans secours',
              'Des charges critiques sont déclarées mais aucun secours n\'est prévu.',
              suggestion:
                  'Ajoutez un réseau ou un groupe, ou 2 jours d\'autonomie.'));
        }
        break;
      case 'Réseau':
      case 'Réseau + groupe':
        if (aut < 0.25) {
          l.add(_warn('Autonomie trop courte pour les coupures réseau',
              '${aut.toStringAsFixed(2)} j (≈ ${(aut * 24).toStringAsFixed(0)} h) : la batterie ne couvrira pas une coupure de durée normale.',
              suggestion:
                  'Prévoyez au moins 0,5 j (12 h) pour couvrir les coupures du réseau.'));
        } else if (aut > 1.5) {
          l.add(_warn('Autonomie élevée pour un hybride avec réseau',
              '${aut.toStringAsFixed(2)} j : le réseau recharge la batterie, un tel stockage est probablement surdimensionné.',
              suggestion:
                  'Pour un hybride avec réseau, 0,5 à 1 jour suffit généralement.'));
        } else {
          l.add(_ok('Hybride avec ${_selectedSecours.toLowerCase()} cohérent',
              'Autonomie de ${aut.toStringAsFixed(2)} j adaptée à un secours par ${_selectedSecours.toLowerCase()}.'));
        }
        if (critique && _selectedSecours == 'Réseau' && aut < 0.5) {
          l.add(_warn('Charges critiques et réseau seul',
              'Réseau seul comme secours avec une autonomie de ${aut.toStringAsFixed(2)} j : en cas de coupure prolongée, les charges critiques s\'arrêteront.',
              suggestion:
                  'Augmentez l\'autonomie à 0,5–1 j ou ajoutez un groupe (Réseau + groupe).'));
        }
        break;
      case 'Groupe':
        if (aut < 0.5) {
          l.add(_warn('Autonomie trop courte avec groupe',
              '${aut.toStringAsFixed(2)} j : le groupe démarre souvent et s\'use prématurément.',
              suggestion: 'Prévoyez au moins 0,5 à 1 j d\'autonomie.'));
        } else if (aut > 1.5) {
          l.add(_warn('Autonomie élevée pour un hybride avec groupe',
              '${aut.toStringAsFixed(2)} j : le groupe peut recharger la batterie, ce stockage est probablement surdimensionné.',
              suggestion: '0,5 à 1 jour suffit généralement.'));
        } else {
          l.add(_ok('Hybride avec groupe cohérent',
              'Autonomie de ${aut.toStringAsFixed(2)} j adaptée à un secours par groupe.'));
        }
        break;
    }
    return l;
  }

  // ============================================================
  // ✅ CONTRÔLES — RACCORDEMENT RÉSEAU / GROUPE ÉLECTROGÈNE
  // ============================================================
  List<_AlerteComposant> _alertesReseauGroupe() {
    if (!_hybrideAvecChargeur) return [];
    final l = <_AlerteComposant>[];
    final b = _bilanCharges();
    final est = _estimerBatterie();

    if (b.vide || est == null) {
      final partieGroupe = _secoursGroupe ? ' et la puissance du groupe' : '';
      l.add(_warn('Secours : dimensionnement impossible',
          'Aucune charge exploitable : impossible de vérifier le chargeur$partieGroupe.',
          suggestion:
              'Renseignez la page Charges (puissance, quantité, heures) puis revenez ici.',
          image: 'onduleur.jpg'));
      return l;
    }

    final bus = _busEffectif;
    final coef = _batterie.cChargeur;
    final iMin = coef * est.capaciteInstalleeAh;

    if (_secoursReseau) {
      l.add(_ok('Secours réseau : exigences',
          'Capacité batterie ≈ ${est.capaciteInstalleeAh.toStringAsFixed(0)} Ah → l\'onduleur-chargeur doit fournir ≥ ${iMin.toStringAsFixed(0)} A (${coef.toStringAsFixed(2)} C).\nPrévoir un relais de transfert/découplage, un disjoncteur AC et un différentiel 30 mA.',
          image: 'onduleur.jpg'));
    }

    if (_secoursGroupe) {
      final g = GroupeCalculator.calculer(
        typeSysteme: 'Hybride',
        secours: _selectedSecours,
        puissanceSimultaneeW: b.puissanceSimultanee,
        surchargeDemarrageW: b.puissanceOnduleur,
        tensionBus: bus,
        capaciteBatterieAh: est.capaciteInstalleeAh,
        technoBatterie: _selectedTechno,
      );
      if (g.applicable) {
        if (g.puissanceMinimaleGen > 20) {
          l.add(_warn('Groupe électrogène très puissant',
              'Il faut ≥ ${g.puissanceMinimaleGen.toStringAsFixed(1)} kW (conseillé ${g.puissanceConseilleeGen.toStringAsFixed(1)} kW) : coût et consommation de carburant élevés.',
              suggestion:
                  'Réduisez la puissance simultanée ou le pic de démarrage (démarreur progressif), ou limitez le courant de charge.',
              image: 'onduleur.jpg'));
        } else {
          l.add(_ok('Groupe électrogène dimensionné',
              'Charge batterie par le groupe ≈ ${g.courantChargeBatterie.toStringAsFixed(0)} A (${g.puissanceChargeBatterie.toStringAsFixed(2)} kW).\nPuissance minimale ≥ ${g.puissanceMinimaleGen.toStringAsFixed(2)} kW • conseillée ≈ ${g.puissanceConseilleeGen.toStringAsFixed(2)} kW (charge ≥ ${g.chargeMinimaleConseillee.toStringAsFixed(0)} %).',
              image: 'onduleur.jpg'));
        }
      }
    }
    return l;
  }

  // ============================================================
  // ✅ CONTRÔLES — PANNEAU PV
  // ============================================================
  List<_AlerteComposant> _alertesModule() {
    if (_selectedModulePv == 'Auto') return [];
    final d = _moduleSelectionneDetails;
    if (d == null) return [];
    final manquants = <String>[];
    if (_valNum(d, 'puissance') <= 0) manquants.add('puissance');
    if (_valNum(d, 'voc') <= 0) manquants.add('Voc');
    if (_valNum(d, 'vmp') <= 0) manquants.add('Vmp');
    if (_valNum(d, 'isc') <= 0) manquants.add('Isc');
    if (manquants.isNotEmpty) {
      return [
        _bloq('Panneau : caractéristiques incomplètes',
            'Il manque dans le catalogue pour « $_selectedModulePv » : ${manquants.join(', ')}.',
            suggestion:
                'Complétez ces champs dans l\'onglet Catalogue puis « Rafraîchir le catalogue ».',
            image: 'panneau.jpg')
      ];
    }
    return [];
  }

  // ============================================================
  // ✅ CONTRÔLES — BATTERIE
  // ============================================================
  List<_AlerteComposant> _analyserBatterie() {
    if (_selectedBatterie == 'Auto') return [];
    final d = _batterieSelectionneeDetails;
    if (d == null) return [];

    final tBat = _valNum(d, 'tension');
    final cBat = _valNum(d, 'capacite');
    final bus = _busEffectif;

    if (tBat <= 0 || cBat <= 0) {
      return [
        _bloq('Batterie : caractéristiques incomplètes',
            'La tension ou la capacité de « $_selectedBatterie » n\'est pas renseignée dans le catalogue.',
            suggestion:
                'Complétez ces champs dans l\'onglet Catalogue puis « Rafraîchir le catalogue ».',
            image: 'batterie.jpg')
      ];
    }

    if (tBat > bus * 1.2) {
      return [
        _bloq('Batterie incompatible avec le bus',
            'La batterie sélectionnée est en ${tBat.toStringAsFixed(1)} V alors que le bus est en ${bus.toStringAsFixed(0)} V.',
            suggestion:
                'Choisissez une batterie de tension inférieure ou égale au bus, ou augmentez la tension du bus.',
            image: 'batterie.jpg')
      ];
    }

    final l = <_AlerteComposant>[];
    final nSerie = (bus / tBat).ceil() < 1 ? 1 : (bus / tBat).ceil();
    final tReelle = nSerie * tBat;
    final ecart = (tReelle - bus).abs() / bus;

    if (ecart > 0.10) {
      l.add(_warn('Tension du parc batterie ≠ bus',
          '$nSerie × ${tBat.toStringAsFixed(1)} V = ${tReelle.toStringAsFixed(1)} V, soit ${(ecart * 100).toStringAsFixed(0)} % d\'écart avec le bus de ${bus.toStringAsFixed(0)} V.',
          suggestion:
              'Choisissez une batterie dont la tension est un diviseur du bus (12 / 24 / 48 V).',
          image: 'batterie.jpg'));
    } else if (nSerie > 1) {
      l.add(_ok('Batteries en série',
          'Il faudra $nSerie batteries de ${tBat.toStringAsFixed(1)} V en série pour obtenir ≈ ${tReelle.toStringAsFixed(1)} V (bus ${bus.toStringAsFixed(0)} V).',
          image: 'batterie.jpg'));
    }

    final est = _estimerBatterie();
    final b = _bilanCharges();
    if (est != null) {
      if (_batterie.estPlomb && est.branches > 4) {
        l.add(_warn('Trop de branches plomb en parallèle',
            '${est.branches} branches en parallèle : au-delà de 4, les déséquilibres de courant usent prématurément le parc.',
            suggestion:
                'Choisissez une batterie de plus grande capacité ou passez à une technologie Lithium.',
            image: 'batterie.jpg'));
      }

      final pvWc = _estimerPuissancePvNecessaire();
      if (pvWc > 0 && est.capaciteInstalleeAh > 0) {
        final iCharge =
            _estimerPvChargeWc(est.tensionReelle) / est.tensionReelle;
        final regime = iCharge / est.capaciteInstalleeAh;
        if (regime > est.coefChargeMax) {
          l.add(_warn('Régime de charge PV trop élevé',
              'Courant PV ≈ ${iCharge.toStringAsFixed(0)} A pour ${est.capaciteInstalleeAh.toStringAsFixed(0)} Ah = ${regime.toStringAsFixed(2)} C (max admis ${est.coefChargeMax.toStringAsFixed(2)} C).',
              suggestion:
                  'Prenez des batteries de plus grande capacité (plus de branches en parallèle).',
              image: 'batterie.jpg'));
        }
      }
      if (!b.vide && est.capaciteInstalleeAh > 0) {
        final iDech = b.puissanceOnduleur / est.tensionReelle;
        final regimeD = iDech / est.capaciteInstalleeAh;
        if (regimeD > est.coefDechargeMax) {
          l.add(_warn('Régime de décharge trop élevé',
              'L\'onduleur peut tirer ≈ ${iDech.toStringAsFixed(0)} A = ${regimeD.toStringAsFixed(2)} C (max admis ${est.coefDechargeMax.toStringAsFixed(2)} C).',
              suggestion:
                  'Augmentez la capacité installée ou réduisez la puissance / le pic de démarrage des charges.',
              image: 'batterie.jpg'));
        }
      }
    }

    if (l.isEmpty) {
      l.add(_ok('Batterie compatible',
          '« $_selectedBatterie » (${tBat.toStringAsFixed(1)} V • ${cBat.toStringAsFixed(0)} Ah) est compatible avec le bus de ${bus.toStringAsFixed(0)} V.',
          image: 'batterie.jpg'));
    }
    return l;
  }

  // ============================================================
  // ✅ CONTRÔLES — ONDULEUR-CHARGEUR (autonome + hybride)
  // ============================================================
  List<_AlerteComposant> _alertesOnduleur() {
    if (_selectedOnduleur == 'Auto') return [];
    final d = _onduleurSelectionneDetails;
    if (d == null) return [];

    final nom = _selectedOnduleur;
    final pUnit = _valNum(d, 'puissance');
    final tOnd = _valNum(d, 'tension');
    final chg = _valNum(d, 'courantChargeur');
    final rend = _valNum(d, 'rendement') > 0 ? _valNum(d, 'rendement') : 0.88;
    final bus = _busEffectif;

    if (pUnit <= 0) {
      return [
        _bloq('Onduleur : caractéristiques incomplètes',
            'La puissance de « $nom » n\'est pas renseignée dans le catalogue.',
            suggestion:
                'Complétez ce champ dans l\'onglet Catalogue puis « Rafraîchir le catalogue ».',
            image: 'onduleur.jpg')
      ];
    }

    if (tOnd > 0 && tOnd != bus) {
      return [
        _bloq('Onduleur incompatible (tension)',
            'L\'onduleur sélectionné est en ${tOnd.toStringAsFixed(0)} V, mais votre bus est en ${bus.toStringAsFixed(0)} V.\n\nRisque : l\'onduleur ne fonctionnera pas et pourrait être endommagé.',
            suggestion:
                'L\'onduleur doit toujours être adapté à la tension du bus. Choisissez un onduleur en ${bus.toStringAsFixed(0)} V ou changez la tension du bus.',
            image: 'onduleur.jpg')
      ];
    }

    final l = <_AlerteComposant>[];

    if (_hybrideAvecChargeur && chg <= 0) {
      final source = (_secoursReseau && _secoursGroupe)
          ? 'le réseau ou le groupe'
          : (_secoursReseau ? 'le réseau' : 'le groupe');
      l.add(_bloq('Onduleur sans chargeur',
          '« $nom » n\'a pas de courant de chargeur renseigné : impossible de recharger la batterie depuis $source.',
          suggestion:
              'Choisissez un onduleur-chargeur (courant de chargeur > 0 A) ou complétez ce champ dans le catalogue.',
          image: 'onduleur.jpg'));
    }

    final cst = CalcConstants.fromHive(_box);
    final b = _bilanCharges();
    int nOnd = 1;

    if (!b.vide) {
      // Même règle que la page Résultats :
      //  - continu = P simultanée × 1,10
      //  - la pointe (P simultanée + surcharge) est couverte par la
      //    surcharge de l'onduleur (surchargeMax)
      final double pContinue = b.puissanceSimultanee * 1.10;
      final double pPic = b.puissanceOnduleur;
      double surch = _valNum(d, 'surchargeMax');
      if (surch <= 0) surch = 2.0;
      if (surch < 1.0) surch = 1.0;

      final int nbContinu = (pContinue / pUnit).ceil();
      final int nbPointe = (pPic / (pUnit * surch)).ceil();
      nOnd = nbContinu > nbPointe ? nbContinu : nbPointe;
      if (nOnd < 1) nOnd = 1;

      if (nOnd > 1) {
        final double pMini =
            pContinue > pPic / surch ? pContinue : pPic / surch;
        l.add(_warn('Onduleur sous-dimensionné',
            'Vos charges demandent ≈ ${pContinue.toStringAsFixed(0)} W en continu (P simultanée + 10 %) et ${pPic.toStringAsFixed(0)} W en pointe de démarrage : avec « $nom » (${pUnit.toStringAsFixed(0)} W, surcharge ×${surch.toStringAsFixed(1)}), il en faudrait $nOnd en parallèle.',
            suggestion:
                'Choisissez un onduleur d\'au moins ${pMini.toStringAsFixed(0)} W continu, ou réduisez les charges / le facteur de simultanéité.',
            image: 'onduleur.jpg'));
      }
      final iDc = pUnit / (bus * cst.tensionMiniBancRatio * rend);
      if (iDc > 200) {
        l.add(_warn('Courant DC très élevé',
            'À pleine charge l\'onduleur tire ≈ ${iDc.toStringAsFixed(0)} A sous ${bus.toStringAsFixed(0)} V : câbles et fusibles très lourds.',
            suggestion:
                'Passez à une tension de bus plus élevée (24 ou 48 V) pour réduire le courant.',
            image: 'onduleur.jpg'));
      }
    }

    final est = _hybrideAvecChargeur ? _estimerBatterie() : null;
    if (est != null && chg > 0) {
      final coefMin = _batterie.cChargeur;
      final coefMax = _batterie.cChargeurMax;
      final chgTotal = chg * nOnd;
      final mini = coefMin * est.capaciteInstalleeAh;
      final maxi = coefMax * est.capaciteInstalleeAh;
      if (chgTotal < mini) {
        l.add(_warn('Chargeur trop faible pour la batterie',
            'Chargeur : ${chgTotal.toStringAsFixed(0)} A, alors que la batterie (≈ ${est.capaciteInstalleeAh.toStringAsFixed(0)} Ah) demande ≥ ${mini.toStringAsFixed(0)} A (${coefMin.toStringAsFixed(2)} C). Recharge complète ≈ ${(est.capaciteInstalleeAh / chgTotal).toStringAsFixed(0)} h.',
            suggestion:
                'Choisissez un onduleur-chargeur d\'au moins ${mini.toStringAsFixed(0)} A, ou ajoutez un chargeur externe.',
            image: 'onduleur.jpg'));
      } else if (chgTotal > maxi) {
        l.add(_warn('Chargeur trop puissant pour la batterie',
            'Chargeur : ${chgTotal.toStringAsFixed(0)} A pour ≈ ${est.capaciteInstalleeAh.toStringAsFixed(0)} Ah, au-delà de ${coefMax.toStringAsFixed(1)} C (${maxi.toStringAsFixed(0)} A) : risque d\'échauffement et d\'usure prématurée.',
            suggestion:
                'Limitez le courant de charge dans l\'onduleur ou augmentez la capacité de la batterie.',
            image: 'onduleur.jpg'));
      }
    }

    if (l.isEmpty) {
      final chargeurTxt = (_hybrideAvecChargeur && chg > 0)
          ? ' • chargeur ${(chg * nOnd).toStringAsFixed(0)} A'
          : '';
      l.add(_ok('Onduleur compatible',
          '$nOnd × « $nom » (${pUnit.toStringAsFixed(0)} W, ${bus.toStringAsFixed(0)} V$chargeurTxt) convient pour vos charges.',
          image: 'onduleur.jpg'));
    }
    return l;
  }

  // ============================================================
  // ✅ CONTRÔLES — RÉGULATEUR MPPT
  // ============================================================
  List<_AlerteComposant> _alertesRegulateur() {
    final a = _analyserRegulateur();
    return a == null ? [] : [a];
  }

  // ============================================================
  // ✅ CONTRÔLES — TENSION DU BUS
  // ============================================================
  List<_AlerteComposant> _alertesBus() {
    final b = _bilanCharges();
    if (b.vide) return [];
    final p = b.puissanceInstallee;
    final bus = _busEffectif;
    final recommande = p < 1000 ? 12.0 : (p < 3000 ? 24.0 : 48.0);
    final l = <_AlerteComposant>[];

    if (_selectedTensionBus == 'Auto') {
      l.add(_ok('Bus en mode Auto',
          'Pour ${p.toStringAsFixed(0)} W installés, le bus retenu est ${recommande.toStringAsFixed(0)} V.'));
    } else if (bus < recommande) {
      l.add(_warn('Tension de bus trop basse',
          'Pour ${p.toStringAsFixed(0)} W installés, un bus de ${bus.toStringAsFixed(0)} V implique des courants importants (≈ ${(p / bus).toStringAsFixed(0)} A).',
          suggestion:
              'Passez à ${recommande.toStringAsFixed(0)} V (règle du guide : < 1 kW → 12 V, < 3 kW → 24 V, sinon 48 V).',
          image: 'batterie.jpg'));
    } else if (bus > recommande) {
      l.add(_ok('Tension de bus supérieure au minimum conseillé',
          'Bus ${bus.toStringAsFixed(0)} V pour ${p.toStringAsFixed(0)} W installés.',
          suggestion:
              'Un bus de ${recommande.toStringAsFixed(0)} V suffirait ; ${bus.toStringAsFixed(0)} V reste valable mais demande plus de batteries en série.'));
    } else {
      l.add(_ok('Tension de bus adaptée',
          'Bus ${bus.toStringAsFixed(0)} V cohérent avec ${p.toStringAsFixed(0)} W installés.'));
    }

    final pv = _estimerPvDcWc();
    if (pv > 30000 && bus <= 48) {
      l.add(_warn('Architecture inadaptée pour cette puissance',
          'Avec ≈ ${pv.toStringAsFixed(0)} Wc, un bus de ${bus.toStringAsFixed(0)} V implique des milliers d\'ampères.',
          suggestion: _couplageAcActif
              ? 'Augmentez la part du champ sur l\'onduleur de champ (ou ajoutez-en un).'
              : 'Au-delà de 30 kWc en DC, passez en « Couplage AC » ou utilisez un bus DC plus élevé.'));
    }
    return l;
  }

  // ============================================================
  // ✅ CONTRÔLES — CÂBLES
  // ============================================================
  List<_AlerteComposant> _alertesCables() {
    final l = <_AlerteComposant>[];
    final lp = _lireNombre(_longueurPvController);
    final lb = _lireNombre(_longueurBatterieController);
    final la = _lireNombre(_longueurAcController);

    if (lp == null || lp <= 0) {
      l.add(_bloq('Longueur string PV invalide',
          'La longueur PV → régulateur doit être supérieure à 0 m.'));
    } else if (lp > 30) {
      l.add(_warn('Câble PV très long',
          '${lp.toStringAsFixed(0)} m : la chute de tension (limite 1,5 %) imposera une section importante.',
          suggestion:
              'Rapprochez le régulateur du champ PV ou augmentez la tension du string.'));
    }
    if (lb == null || lb <= 0) {
      l.add(_bloq('Longueur batterie ↔ onduleur invalide',
          'La longueur batterie ↔ onduleur doit être supérieure à 0 m.'));
    } else if (lb > 3) {
      l.add(_warn('Câble batterie trop long',
          '${lb.toStringAsFixed(1)} m : à fort courant DC, la chute de tension devient vite excessive.',
          suggestion:
              'Gardez la batterie au plus près de l\'onduleur (≤ 2 m).'));
    }
    if (la == null || la <= 0) {
      l.add(_bloq('Longueur AC invalide',
          'La longueur AC onduleur → tableau doit être supérieure à 0 m.'));
    } else if (la > 30) {
      l.add(_warn('Câble AC très long',
          '${la.toStringAsFixed(0)} m : chute de tension AC à surveiller (limite 2 %).',
          suggestion: 'Rapprochez l\'onduleur du tableau électrique.'));
    }

    if (l.isEmpty) {
      l.add(_ok('Longueurs de câbles cohérentes',
          'PV ${lp!.toStringAsFixed(1)} m • batterie ${lb!.toStringAsFixed(1)} m • AC ${la!.toStringAsFixed(1)} m.'));
    }
    return l;
  }

  // ============================================================
  // ✅ CONTRÔLES — COMPOSANTS INTROUVABLES DANS LE CATALOGUE
  // ============================================================
  List<_AlerteComposant> _alertesIntegrite() {
    final l = <_AlerteComposant>[];
    if (_selectedArchitecture == 'Couplage AC' && _champChoisi == null) {
      l.add(_bloq('Onduleur de champ non choisi',
          'En couplage AC, choisissez un onduleur réseau du catalogue.',
          suggestion:
              'Onglet Projet : « Nouvel onduleur » si la liste est vide.',
          image: 'onduleur.jpg'));
    }
    if (_selectedModulePv != 'Auto' && _moduleSelectionneDetails == null) {
      l.add(_bloq('Panneau introuvable',
          'Le panneau "$_selectedModulePv" n\'existe plus dans le catalogue ou est incomplet.',
          suggestion:
              'Vérifiez que le panneau est bien dans le catalogue et que ses caractéristiques (Voc, Vmp, Isc) sont renseignées.',
          image: 'panneau.jpg'));
    }
    if (_selectedBatterie != 'Auto' && _batterieSelectionneeDetails == null) {
      l.add(_bloq('Batterie introuvable',
          'La batterie "$_selectedBatterie" n\'existe plus dans le catalogue ou est incomplète.',
          suggestion:
              'Vérifiez que la batterie est bien dans le catalogue et que sa capacité/tension sont renseignées.',
          image: 'batterie.jpg'));
    }
    if (_selectedOnduleur != 'Auto' && _onduleurSelectionneDetails == null) {
      l.add(_bloq('Onduleur introuvable',
          'L\'onduleur "$_selectedOnduleur" n\'existe plus dans le catalogue.',
          suggestion: 'Sélectionnez un autre onduleur ou choisissez « Auto ».',
          image: 'onduleur.jpg'));
    }
    if (_selectedRegulateur != 'Auto' &&
        _regulateurSelectionneDetails == null) {
      l.add(_bloq('Régulateur introuvable',
          'Le régulateur "$_selectedRegulateur" n\'existe plus dans le catalogue.',
          suggestion:
              'Sélectionnez un autre régulateur ou choisissez « Auto ».'));
    }
    return l;
  }

  // ============================================================
  // ✅ CONTRÔLES — CHARGES SAISIES
  // ============================================================
  List<_AlerteComposant> _alertesCharges() {
    if (_bilanCharges().vide) {
      return [
        _warn('Aucune charge saisie',
            'Sans charges, les contrôles de puissance, de batterie et de groupe sont limités, et la page Résultats ne pourra pas calculer.',
            suggestion:
                'Renseignez la page Charges (puissance, quantité, heures jour/nuit).')
      ];
    }
    return [];
  }

  /// Regroupe tous les contrôles (autonome ET hybride).
  List<_AlerteComposant> _collecterAlertes() {
    return [
      ..._alertesIntegrite(),
      ..._alertesCharges(),
      ..._alertesParametresProjet(),
      ..._alertesSite(),
      ..._alertesTechnologie(),
      ..._alertesSecours(),
      ..._alertesReseauGroupe(),
      ..._alertesModule(),
      ..._analyserBatterie(),
      ..._alertesOnduleur(),
      ..._alertesRegulateur(),
      ..._alertesBus(),
      ..._alertesCables(),
    ];
  }

  // ============================================================
  // ✅ AFFICHAGE : liste d'alertes, bilan global, dialogues
  // ============================================================
  Widget _buildAlertesInline(List<_AlerteComposant> liste) {
    if (liste.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: liste.map((a) => _buildAlerteInline(a)).toList(),
    );
  }

  Widget _buildPanneauBilan() {
    final alertes = _collecterAlertes();
    final bloquantes =
        alertes.where((a) => a.niveau == _Niveau.bloquant).toList();
    final avertissements =
        alertes.where((a) => a.niveau == _Niveau.avertissement).toList();
    final nbOk = alertes.where((a) => a.niveau == _Niveau.ok).length;

    final MaterialColor c = bloquantes.isNotEmpty
        ? Colors.red
        : (avertissements.isNotEmpty ? Colors.orange : Colors.green);
    final IconData icone = bloquantes.isNotEmpty
        ? Icons.error_outline
        : (avertissements.isNotEmpty
            ? Icons.warning_amber_rounded
            : Icons.verified_outlined);
    final String titre = bloquantes.isNotEmpty
        ? '${bloquantes.length} point(s) bloquant(s) à corriger avant le calcul'
        : (avertissements.isNotEmpty
            ? '${avertissements.length} avertissement(s) — vous pourrez continuer après confirmation'
            : 'Dimensionnement cohérent — prêt pour le calcul');
    final String contexte = _selectedTypeSysteme == 'Hybride'
        ? 'Système hybride • secours : $_selectedSecours'
        : 'Système autonome (sans secours)';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: c.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: c.shade300, width: 1.5)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icone, color: c.shade700, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Contrôle de cohérence : $titre',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: c.shade900)),
                    const SizedBox(height: 2),
                    Text('$contexte • $nbOk contrôle(s) validé(s)',
                        style: TextStyle(fontSize: 12, color: c.shade800)),
                  ],
                ),
              ),
            ],
          ),
          if (bloquantes.isNotEmpty || avertissements.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...[...bloquantes, ...avertissements].map((a) {
              final bloq = a.niveau == _Niveau.bloquant;
              final MaterialColor ca = bloq ? Colors.red : Colors.orange;
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                        bloq
                            ? Icons.error_outline
                            : Icons.warning_amber_rounded,
                        size: 16,
                        color: ca.shade700),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('${a.titre} — ${a.message.split('\n').first}',
                          style: TextStyle(fontSize: 12, color: ca.shade900)),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildLigneAlerteDialogue(_AlerteComposant a, MaterialColor c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Image.asset(
              'assets/images/${a.image}',
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 48,
                height: 48,
                color: Colors.grey.shade200,
                child: const Icon(Icons.broken_image, color: Colors.grey),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.titre,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: c.shade900)),
                const SizedBox(height: 4),
                Text(a.message,
                    style: const TextStyle(fontSize: 13, height: 1.35)),
                if (a.suggestion.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text('→ ${a.suggestion}',
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: c.shade900)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Affiche la liste des alertes. Retourne true si l'utilisateur choisit
  /// de continuer (uniquement possible pour de simples avertissements).
  Future<bool> _afficherDialogueBilan(List<_AlerteComposant> liste,
      {required bool bloquant}) async {
    final MaterialColor c = bloquant ? Colors.red : Colors.orange;
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Row(children: [
          Icon(bloquant ? Icons.error_outline : Icons.warning_amber_rounded,
              color: c.shade700, size: 28),
          const SizedBox(width: 10),
          Expanded(
              child: Text(
                  bloquant
                      ? 'Corrections nécessaires (${liste.length})'
                      : 'Points d\'attention (${liste.length})',
                  style: TextStyle(color: c.shade900))),
        ]),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    bloquant
                        ? 'Le calcul est bloqué tant que ces points ne sont pas corrigés :'
                        : 'Ces points peuvent fausser le dimensionnement. Vous pouvez les corriger ou continuer :',
                    style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 12),
                ...liste.map((a) => _buildLigneAlerteDialogue(a, c)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(bloquant ? 'Compris' : 'Modifier mon choix')),
          if (!bloquant)
            TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Continuer quand même')),
        ],
      ),
    );
    return r ?? false;
  }

  /// Encadré d'alerte affiché directement sous la liste du composant.
  Widget _buildAlerteInline(_AlerteComposant? a) {
    if (a == null) return const SizedBox.shrink();
    final MaterialColor c = a.niveau == _Niveau.ok
        ? Colors.green
        : (a.niveau == _Niveau.bloquant ? Colors.red : Colors.orange);
    final IconData icone = a.niveau == _Niveau.ok
        ? Icons.check_circle_outline
        : (a.niveau == _Niveau.bloquant
            ? Icons.error_outline
            : Icons.warning_amber_rounded);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: c.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: c.shade200)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icone, color: c.shade700),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.titre,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: c.shade900)),
                  const SizedBox(height: 4),
                  Text(a.message,
                      style: TextStyle(fontSize: 12, color: c.shade900)),
                  if (a.suggestion.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('→ ${a.suggestion}',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.shade900)),
                  ],
                  if (a.niveau == _Niveau.bloquant) ...[
                    const SizedBox(height: 4),
                    Text(
                        'Le calcul sera bloqué tant que ce point n\'est pas corrigé.',
                        style: TextStyle(
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                            color: c.shade800)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sauvegarderEtCalculer() async {
    // ✅ 1. VÉRIFICATION DE LA VILLE
    if (_selectedVille == null || _selectedVille!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Veuillez sélectionner une ville.'),
          backgroundColor: Colors.red));
      return;
    }

    // ✅ 2. CONTRÔLES DE COHÉRENCE COMPLETS (autonome + hybride)
    final alertes = _collecterAlertes();
    final bloquantes =
        alertes.where((a) => a.niveau == _Niveau.bloquant).toList();
    final avertissements =
        alertes.where((a) => a.niveau == _Niveau.avertissement).toList();

    // 2a. Points bloquants : le calcul est stoppé
    if (bloquantes.isNotEmpty) {
      await _afficherDialogueBilan(bloquantes, bloquant: true);
      return;
    }

    // 2b. Avertissements : l'utilisateur choisit de corriger ou de continuer
    bool avecReserves = false;
    if (avertissements.isNotEmpty) {
      final continuer =
          await _afficherDialogueBilan(avertissements, bloquant: false);
      if (!continuer || !mounted) return;
      avecReserves = true;
    }
    if (!mounted) return;

    // ============================================================
    // SI ON ARRIVE ICI, TOUTES LES VÉRIFICATIONS SONT PASSÉES.
    // ON PEUT ENREGISTRER ET AFFICHER LE MESSAGE DE SUCCÈS.
    // ============================================================

    if (_selectedTypeSysteme == 'Autonome') _selectedSecours = 'Aucun';

    final partAcSaisie =
        double.tryParse(_partAcController.text.trim().replaceAll(',', '.'));

    _box.put('parametres', {
      'architecture': _selectedArchitecture,
      'partAcPct': partAcSaisie?.clamp(0.0, 100.0), // null = Auto
      'champ': _champChoisi ?? _ancienChamp,
      'nomProjet': _nomProjetController.text,
      'clientNom': _clientNomController.text.trim(),
      'clientContact': _clientContactController.text.trim(),
      'installateurNom': _installateurNomController.text.trim(),
      'installateurContact': _installateurContactController.text.trim(),
      'marge': double.tryParse(_margeController.text) ?? 0.0,
      'simultaneite':
          double.tryParse(_facteurSimultaneiteController.text) ?? 1.0,
      'performanceRatio':
          double.tryParse(_performanceRatioController.text) ?? 0.65,
      'autonomie': double.tryParse(_autonomieController.text) ?? 1.0,
      'tensionBus': _busEffectif,
      'tensionBusAuto': _selectedTensionBus == 'Auto',
      'typeSysteme': _selectedTypeSysteme,
      'secours': _selectedSecours,
      'chargeCritique': _selectedChargeCritique,
      'technoBatterie': _selectedTechno,
      'implantation': _selectedImplantation,
      'longueurPv': double.tryParse(_longueurPvController.text) ?? 7.0,
      'longueurBatterie':
          double.tryParse(_longueurBatterieController.text) ?? 1.5,
      'longueurAc': double.tryParse(_longueurAcController.text) ?? 1.0,
      'reseauHeures': (double.tryParse(_reseauHeuresController.text) ?? 12.0)
          .clamp(0, 24)
          .round(),
      'reseauDebut': (double.tryParse(_reseauDebutController.text) ?? 18.0)
          .clamp(0, 23)
          .round(),
    });

    final villeTrouvee = VillesService.trouver(_box, _selectedVille!);
    if (villeTrouvee == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Ville "$_selectedVille" introuvable dans Hive.'),
          backgroundColor: Colors.red));
      return;
    }
    final Map<String, dynamic> villeActive =
        Map<String, dynamic>.from(villeTrouvee);
    villeActive['nom'] = _selectedVille;

    // Les valeurs modifiées à la main dans l'onglet Site sont prises en compte
    void surcharge(String cle, TextEditingController c) {
      final v = _lireNombre(c);
      if (v != null) villeActive[cle] = v;
    }

    surcharge('pshDefavorable', _pshDefavorableController);
    surcharge('pshMoyen', _pshMoyenController);
    surcharge('tempMax', _tempMaxController);
    surcharge('tempMin', _tempMinController);
    surcharge('altitude', _altitudeController);
    surcharge('latitude', _latitudeController);
    surcharge('longitude', _longitudeController);
    await _box.put('site_actif', villeActive);

    _box.put('module_choisi', {
      'nom': _selectedModulePv,
      'details': _moduleSelectionneDetails ?? <String, dynamic>{}
    });
    _box.put('batterie_choisie', {
      'nom': _selectedBatterie,
      'details': _batterieSelectionneeDetails ?? <String, dynamic>{}
    });
    _box.put('regulateur_choisi', {
      'nom': _selectedRegulateur,
      'details': _regulateurSelectionneDetails ?? <String, dynamic>{}
    });
    _box.put('onduleur_choisi', {
      'nom': _selectedOnduleur,
      'details': _onduleurSelectionneDetails ?? <String, dynamic>{}
    });

    final nbValides = alertes.where((a) => a.niveau == _Niveau.ok).length;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(avecReserves
            ? 'Données enregistrées avec ${avertissements.length} réserve(s). Allez dans Résultats pour voir le calcul.'
            : '✔ Dimensionnement cohérent ($nbValides contrôle(s) validé(s), '
                '${_selectedTypeSysteme == 'Hybride' ? 'hybride – secours : $_selectedSecours' : 'autonome'}). '
                'Allez dans Résultats pour voir le calcul.'),
        backgroundColor:
            avecReserves ? Colors.orange.shade800 : const Color(0xFF00C853)));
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
    // Fusionne avec la ville existante : province, PSH standard/critique,
    // T° moyenne... sont conservés ou recalculés (aucune colonne vide).
    await VillesService.enregistrer(_box, {
      'nom': site.nom,
      'pshDefavorable': site.pshDefavorable,
      'pshMoyen': site.pshMoyen,
      'province': site.province.trim().isEmpty ? null : site.province,
      'pshStandard': site.pshStandard > 0 ? site.pshStandard : null,
      'pshCritique': site.pshCritique > 0 ? site.pshCritique : null,
      'tempAmbMoy': site.tempAmbMoy > 0 ? site.tempAmbMoy : null,
      'tempMax': site.tempMax,
      'tempMin': site.tempMin,
      'latitude': site.latitude,
      'longitude': site.longitude,
      'altitude': site.altitude,
      'fiabilite': VillesService.cle(site.nom) == 'kindu'
          ? VillesService.fiabiliteGuide
          : VillesService.fiabiliteApi,
    });
    _chargerVillesHive();

    _chargerVillesHive();
    await _enregistrerSiteActif();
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
                Container(
                  width: double.infinity,
                  height: isWide ? 300 : 200,
                  decoration: const BoxDecoration(
                    image: DecorationImage(
                        image: AssetImage('assets/images/header_solar.jpg'),
                        fit: BoxFit.cover),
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
                    padding: EdgeInsets.all(isWide ? 32.0 : 16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Saisie du Projet',
                            style: TextStyle(
                                fontSize: isWide ? 40 : 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                        const SizedBox(height: 8),
                        Text(
                            'Remplissez les détails de votre installation pour un dimensionnement précis.',
                            style: TextStyle(
                                fontSize: isWide ? 18 : 14,
                                color: Colors.white.withOpacity(0.9))),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(isWide ? 24.0 : 10.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4))
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          decoration: const BoxDecoration(
                              border: Border(
                                  bottom: BorderSide(color: Colors.black12))),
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
                        Padding(
                            padding: EdgeInsets.all(isWide ? 24.0 : 12.0),
                            child: _buildActiveTabContent()),
                      ],
                    ),
                  ),
                ),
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

  Widget _buildTabItem(int index, String title, IconData icon) {
    final isSelected = _activeTabIndex == index;
    return InkWell(
      onTap: () => setState(() => _activeTabIndex = index),
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.of(context).size.width < 600 ? 14 : 24,
            vertical: 16),
        decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(
                    color: isSelected
                        ? const Color(0xFF00C853)
                        : Colors.transparent,
                    width: 3))),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: isSelected ? const Color(0xFF00C853) : Colors.grey,
                size: 20),
            const SizedBox(width: 8),
            Text(title,
                style: TextStyle(
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? const Color(0xFF00C853) : Colors.grey,
                    fontSize: 14)),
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

  List<Widget> _buildChampCouplageAc() {
    const gap = SizedBox(height: 12);
    return [
      gap,
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.blue.shade100),
        ),
        child: const Text(
            'Couplage AC : une partie du champ PV passe par un onduleur de '
            'champ (réseau / grid-tie) branché sur le bus AC. L\'onduleur-'
            'chargeur utilise le surplus pour charger les batteries. Le reste '
            'du champ reste en couplage DC (régulateurs MPPT). Les valeurs '
            'de l\'onduleur réseau viennent du catalogue.',
            style: TextStyle(fontSize: 12.5, height: 1.4)),
      ),
      gap,
      _buildTextField(
          'Part du champ sur l\'onduleur de champ (%)', _partAcController,
          suffixText: 'Vide = automatique'),
      gap,
      OnduleurChampSelector(
        box: _box,
        selection: _champChoisi,
        brouillon: _ancienChamp,
        onChanged: (v) => setState(() => _champChoisi = v),
      ),
    ];
  }

  Widget _buildSectionProjet() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTextField('Nom du projet', _nomProjetController),
        const SizedBox(height: 12),
        _buildTextField('Client (nom)', _clientNomController),
        const SizedBox(height: 12),
        _buildTextField(
            'Client (téléphone / adresse)', _clientContactController),
        const SizedBox(height: 12),
        _buildTextField('Installateur (nom)', _installateurNomController),
        const SizedBox(height: 12),
        _buildTextField('Installateur (téléphone / adresse)',
            _installateurContactController),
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
        _buildAlertesInline(_alertesSecours()),
        _buildAlertesInline(_alertesReseauGroupe()),
        const SizedBox(height: 16),
        _buildDropdown(
            'Architecture du champ PV',
            _architectures,
            _selectedArchitecture,
            (val) => setState(() => _selectedArchitecture = val!)),
        if (_selectedArchitecture == 'Couplage AC') ..._buildChampCouplageAc(),
        if (_secoursReseau) ...[
          const SizedBox(height: 16),
          _buildTextField('Heures de réseau disponibles par jour (0 à 24)',
              _reseauHeuresController,
              suffixText: '24 = réseau stable'),
          const SizedBox(height: 16),
          _buildTextField('Heure de début de la plage réseau (0 à 23)',
              _reseauDebutController,
              suffixText: 'ex. 18 = à partir de 18 h'),
        ],
        const SizedBox(height: 16),
        _buildDropdown('Famille de batterie', famillesBatteries.keys.toList(),
            _familleSelectionnee, (val) {
          setState(() {
            _familleSelectionnee = val!;
            _selectedTechno = famillesBatteries[_familleSelectionnee]!.first;
            _chargerComposantsCatalogue();
            _selectedBatterie = 'Auto';
            _batterieSelectionneeDetails = null;
          });
        }),
        const SizedBox(height: 16),
        _buildDropdown('Technologie précise',
            famillesBatteries[_familleSelectionnee]!, _selectedTechno, (val) {
          setState(() {
            _selectedTechno = val!;
            _chargerComposantsCatalogue();
            _selectedBatterie = 'Auto';
            _batterieSelectionneeDetails = null;
          });
        }),
        _buildAlertesInline(_alertesTechnologie()),
        const SizedBox(height: 16),
        _buildTextField('Marge de croissance des besoins (%)', _margeController,
            suffixText: 'Conseillé 10-25 %'),
        const SizedBox(height: 16),
        _buildTextField('Facteur de simultanéité des charges',
            _facteurSimultaneiteController,
            suffixText: '0,5–0,9 ; 1 = tout allumé'),
        _buildAlertesInline(_alertesParametresProjet()),
        const SizedBox(height: 16),
        _buildPanneauBilan(),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00C853),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8))),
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
                child: _buildDropdown(
                    'Site (Ville)', _villesList, _selectedVille, (val) {
              setState(() => _selectedVille = val);
              if (val != null) {
                _chargerDonneesVilleDepuisHive(val);
                _enregistrerSiteActif();
              }
            })),
            const SizedBox(width: 10),
            IconButton(
                onPressed: _ouvrirDialogueNouvelleVille,
                icon: const Icon(Icons.add_circle,
                    color: Color(0xFF1E3A5F), size: 32),
                tooltip: 'Ajouter un nouveau lieu'),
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
                    borderRadius: BorderRadius.circular(8))),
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
        _buildAlertesInline(_alertesSite()),
        const SizedBox(height: 16),
        _buildPanneauBilan(),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00C853),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8))),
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
              _moduleSelectionneDetails = _trouverDansCatalogue(val);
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
              _batterieSelectionneeDetails = _trouverDansCatalogue(val);
            } else {
              _batterieSelectionneeDetails = null;
            }
          });
        }),
        _buildAlertesInline(_analyserBatterie()),
        if (_moduleSelectionneDetails != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200)),
            child: Text(
                'Détails du panneau : Voc ${_moduleSelectionneDetails!['voc'] ?? '-'} V • Vmp ${_moduleSelectionneDetails!['vmp'] ?? '-'} V • Isc ${_moduleSelectionneDetails!['isc'] ?? '-'} A',
                style: TextStyle(
                    fontSize: 12,
                    color: Colors.blue.shade900,
                    fontWeight: FontWeight.w500)),
          ),
        ],
        _buildAlertesInline(_alertesModule()),
        const SizedBox(height: 16),
        _buildDropdown('Onduleur-chargeur', _onduleursList, _selectedOnduleur,
            (val) {
          setState(() {
            _selectedOnduleur = val!;
            if (val != 'Auto') {
              _onduleurSelectionneDetails = _trouverDansCatalogue(val);
            } else {
              _onduleurSelectionneDetails = null;
            }
          });
        }),
        _buildAlertesInline(_alertesOnduleur()),
        const SizedBox(height: 16),
        _buildDropdown('Régulateur MPPT', _regulateursList, _selectedRegulateur,
            (val) {
          setState(() {
            _selectedRegulateur = val!;
            if (val != 'Auto') {
              _regulateurSelectionneDetails = _trouverDansCatalogue(val);
            } else {
              _regulateurSelectionneDetails = null;
            }
          });
        }),
        _buildAlertesInline(_alertesRegulateur()),
        const SizedBox(height: 16),
        _buildDropdown(
            'Tension du bus batterie (V)', _tensionBusList, _selectedTensionBus,
            (val) {
          setState(() {
            _selectedTensionBus = val!;
            _selectedOnduleur = 'Auto';
            _onduleurSelectionneDetails = null;
            _chargerComposantsCatalogue();
          });
        }),
        _buildAlertesInline(_alertesBus()),
        _buildAlertesInline(_alertesReseauGroupe()),
        const SizedBox(height: 16),
        _buildPanneauBilan(),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00C853),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8))),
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
        _buildAlertesInline(_alertesCables()),
        const SizedBox(height: 16),
        if (_selectedTypeSysteme == 'Hybride')
          _buildInfoCard()
        else if (_selectedTypeSysteme == 'Autonome')
          _buildInfoAutonomeCard(),
        const SizedBox(height: 16),
        _buildPanneauBilan(),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00C853),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8))),
            onPressed: _sauvegarderEtCalculer,
            icon: const Icon(Icons.calculate, size: 24),
            label: const Text('Enregistrer & Calculer',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildFooterItem(String imagePath, String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black12)),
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
    final courantMin = _batterie.cChargeur.toString().replaceAll('.', ',');
    final technoText = _batterie.famille;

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
    final autonomieConseillee =
        _batterie.autonomieCourte ? '1–2 jours' : '2–3 jours';
    final technoText = _batterie.famille;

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
