import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/models/load_item.dart';
import '../../core/models/site_data.dart';
import '../../core/calculs/energy_calculator.dart';
import '../../core/calculs/pv_calculator.dart';
import '../../core/calculs/battery_calculator.dart';
import '../../core/calculs/mppt_inverter_calc.dart';
import '../../core/calculs/cable_protection_calc.dart';
import '../../core/calculs/groupe_calculator.dart';
import '../../core/calculs/couplage_ac_calc.dart';
import '../../core/services/pdf_service.dart';
import '../../core/services/ai_service.dart';
import '../../core/constants/calc_constants.dart';
import '../../core/services/villes_service.dart';
import '../../core/calculs/simulation_engine.dart';
import '../simulation/simulation_page.dart';

class Optimisation {
  final String titre;
  final String description;
  final String niveau;
  final String? actionRecommandee;

  Optimisation({
    required this.titre,
    required this.description,
    required this.niveau,
    this.actionRecommandee,
  });
}

class AccessoireBesoin {
  final String designation;
  final double quantite;
  final String unite;
  final String note;
  final Map<String, dynamic>? produit;
  final double prixUnitaire;

  AccessoireBesoin({
    required this.designation,
    required this.quantite,
    required this.unite,
    required this.note,
    required this.produit,
    required this.prixUnitaire,
  });

  double get cout => prixUnitaire * quantite;
}

class ResultatsPage extends StatefulWidget {
  const ResultatsPage({super.key});

  @override
  State<ResultatsPage> createState() => _ResultatsPageState();
}

class _ResultatsPageState extends State<ResultatsPage> {
  late Box _box;

  String _explicationIA = "Générez une explication pour voir le résumé.";
  bool _isLoadingIA = false;

  EnergyResult? resEnergie;
  PvResult? resPv;
  BatteryResult? resBatterie;
  MpptResult? resMppt;
  InverterResult? resOnduleur;
  CableResult? cablePv, cableBatterie, cableAc;
  ProtectionResult? protections;
  GroupeResult? resGroupe;
  CouplageAcResult? resCouplage;
  OnduleurChamp? _champAc;
  String _architecture = 'Couplage DC';
  bool _regulateurInutile = false;
  int get _nbReg =>
      _regulateurInutile ? 0 : (resMppt?.nombreMpptNecessaires ?? 0);
  double get _puissanceDcWc =>
      (resPv?.puissancePvInstallee ?? 0) - (resCouplage?.puissanceAcWc ?? 0);
  // couplage AC sans module en DC

  Map<String, dynamic>? moduleFinal;
  Map<String, dynamic>? batterieFinale;
  Map<String, dynamic>? regulateurFinal;
  Map<String, dynamic>? onduleurFinal;

  double _productionJournaliere = 0.0;
  double _tauxCouverture = 0.0;
  double _surfaceTotale = 0.0;

  SiteData? _site;
  Map<String, dynamic> _villeInfo = {};
  double _pr = 0.65;
  double _marge = 0.0;
  double _sim = 1.0;
  double _autonomie = 1.0;
  String _techno = 'LiFePO4';
  double _tensionBus = 12.0;

  String _typeSysteme = 'Autonome';
  String _secours = 'Aucun';
  String _implantation = 'Toiture';

  double _longueurPv = 7.0;
  double _longueurBatterie = 1.5;
  double _longueurAc = 1.0;
  int _reseauHeures = 12;
  int _reseauDebut = 18;

  double _rendementOnduleurReel = 0.88;
  double _surchargeMaxOnduleurReel = 2.0;

  bool _isLoading = true;
  String? _erreur;
  Map<String, dynamic>? _suggestionComposant;
  List<Optimisation> _optimisations = [];
  List<AccessoireBesoin> _accessoires = [];

  @override
  void initState() {
    super.initState();
    _box = Hive.box('nuru_db_v2');
    _executerCalculsAvecAuto();
  }

  // ============================================================
  // ADAPTATION ANDROID / PETITS ÉCRANS
  // ============================================================
  bool _mobile(BuildContext context) => MediaQuery.of(context).size.width < 600;

  String _f(num v, [int d = 0]) => v.toStringAsFixed(d);

  // ============================================================
  // HELPERS DE LECTURE SÉCURISÉE
  // ============================================================
  Map<String, dynamic>? _safeReadMap(String key) {
    final raw = _box.get(key, defaultValue: null);
    if (raw is Map) {
      try {
        return Map<String, dynamic>.from(raw);
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  double _safeDouble(
      Map<String, dynamic>? map, String key, double defaultValue) {
    if (map == null) return defaultValue;
    final val = map[key];
    if (val == null) return defaultValue;
    if (val is num) return val.toDouble();
    if (val is String) {
      return double.tryParse(val.replaceAll(',', '.')) ?? defaultValue;
    }
    return defaultValue;
  }

  int _safeInt(Map<String, dynamic>? map, String key, int defaultValue) {
    if (map == null) return defaultValue;
    final val = map[key];
    if (val == null) return defaultValue;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val) ?? defaultValue;
    return defaultValue;
  }

  double _safePrix(Map<String, dynamic>? map) {
    if (map == null) return 0.0;
    final val = map['prix'];
    if (val == null) return 0.0;
    if (val is num) return val.toDouble();
    if (val is String) {
      final cleaned =
          val.replaceAll(RegExp(r'[^0-9.,]'), '').replaceAll(',', '.');
      return double.tryParse(cleaned) ?? 0.0;
    }
    return 0.0;
  }

  // ============================================================
  // VALIDATIONS
  // ============================================================
  bool _chargesValides() {
    final List<dynamic> chargesBrutes =
        _box.get('projet_charges', defaultValue: []);
    if (chargesBrutes.isEmpty) return false;
    for (var e in chargesBrutes) {
      if (e is! Map) return false;
      final double hJour = (e['heuresJour'] as num?)?.toDouble() ?? 0.0;
      final double hNuit = (e['heuresNuit'] as num?)?.toDouble() ?? 0.0;
      if ((hJour + hNuit) > 24) return false;
      final double puissance =
          ((e['puissancePerso'] ?? e['puissanceBiblio']) as num?)?.toDouble() ??
              0.0;
      if (puissance <= 0) return false;
    }
    return true;
  }

  bool _moduleValide() {
    if (moduleFinal == null) return false;
    return _safeDouble(moduleFinal, 'puissance', 0) > 0 &&
        _safeDouble(moduleFinal, 'voc', 0) > 0 &&
        _safeDouble(moduleFinal, 'vmp', 0) > 0 &&
        _safeDouble(moduleFinal, 'isc', 0) > 0;
  }

  bool _batterieCompatibleBus() {
    if (batterieFinale == null) return false;
    return uniteCompatibleBus(
        _safeDouble(batterieFinale, 'tension', 0.0), _tensionBus);
  }

  bool _siteValide() {
    return _site != null &&
        _site!.pshDefavorable > 0 &&
        _site!.pshMoyen > 0 &&
        _site!.tempMax > _site!.tempMin;
  }

  /// OK seulement si TOUS les contrôles passent et sans alerte critique.
  bool _statutGlobalOk() {
    final controles = _controlesPourPdf();
    return controles.isNotEmpty &&
        controles.every((c) => c.ok) &&
        !_optimisations.any((o) => o.niveau == 'critical');
  }

  String _libelleStatut() {
    if (!_statutGlobalOk()) return 'À CORRIGER';
    return _optimisations.any((o) => o.niveau == 'warning')
        ? 'OK AVEC RÉSERVES'
        : 'OK';
  }

  bool _prixCatalogueDisponible() {
    final List<dynamic> catalogue = _box.get('catalogue', defaultValue: []);
    return catalogue.any((e) {
      if (e is! Map) return false;
      return _safePrix(Map<String, dynamic>.from(e)) > 0;
    });
  }

  double _calculerCout(String categorie, int nombre) {
    if (nombre <= 0) return 0.0;
    if (categorie == 'Régulateurs' && _regulateurInutile) return 0.0;
    double prixUnitaire = 0.0;
    if (categorie == 'Panneaux solaires' && moduleFinal != null) {
      prixUnitaire = _safePrix(moduleFinal);
    } else if (categorie == 'Batteries' && batterieFinale != null) {
      prixUnitaire = _safePrix(batterieFinale);
    } else if (categorie == 'Régulateurs' && regulateurFinal != null) {
      prixUnitaire = _safePrix(regulateurFinal);
    } else if (categorie == 'Onduleurs' && onduleurFinal != null) {
      prixUnitaire = _safePrix(onduleurFinal);
    }
    return prixUnitaire * nombre;
  }

  double _coutOnduleurChamp() {
    if (resCouplage == null) return 0.0;
    final champ = _safeReadMap('parametres')?['champ'];
    if (champ is! Map) return 0.0;
    return _safePrix(Map<String, dynamic>.from(champ)) *
        resCouplage!.nbOnduleursChamp;
  }

  double _calculerSousTotalEquipements() {
    if (resPv == null || resBatterie == null) return 0.0;
    if (resMppt == null || resOnduleur == null) return 0.0;
    return _calculerCout('Panneaux solaires', resPv!.nombreModules) +
        _calculerCout('Batteries', resBatterie!.totalUnites) +
        _calculerCout('Régulateurs', resMppt!.nombreMpptNecessaires) +
        _calculerCout('Onduleurs', resOnduleur!.nombreOnduleursNecessaires) +
        _coutOnduleurChamp();
  }

  // ============================================================
  // ALGORITHMES BEST FIT
  // ============================================================
  Map<String, dynamic> _trouverMeilleurPanneau(
      List<Map<String, dynamic>> catalogue, double puissanceCible) {
    final panneaux =
        catalogue.where((e) => e['categorie'] == 'Panneaux solaires').toList();
    if (panneaux.isEmpty) throw Exception("PANNEAU_MANQUANT|0");

    panneaux.sort((a, b) => _safeDouble(b, 'puissance', 0)
        .compareTo(_safeDouble(a, 'puissance', 0)));

    Map<String, dynamic>? meilleur;
    double meilleurScore = double.infinity;
    int meilleurNb = 0;

    for (var p in panneaux) {
      final double puissanceP = _safeDouble(p, 'puissance', 0);
      if (puissanceP <= 0) continue;
      int nombreNecessaire = (puissanceCible / puissanceP).ceil();
      if (nombreNecessaire < 1) nombreNecessaire = 1;
      final double puissanceInstallee = nombreNecessaire * puissanceP;
      final double ecartPuissance = puissanceInstallee - puissanceCible;
      final double penaliteModules =
          nombreNecessaire > 20 ? (nombreNecessaire - 20) * 50 : 0;
      final double score = ecartPuissance + penaliteModules;
      if (score < meilleurScore) {
        meilleurScore = score;
        meilleur = p;
        meilleurNb = nombreNecessaire;
      }
    }

    if (meilleur == null) {
      throw Exception("PANNEAU_MANQUANT|${puissanceCible.toStringAsFixed(0)}");
    }
    if (meilleurNb > 50) {
      throw Exception(
          "PANNEAU_EXCESSIF|$meilleurNb|${puissanceCible.toStringAsFixed(0)}");
    }
    return meilleur;
  }

  Map<String, dynamic> _trouverMeilleureBatterie(
      List<Map<String, dynamic>> catalogue,
      double capaciteCibleAh,
      double tensionBus) {
    final batteries =
        catalogue.where((e) => e['categorie'] == 'Batteries').where((e) {
      return uniteCompatibleBus(_safeDouble(e, 'tension', 0.0), tensionBus);
    }).toList();

    if (batteries.isEmpty) {
      throw Exception(
          "BATTERIE_MANQUANTE|${capaciteCibleAh.toStringAsFixed(0)}");
    }

    Map<String, dynamic>? meilleure;
    double meilleurEcart = double.infinity;
    int meilleurNb = 0;

    for (var b in batteries) {
      final double capaciteUnitaire = _safeDouble(b, 'capacite', 0);
      if (capaciteUnitaire <= 0) continue;
      int branchesNecessaires = (capaciteCibleAh / capaciteUnitaire).ceil();
      if (branchesNecessaires < 1) branchesNecessaires = 1;
      final double capaciteInstallee = branchesNecessaires * capaciteUnitaire;
      final int serie =
          (tensionBus / tensionNominale(_safeDouble(b, 'tension', 12))).round();
      final double ecart = (capaciteInstallee - capaciteCibleAh) * tensionBus +
          serie * branchesNecessaires * 100;
      if (ecart < meilleurEcart) {
        meilleurEcart = ecart;
        meilleure = b;
        meilleurNb = branchesNecessaires;
      }
    }

    if (meilleure == null) {
      throw Exception(
          "BATTERIE_MANQUANTE|${capaciteCibleAh.toStringAsFixed(0)}");
    }
    if (meilleurNb > 30) {
      throw Exception(
          "BATTERIE_EXCESSIVE|$meilleurNb|${capaciteCibleAh.toStringAsFixed(0)}");
    }
    return meilleure;
  }

  Map<String, dynamic> _trouverMeilleurRegulateur(
      List<Map<String, dynamic>> catalogue,
      double courantCibleA,
      double tensionPvMin) {
    final regulateurs = catalogue.where((r) {
      final bus = _safeDouble(r, 'tension', 0);
      return r['categorie'] == 'Régulateurs' &&
          _safeDouble(r, 'courant', 0) > 0 &&
          _safeDouble(r, 'vMpptMax', 100) >= tensionPvMin &&
          (bus == 0 || tensionNominale(bus) == _tensionBus);
    }).toList();
    if (regulateurs.isEmpty) {
      throw Exception(
          "REGULATEUR_MANQUANT|${courantCibleA.toStringAsFixed(1)}");
    }
    int nombre(Map<String, dynamic> r) =>
        (courantCibleA / _safeDouble(r, 'courant', 0)).ceil();
    double total(Map<String, dynamic> r) =>
        nombre(r) * _safeDouble(r, 'courant', 0);
    regulateurs.sort((a, b) => nombre(a) != nombre(b)
        ? nombre(a).compareTo(nombre(b))
        : total(a).compareTo(total(b)));
    return regulateurs.first;
  }

  Map<String, dynamic> _trouverMeilleurOnduleur(
      List<Map<String, dynamic>> catalogue,
      double puissanceCibleW,
      double tensionBus) {
    final onduleurs =
        catalogue.where((e) => e['categorie'] == 'Onduleurs').where((e) {
      return tensionNominale(_safeDouble(e, 'tension', 0.0)) == tensionBus;
    }).toList();

    if (onduleurs.isEmpty) {
      throw Exception(
          "ONDULEUR_MANQUANT|${puissanceCibleW.toStringAsFixed(0)}");
    }

    onduleurs.sort((x, y) => _safeDouble(x, 'puissance', 0)
        .compareTo(_safeDouble(y, 'puissance', 0)));
    return onduleurs.firstWhere(
        (o) => _safeDouble(o, 'puissance', 0) >= puissanceCibleW,
        orElse: () => onduleurs.last);
  }

  // ============================================================
  // ACCESSOIRES (catégorie "Accessoires" du catalogue)
  // ============================================================
  Map<String, dynamic>? _trouverAccessoire(List<String> motsCles) {
    final List<dynamic> catalogue = _box.get('catalogue', defaultValue: []);
    final candidats = catalogue
        .whereType<Map>()
        .where((e) => e['categorie'] == 'Accessoires')
        .map((e) => Map<String, dynamic>.from(e))
        .where((e) {
      final nom = (e['nom'] ?? '').toString().toLowerCase();
      return motsCles.any((m) => nom.contains(m));
    }).toList();
    if (candidats.isEmpty) return null;

    final chiffres = candidats.where((e) => _safePrix(e) > 0).toList()
      ..sort((a, b) => _safePrix(a).compareTo(_safePrix(b)));
    return chiffres.isNotEmpty ? chiffres.first : candidats.first;
  }

  AccessoireBesoin _besoin(
      String designation, List<String> motsCles, double quantite, String unite,
      {String note = ''}) {
    final produit = _trouverAccessoire(motsCles);
    return AccessoireBesoin(
      designation: designation,
      quantite: quantite,
      unite: unite,
      note: note,
      produit: produit,
      prixUnitaire: _safePrix(produit),
    );
  }

  /// Calculé une seule fois par calcul principal (voir _executerCalculsAvecAuto)
  List<AccessoireBesoin> _calculerBesoinsAccessoires() {
    if (resPv == null ||
        resBatterie == null ||
        resMppt == null ||
        resOnduleur == null ||
        cablePv == null ||
        cableBatterie == null ||
        protections == null) {
      return [];
    }

    // En couplage AC : strings DC (s'il y en a) + strings de l'onduleur de champ
    final int strings = resPv!.stringsEnParallele +
        (resCouplage != null && !_regulateurInutile ? resCouplage!.npAc : 0);
    final int modules = resPv!.nombreModules;
    final int nbMppt = _nbReg;
    final int nbSectionneurs = _nbReg + (resCouplage?.nbOnduleursChamp ?? 0);
    final int nbOnd = resOnduleur!.nombreOnduleursNecessaires;
    final int unites = resBatterie!.totalUnites;
    final int branches = resBatterie!.branchesEnParallele;
    final bool reseau =
        _typeSysteme == 'Hybride' && _secours.contains('Réseau');

    final double metresPv = 2 * _longueurPv * strings;
    final double metresBat =
        2 * _longueurBatterie * nbOnd * cableBatterie!.nbConducteursParallele;

    return [
      _besoin('Fusibles DC', ['fusible'],
          (1 + (strings >= 3 ? strings * 2 : 0)).toDouble(), 'u',
          note:
              'Calibre batterie ${protections!.calibreFusibleDc.toStringAsFixed(0)} A'
              '${strings >= 3 ? ' + fusibles gPV par string' : ''}'),
      _besoin('Disjoncteurs AC', ['disjoncteur'], nbOnd.toDouble(), 'u',
          note:
              'Calibre ${protections!.calibreDisjoncteurAc.toStringAsFixed(0)} A'),
      _besoin('Parafoudres', ['parafoudre'], 2, 'u',
          note: 'Un côté DC (type 2) et un côté AC (type 2)'),
      _besoin('Interrupteurs-sectionneurs DC', ['sectionneur', 'interrupteur'],
          nbSectionneurs.toDouble(), 'u',
          note:
              '≥ ${(resPv!.tensionVocFroid * resPv!.modulesEnSerie).toStringAsFixed(0)} V DC'),
      _besoin('Câbles solaires DC (côté PV)', ['câble', 'cable'], metresPv, 'm',
          note:
              'Section ${cablePv!.libelleSection} · aller-retour × $strings string(s)'),
      _besoin('Câbles batterie ↔ onduleur', ['câble', 'cable'], metresBat, 'm',
          note: 'Section ${cableBatterie!.libelleSection} par onduleur'),
      _besoin(
          'Connecteurs MC4 (paires)', ['mc4'], (strings * 2).toDouble(), 'u',
          note: '2 paires par string (entrée/sortie du champ)'),
      _besoin('Cosses de batterie', ['cosse'], (unites * 2).toDouble(), 'u',
          note: '2 cosses par unité de batterie'),
      _besoin('Barres de distribution (Busbars)', ['busbar', 'barre'],
          branches > 1 ? 2 : 0, 'u',
          note: branches > 1
              ? 'Pôles + et − pour $branches branches en parallèle'
              : 'Inutile avec une seule branche'),
      _besoin('Rails de fixation', ['rail'], (modules * 2).toDouble(), 'u',
          note: '2 rails par module (estimation)'),
      _besoin('Boulonnerie / Vis / Chevilles', ['boulon', 'vis', 'cheville'],
          (modules * 4).toDouble(), 'kit',
          note: '4 fixations par module (estimation)'),
      _besoin('Boîtes de jonction', ['jonction'], nbMppt.toDouble(), 'u',
          note: '1 par régulateur MPPT'),
      _besoin('Compteur d\'énergie (Smart Meter)', ['compteur', 'smart meter'],
          reseau ? 1 : 0, 'u',
          note: reseau
              ? 'Raccordement réseau'
              : 'Non requis hors raccordement réseau'),
      _besoin('Monitoring (Wi-Fi Dongle)', ['monitoring', 'dongle', 'wi-fi'], 1,
          'u'),
      _besoin(
          'Égaliseurs de charge (Battery Balancer)',
          ['égaliseur', 'egaliseur', 'balancer'],
          resBatterie!.unitesEnSerie > 1 ? branches.toDouble() : 0,
          'u',
          note: resBatterie!.unitesEnSerie > 1
              ? '1 par branche en série'
              : 'Inutile sans batteries en série'),
      _besoin('Coffret de batteries ventilé', ['coffret'], 1, 'u'),
    ].where((b) => b.quantite > 0).toList();
  }

  List<AccessoireBesoin> _besoinsAccessoires() => _accessoires;

  double _coutAccessoires() => _accessoires.fold(0.0, (s, b) => s + b.cout);

  bool _accessoiresChiffres() => _accessoires.any((b) => b.prixUnitaire > 0);

  /// Câbles + protections : coût réel si le catalogue contient des prix
  /// d'accessoires, sinon estimation de 5 %.
  double _budgetCables() => _accessoiresChiffres()
      ? _coutAccessoires()
      : _calculerSousTotalEquipements() * 0.05;

  double _budgetTotal() =>
      _calculerSousTotalEquipements() +
      _budgetCables() +
      _calculerSousTotalEquipements() * 0.15;

  List<Map<String, dynamic>> _calculerTableauIntermediaire() {
    if (resPv == null || regulateurFinal == null || _regulateurInutile)
      return [];

    final List<Map<String, dynamic>> tableau = [];
    final double vMpptMax = _safeDouble(regulateurFinal, 'vMpptMax', 150.0);
    final double vocFroidParModule = resPv!.tensionVocFroid;
    final int nbModulesAvantArrondi = resCouplage == null
        ? resPv!.nombreModulesAvantArrondi
        : resPv!.nombreModules - resCouplage!.modulesAc;

    for (int ns = 1; ns <= 20; ns++) {
      final double vocFroidString = vocFroidParModule * ns;
      final bool faisable = vocFroidString <= vMpptMax;
      final int nbModulesArrondi =
          faisable ? ((nbModulesAvantArrondi / ns).ceil() * ns) : 0;
      final int stringsParallele =
          faisable ? (nbModulesAvantArrondi / ns).ceil() : 0;
      final double puissanceInstallee = faisable
          ? (nbModulesArrondi * _safeDouble(moduleFinal, 'puissance', 100.0))
          : 0.0;

      tableau.add({
        'ns': ns,
        'faisable': faisable ? 1 : 0,
        'nbModulesArrondi': nbModulesArrondi,
        'stringsParallele': stringsParallele,
        'puissanceInstallee': puissanceInstallee,
      });
    }
    return tableau;
  }

  // ============================================================
  // ONDULEUR : règle unique (écran + PDF + choix automatique)
  // ============================================================
  /// Puissance continue requise : puissance simultanée + 10 %
  double _puissanceContinueRequise() {
    if (resEnergie == null) return 0.0;
    return resEnergie!.totalInstalledPower * _sim * 1.10;
  }

  /// Puissance continue réellement nécessaire : le plus grand de
  /// (P simultanée + 10 %) et (pointe de démarrage / surcharge supportée).
  double _puissanceOnduleurOptimisee() {
    if (resEnergie == null) return 0.0;
    final double continu = _puissanceContinueRequise();
    final double surcharge =
        _surchargeMaxOnduleurReel > 1.0 ? _surchargeMaxOnduleurReel : 1.0;
    final double pourDemarrage = resEnergie!.powerForInverter / surcharge;
    return continu > pourDemarrage ? continu : pourDemarrage;
  }

  /// Sortie AC triphasée : onduleur déclaré triphasé dans le catalogue, ou
  /// couplage AC avec un onduleur de champ triphasé (le bus AC l'est alors).
  bool get _acTriphase =>
      onduleurFinal?['triphase'] == true ||
      (_architecture == 'Couplage AC' && (_champAc?.triphase ?? false));

  /// Puissance apparente que peuvent fournir les onduleurs (S = P / cosφ),
  /// SANS marge : la marge de 25 % est appliquée une seule fois, sur le
  /// disjoncteur.
  double _puissanceApparenteAcVA() {
    if (resOnduleur == null) return 0.0;
    return resOnduleur!.puissanceContinueTotale / 0.8;
  }

  /// Courant AC par phase (triphasé : S / (3 × 230) ; monophasé : S / 230)
  double _courantAcSortie() {
    if (resOnduleur == null) return 0.0;
    final double s = _puissanceApparenteAcVA();
    return _acTriphase ? s / (3 * 230.0) : s / 230.0;
  }

  // ============================================================
  // GÉNÉRATION DES OPTIMISATIONS
  // ============================================================
  void _genererOptimisations() {
    _optimisations = [];
    if (resEnergie == null ||
        resPv == null ||
        resBatterie == null ||
        resMppt == null ||
        resOnduleur == null ||
        cablePv == null ||
        cableBatterie == null) {
      return;
    }

    if (_tauxCouverture < 100) {
      final manque =
          ((100 - _tauxCouverture) / 100 * resEnergie!.totalEnergy / 1000)
              .toStringAsFixed(2);
      _optimisations.add(Optimisation(
        titre: 'Production PV insuffisante',
        description:
            'La production couvre seulement ${_tauxCouverture.toStringAsFixed(0)}% des besoins. Il manque environ $manque kWh/jour.',
        niveau: 'critical',
        actionRecommandee:
            'Ajoutez 1 à 2 modules PV de plus, ou augmentez la puissance du module choisi.',
      ));
    } else if (_tauxCouverture > 150) {
      _optimisations.add(Optimisation(
        titre: 'Production PV très excédentaire',
        description:
            'La production couvre ${_tauxCouverture.toStringAsFixed(0)}% des besoins. Vous surdimensionnez le champ PV.',
        niveau: 'warning',
        actionRecommandee:
            'Réduisez le nombre de modules pour éviter un surcoût inutile, ou prévoyez une utilisation future.',
      ));
    }

    if (resBatterie!.autonomieReelleJours < _autonomie) {
      _optimisations.add(Optimisation(
        titre: 'Autonomie de la batterie insuffisante',
        description:
            'L\'autonomie réelle est de ${resBatterie!.autonomieReelleJours.toStringAsFixed(2)} jour(s) alors que la cible est ${_autonomie.toStringAsFixed(2)} jour(s).',
        niveau: 'critical',
        actionRecommandee:
            'Ajoutez des branches de batteries en parallèle ou augmentez la capacité unitaire.',
      ));
    } else if (resBatterie!.autonomieReelleJours > _autonomie * 1.5) {
      _optimisations.add(Optimisation(
        titre: 'Batterie surdimensionnée',
        description:
            'L\'autonomie réelle est de ${resBatterie!.autonomieReelleJours.toStringAsFixed(2)} jour(s) alors que la cible est ${_autonomie.toStringAsFixed(2)} jour(s).',
        niveau: 'info',
        actionRecommandee:
            'Vous pouvez réduire le nombre de branches en parallèle pour économiser du budget.',
      ));
    }

    if (resPv!.puissancePvInstallee > 1500 && _tensionBus < 24.0) {
      _optimisations.add(Optimisation(
        titre: 'Tension de bus trop basse',
        description:
            'Avec ${resPv!.puissancePvInstallee.toStringAsFixed(0)} Wc installés, un bus 12 V n\'est pas recommandé (courants trop élevés).',
        niveau: 'warning',
        actionRecommandee:
            'Passez la tension du bus à 24 V ou 48 V dans la page Saisie.',
      ));
    } else if (resPv!.puissancePvInstallee > 3000 && _tensionBus < 48.0) {
      _optimisations.add(Optimisation(
        titre: 'Tension de bus trop basse pour cette puissance',
        description:
            'Avec ${resPv!.puissancePvInstallee.toStringAsFixed(0)} Wc installés, un bus 48 V est fortement recommandé.',
        niveau: 'critical',
        actionRecommandee:
            'Passez la tension du bus à 48 V dans la page Saisie.',
      ));
    }

    if (resBatterie!.regimeChargeReel > resBatterie!.regimeChargeMaxAdmis) {
      _optimisations.add(Optimisation(
        titre: 'Régime de charge batterie trop élevé',
        description:
            'Le courant de charge PV est trop fort pour la batterie (${resBatterie!.regimeChargeReel.toStringAsFixed(2)}C > ${resBatterie!.regimeChargeMaxAdmis.toStringAsFixed(2)}C).',
        niveau: 'critical',
        actionRecommandee:
            'Augmentez la capacité installée (plus de branches en parallèle) ou réduisez la puissance PV.',
      ));
    }

    if (resBatterie!.regimeDechargeReel > resBatterie!.regimeDechargeMaxAdmis) {
      _optimisations.add(Optimisation(
        titre: 'Régime de décharge batterie trop élevé',
        description:
            'L\'onduleur tire trop de courant sur la batterie (${resBatterie!.regimeDechargeReel.toStringAsFixed(2)}C > ${resBatterie!.regimeDechargeMaxAdmis.toStringAsFixed(2)}C).',
        niveau: 'critical',
        actionRecommandee:
            'Augmentez la capacité de la batterie ou réduisez la puissance de l\'onduleur.',
      ));
    }

    if (_marge > 25) {
      _optimisations.add(Optimisation(
        titre: 'Marge de croissance élevée',
        description:
            'Vous avez une marge de ${_marge.toStringAsFixed(0)}%. Elle augmente la puissance PV, la batterie et le coût de l\'installation.',
        niveau: 'info',
        actionRecommandee:
            'Si vos besoins ne vont pas augmenter, vous pouvez la réduire dans la page Saisie.',
      ));
    }

    if (BatteryParams.pour(_techno).estPlomb &&
        resBatterie!.branchesEnParallele > 4) {
      _optimisations.add(Optimisation(
        titre: 'Trop de branches plomb en parallèle',
        description:
            'Avec ${resBatterie!.branchesEnParallele} branches en parallèle, la technologie plomb n\'est pas recommandée (max 4 branches).',
        niveau: 'warning',
        actionRecommandee:
            'Passez à la technologie LiFePO4 pour plus de flexibilité et une durée de vie supérieure.',
      ));
    }

    if (resCouplage == null &&
        resPv!.modulesEnSerie > 1 &&
        resPv!.modulesEnSerie < resPv!.modulesSerieMax) {
      final gain = ((resPv!.modulesSerieMax - resPv!.modulesEnSerie) *
              _safeDouble(moduleFinal, 'voc', 22.0))
          .toStringAsFixed(0);
      _optimisations.add(Optimisation(
        titre: 'Configuration série non optimale',
        description:
            'Vous pourriez mettre plus de modules en série (${resPv!.modulesEnSerie} au lieu de ${resPv!.modulesSerieMax} possibles).',
        niveau: 'info',
        actionRecommandee:
            'Augmentez Ns de ${resPv!.modulesEnSerie} à ${resPv!.modulesSerieMax} pour gagner ~$gain V de tension MPPT.',
      ));
    }

    if (!cablePv!.chuteTensionOk) {
      _optimisations.add(Optimisation(
        titre: 'Chute de tension DC trop élevée',
        description:
            'La chute de tension PV reste de ${cablePv!.chuteTensionPourcent.toStringAsFixed(2)}% '
            'même avec la section maximale (${cablePv!.libelleSection}).',
        niveau: 'warning',
        actionRecommandee:
            'Réduisez la longueur du câble PV ou augmentez la tension du string (plus de modules en série).',
      ));
    }

    if (!cableBatterie!.chuteTensionOk) {
      _optimisations.add(Optimisation(
        titre: 'Chute de tension batterie trop élevée',
        description:
            'La chute de tension batterie reste de ${cableBatterie!.chuteTensionPourcent.toStringAsFixed(2)}% '
            'même avec ${cableBatterie!.libelleSection}.',
        niveau: 'warning',
        actionRecommandee:
            'Rapprochez la batterie de l\'onduleur ou passez à une tension de bus plus élevée (48 V).',
      ));
    } else if (cableBatterie!.nbConducteursParallele > 1) {
      _optimisations.add(Optimisation(
        titre: 'Câbles batterie en parallèle',
        description:
            'Le courant de ${resOnduleur!.courantDcMaxParOnduleur.toStringAsFixed(0)} A par onduleur impose '
            '${cableBatterie!.libelleSection} (par onduleur).',
        niveau: 'info',
        actionRecommandee:
            'Une tension de bus plus élevée (48 V) réduirait fortement le courant et la section des câbles.',
      ));
    }

    if (!_prixCatalogueDisponible()) {
      _optimisations.add(Optimisation(
        titre: 'Prix non renseignés dans le catalogue',
        description:
            'Aucun prix n\'est renseigné pour les composants du catalogue. Le budget ne peut pas être calculé.',
        niveau: 'info',
        actionRecommandee:
            'Ajoutez un champ "prix" à chaque composant dans la page Catalogue.',
      ));
    }

    if (resGroupe != null &&
        !resGroupe!.applicable &&
        _typeSysteme == 'Hybride' &&
        _secours.contains('Groupe')) {
      _optimisations.add(Optimisation(
        titre: 'Groupe électrogène non dimensionné',
        description:
            'Vous avez choisi un secours par groupe mais le calcul n\'a pas pu être effectué.',
        niveau: 'warning',
        actionRecommandee:
            'Vérifiez que la puissance des charges est bien renseignée.',
      ));
    }

    if (_nbReg > 4) {
      _optimisations.add(Optimisation(
        titre: 'Limite technique : Nombre élevé de régulateurs MPPT',
        description:
            'Le courant total requis est de ${resMppt!.courantMpptRecommande.toStringAsFixed(0)} A. '
            'Avec des régulateurs de ${resMppt!.courantMaxMppt.toStringAsFixed(0)} A et '
            '${resMppt!.stringsMaxParMppt} strings maximum chacun, il faut '
            '${resMppt!.nombreMpptNecessaires} régulateurs en parallèle (critère : ${resMppt!.critereLimitant}).',
        niveau: 'warning',
        actionRecommandee: resCouplage != null
            ? 'Couplage AC déjà actif : augmentez la part du champ sur l\'onduleur de champ ou prenez un régulateur plus puissant.'
            : 'Au-delà de 4 régulateurs en parallèle, le câblage devient complexe et coûteux. '
                'Pour une puissance de ${resPv!.puissancePvInstallee.toStringAsFixed(0)} Wc, '
                'il est fortement recommandé de passer à une architecture avec onduleur réseau (Grid-Tie) '
                'ou d\'augmenter la tension du bus (ex: 96V ou 120V).',
      ));
    }

    for (final a in resCouplage?.alertes ?? const <String>[]) {
      _optimisations.add(Optimisation(
          titre: 'Couplage AC', description: a, niveau: 'warning'));
    }

    if (_puissanceDcWc > 30000 && _tensionBus <= 48.0) {
      _optimisations.add(Optimisation(
        titre: 'Architecture inadaptée pour cette puissance',
        description:
            'Avec ${_puissanceDcWc.toStringAsFixed(0)} Wc en couplage DC, un bus de ${_tensionBus.toStringAsFixed(0)} V '
            'implique des courants de plusieurs milliers d\'Ampères. Les pertes par effet Joule '
            'et le coût des câbles deviennent prohibitifs.',
        niveau: 'critical',
        actionRecommandee: resCouplage != null
            ? 'Augmentez la part du champ sur l\'onduleur de champ (ou ajoutez-en un).'
            : 'Pour les installations > 30 kWc, utilisez des onduleurs Grid-Tie (comme le Fronius Eco 27kW) '
                'qui intègrent leurs propres MPPT et injectent directement en AC sans passer par un bus DC basse tension.',
      ));
    }

    final double pOndMin = _puissanceOnduleurOptimisee();
    final double pOndInstallee = resOnduleur!.puissanceContinueTotale;
    if (pOndMin > 0 && pOndInstallee > 0) {
      if (pOndInstallee < pOndMin) {
        _optimisations.add(Optimisation(
          titre: 'Onduleur sous-dimensionné',
          description:
              'La puissance continue installée (${pOndInstallee.toStringAsFixed(0)} W) est inférieure au minimum nécessaire (${pOndMin.toStringAsFixed(0)} W).',
          niveau: 'critical',
          actionRecommandee:
              'Choisissez un onduleur plus puissant ou ajoutez un onduleur en parallèle.',
        ));
      } else if (pOndInstallee > pOndMin * 1.5) {
        _optimisations.add(Optimisation(
          titre: 'Onduleur surdimensionné',
          description:
              'La puissance continue installée est de ${pOndInstallee.toStringAsFixed(0)} W, alors que ${pOndMin.toStringAsFixed(0)} W suffisent '
              '(puissance simultanée + 10 %, le démarrage des appareils étant couvert par la surcharge de l\'onduleur).',
          niveau: 'info',
          actionRecommandee:
              'Un onduleur d\'environ ${pOndMin.toStringAsFixed(0)} W à ${(pOndMin * 1.2).toStringAsFixed(0)} W réduirait le coût, sans risque pour vos charges.',
        ));
      }
    }
  }

  // ============================================================
  // CALCUL PRINCIPAL
  // ============================================================
  void _executerCalculsAvecAuto() {
    _erreur = null;
    _suggestionComposant = null;
    _optimisations = [];
    _accessoires = [];

    try {
      final List<dynamic> chargesBrutes =
          _box.get('projet_charges', defaultValue: []);
      if (chargesBrutes.isEmpty) {
        throw Exception("Veuillez remplir la page Charges.");
      }

      final List<LoadItem> charges = chargesBrutes.whereType<Map>().map((e) {
        final double puissanceFinale =
            ((e['puissancePerso'] ?? e['puissanceBiblio']) as num?)
                    ?.toDouble() ??
                0.0;
        final double tauxCycleFinal =
            ((e['tauxCyclePerso'] ?? e['tauxCycleBiblio']) as num?)
                    ?.toDouble() ??
                1.0;

        return LoadItem(
          name: (e['appareil'] ?? 'Inconnu').toString(),
          quantity: (e['quantite'] as num?)?.toInt() ?? 1,
          power: puissanceFinale,
          cycleRate: tauxCycleFinal,
          hoursDay: (e['heuresJour'] as num?)?.toDouble() ?? 0.0,
          hoursNight: (e['heuresNuit'] as num?)?.toDouble() ?? 0.0,
          startFactor: (e['demarrage'] as num?)?.toDouble() ?? 1.0,
        );
      }).toList();

      final params = _safeReadMap('parametres') ?? {};
      final siteMap = _safeReadMap('site_actif') ?? {};

      final constantes = CalcConstants.fromHive(_box);

      if (siteMap.isEmpty) {
        throw Exception("Veuillez sélectionner une ville dans la page Saisie.");
      }

      // Complète avec la table des villes (province, PSH standard/critique,
      // T° moyenne, fiabilité...). Les valeurs du site actif restent prioritaires.
      final villeTable =
          VillesService.trouver(_box, (siteMap['nom'] ?? '').toString());
      if (villeTable != null) {
        for (final e in villeTable.entries) {
          if (siteMap[e.key] == null) siteMap[e.key] = e.value;
        }
      }
      _villeInfo = siteMap;

      _site = SiteData(
        nom: (siteMap['nom'] ?? 'Inconnu').toString(),
        pshDefavorable: _safeDouble(siteMap, 'pshDefavorable', 4.0),
        pshMoyen: _safeDouble(siteMap, 'pshMoyen', 4.5),
        tempMax: _safeDouble(siteMap, 'tempMax', 30.0),
        tempMin: _safeDouble(siteMap, 'tempMin', 15.0),
        latitude: _safeDouble(siteMap, 'latitude', 0.0),
        longitude: _safeDouble(siteMap, 'longitude', 0.0),
        altitude: _safeDouble(siteMap, 'altitude', 500.0),
      );

      _tensionBus = _safeDouble(params, 'tensionBus', 48.0);
      _pr = _safeDouble(params, 'performanceRatio', 0.65);
      _marge = _safeDouble(params, 'marge', 0.0);
      _sim = _safeDouble(params, 'simultaneite', 1.0);
      _autonomie = _safeDouble(params, 'autonomie', 1.0);
      _techno = (params['technoBatterie'] ?? 'LiFePO4').toString();

      _typeSysteme = (params['typeSysteme'] ?? 'Autonome').toString();
      _secours = (params['secours'] ?? 'Aucun').toString();
      _implantation = (params['implantation'] ?? 'Toiture').toString();
      _architecture = (params['architecture'] ?? 'Couplage DC').toString();

      _longueurPv = _safeDouble(params, 'longueurPv', 7.0);
      _longueurBatterie = _safeDouble(params, 'longueurBatterie', 1.5);
      _longueurAc = _safeDouble(params, 'longueurAc', 1.0);
      _reseauHeures = _safeInt(params, 'reseauHeures', 12).clamp(0, 24).toInt();
      _reseauDebut = _safeInt(params, 'reseauDebut', 18).clamp(0, 23).toInt();

      resEnergie = EnergyCalculator.calculate(charges,
          margeCroissance: _marge, facteurSimultaneite: _sim);

      if (params['tensionBusAuto'] == true) {
        _tensionBus = tensionBusConseillee(resEnergie!.totalInstalledPower);
      }

      final List<dynamic> catalogue = _box.get('catalogue', defaultValue: []);
      if (catalogue.isEmpty) {
        throw Exception("Catalogue vide. Ajoutez des composants.");
      }

      final double puissanceCible =
          resEnergie!.totalEnergy / (_site!.pshDefavorable * _pr);

      final panneaux = catalogue
          .whereType<Map>()
          .where((e) => e['categorie'] == 'Panneaux solaires')
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (panneaux.isEmpty) {
        throw Exception("Ajoutez un panneau dans la page Catalogue.");
      }

      final savedModule = _safeReadMap('module_choisi');
      if (savedModule == null ||
          savedModule.isEmpty ||
          savedModule['nom'] == 'Auto') {
        moduleFinal = _trouverMeilleurPanneau(panneaux, puissanceCible);
      } else {
        moduleFinal = savedModule['details'] is Map &&
                (savedModule['details'] as Map).isNotEmpty
            ? Map<String, dynamic>.from(savedModule['details'])
            : savedModule;
      }

      final bp = BatteryParams.pour(_techno);
      final double capaciteCibleAh = (resEnergie!.totalEnergy / 0.9) *
          _autonomie /
          (bp.dod * bp.rendement * bp.kT) /
          _tensionBus;
      final double puissanceModule =
          _safeDouble(moduleFinal, 'puissance', 100.0);
      final double puissancePvEstimee =
          (puissanceCible / puissanceModule).ceil() * puissanceModule;
      final double courantMpptEstime =
          (puissancePvEstimee / _tensionBus) * 1.25;

      final savedBatterie = _safeReadMap('batterie_choisie');
      if (savedBatterie == null ||
          savedBatterie.isEmpty ||
          savedBatterie['nom'] == 'Auto') {
        final toutesBatteries = catalogue
            .whereType<Map>()
            .where((e) =>
                e['categorie'] == 'Batteries' &&
                (e['technologie'] ?? '').toString().toLowerCase() ==
                    _techno.toLowerCase())
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        batterieFinale = _trouverMeilleureBatterie(
            toutesBatteries, capaciteCibleAh, _tensionBus);
      } else {
        batterieFinale = savedBatterie['details'] is Map &&
                (savedBatterie['details'] as Map).isNotEmpty
            ? Map<String, dynamic>.from(savedBatterie['details'])
            : savedBatterie;
      }

      final savedRegulateur = _safeReadMap('regulateur_choisi');
      if (savedRegulateur == null ||
          savedRegulateur.isEmpty ||
          savedRegulateur['nom'] == 'Auto') {
        final tousRegulateurs = catalogue
            .whereType<Map>()
            .where((e) => e['categorie'] == 'Régulateurs')
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        final double vmpChaud = _safeDouble(moduleFinal, 'vmp', 18.5) *
            (1 - _safeDouble(moduleFinal, 'coefTempVmp', -0.37).abs() * 0.4);
        final double vocFroid = _safeDouble(moduleFinal, 'voc', 22.5) *
            (1 +
                _safeDouble(moduleFinal, 'coefTempVoc', -0.28).abs() /
                    100 *
                    (25 - _site!.tempMin));
        regulateurFinal = _trouverMeilleurRegulateur(tousRegulateurs,
            courantMpptEstime, (_tensionBus / vmpChaud).ceil() * vocFroid);
      } else {
        regulateurFinal = savedRegulateur['details'] is Map &&
                (savedRegulateur['details'] as Map).isNotEmpty
            ? Map<String, dynamic>.from(savedRegulateur['details'])
            : savedRegulateur;
      }

      final savedOnduleur = _safeReadMap('onduleur_choisi');
      if (savedOnduleur == null ||
          savedOnduleur.isEmpty ||
          savedOnduleur['nom'] == 'Auto') {
        final tousOnduleurs = catalogue
            .whereType<Map>()
            .where((e) => e['categorie'] == 'Onduleurs')
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _surchargeMaxOnduleurReel = 2.0; // valeur typique avant le choix
        onduleurFinal = _trouverMeilleurOnduleur(
            tousOnduleurs, _puissanceOnduleurOptimisee(), _tensionBus);
      } else {
        onduleurFinal = savedOnduleur['details'] is Map &&
                (savedOnduleur['details'] as Map).isNotEmpty
            ? Map<String, dynamic>.from(savedOnduleur['details'])
            : savedOnduleur;
      }

      _rendementOnduleurReel = _safeDouble(onduleurFinal, 'rendement', 0.88);
      _surchargeMaxOnduleurReel =
          _safeDouble(onduleurFinal, 'surchargeMax', 2.0);

      resPv = PvCalculator.calculer(
        energieJournaliereWh: resEnergie!.totalEnergy,
        site: _site!,
        puissanceModuleWc: _safeDouble(moduleFinal, 'puissance', 100.0),
        vocModule: _safeDouble(moduleFinal, 'voc', 22.5),
        vmpModule: _safeDouble(moduleFinal, 'vmp', 18.5),
        coefTempVoc: _safeDouble(moduleFinal, 'coefTempVoc', -0.28),
        coefTempVmp: _safeDouble(moduleFinal, 'coefTempVmp', -0.37),
        vBus: _tensionBus,
        vMpptMax: _safeDouble(regulateurFinal, 'vMpptMax', 100.0),
        iscModule: _safeDouble(moduleFinal, 'isc', 6.1),
        performanceRatio: _pr,
      );

      resBatterie = BatteryCalculator.calculer(
        energieJournaliereWh: resEnergie!.totalEnergy,
        tensionBus: _tensionBus,
        autonomieJours: _autonomie,
        rendementOnduleur: _rendementOnduleurReel,
        tensionUnite: _safeDouble(batterieFinale, 'tension', 12.8),
        capaciteUniteAh: _safeDouble(batterieFinale, 'capacite', 100.0),
        puissanceOnduleurW: resEnergie!.powerForInverter,
        consommationNuitWh: resEnergie!.totalEnergyNight,
        puissancePvWc: resPv!.puissancePvInstallee,
        technologie: _techno,
      );

      resMppt = MpptInverterCalculator.calculerMppt(
        puissanceCreePv: resPv!.puissancePvInstallee,
        tensionBus: _tensionBus,
        tensionVocFroidChamp: resPv!.tensionVocFroid * resPv!.modulesEnSerie,
        tensionMaxMppt: _safeDouble(regulateurFinal, 'vMpptMax', 150.0),
        courantMaxMpptUnitaire: _safeDouble(regulateurFinal, 'courant', 100.0),
        tensionMiniMppt: _safeDouble(regulateurFinal, 'vMpptMin', 15.0),
        stringsMaxParMppt: _safeInt(regulateurFinal, 'stringsMax', 10),
        stringsEnParallele: resPv!.stringsEnParallele,
      );

      resOnduleur = MpptInverterCalculator.calculerOnduleur(
        puissanceContinueRequiseW: _puissanceContinueRequise(),
        picTotalW: resEnergie!.powerForInverter,
        facteurPuissance: 0.8,
        puissanceUnitaireOnduleur:
            _safeDouble(onduleurFinal, 'puissance', 3000.0),
        surchargeMaxOnduleur: _surchargeMaxOnduleurReel,
        tensionBus: _tensionBus,
        tensionOnduleur:
            tensionNominale(_safeDouble(onduleurFinal, 'tension', _tensionBus)),
        rendementOnduleur: _rendementOnduleurReel,
        courantChargeurMax: _safeDouble(onduleurFinal, 'courantChargeur', 20.0),
        tensionMiniBanc: _safeDouble(onduleurFinal, 'tensionMiniRatio', 0.875),
      );

      // ---------- COUPLAGE AC : répartition du champ ----------
      resCouplage = null;
      _champAc = null;
      _regulateurInutile = false;
      if (_architecture == 'Couplage AC') {
        final champ = OnduleurChamp.fromMap(
            params['champ'] is Map ? params['champ'] as Map : null);
        _champAc = champ;
        final double base = resEnergie!.totalEnergyBase;
        final double k = base > 0 ? resEnergie!.totalEnergy / base : 1.0;
        final double? partAc = params['partAcPct'] is num
            ? (params['partAcPct'] as num).toDouble()
            : null;
        final double pMod = _safeDouble(moduleFinal, 'puissance', 100.0);
        final double vocM = _safeDouble(moduleFinal, 'voc', 22.5);
        final double vmpM = _safeDouble(moduleFinal, 'vmp', 18.5);
        final double iscM = _safeDouble(moduleFinal, 'isc', 6.1);
        final double impM = _safeDouble(moduleFinal, 'imp', iscM * 0.9);
        final double cVoc = _safeDouble(moduleFinal, 'coefTempVoc', -0.28);
        final double cVmp = _safeDouble(moduleFinal, 'coefTempVmp', -0.37);

        CouplageAcResult calc() => CouplageAcCalculator.calculer(
              energieTotaleWh: resEnergie!.totalEnergy,
              energieJourWh: resEnergie!.totalEnergyDay * k,
              energieNuitWh: resEnergie!.totalEnergyNight * k,
              pshDefavorable: _site!.pshDefavorable,
              performanceRatio: _pr,
              tempMin: _site!.tempMin,
              puissanceModuleWc: pMod,
              vocModule: vocM,
              vmpModule: vmpM,
              impModule: impM,
              iscModule: iscM,
              coefTempVoc: cVoc,
              coefTempVmp: cVmp,
              champ: champ,
              puissanceMultiW: resOnduleur!.puissanceContinueTotale,
              courantChargeurTotalA: resOnduleur!.courantChargeurMax *
                  resOnduleur!.nombreOnduleursNecessaires,
              tensionBus: _tensionBus,
              puissanceMaxChargeBatterieW: resBatterie!.regimeChargeMaxAdmis *
                  resBatterie!.capaciteInstalleeWh,
              partAcPct: partAc,
            );
        // La part AC ne charge la batterie qu'à travers le chargeur :
        // on recalcule la batterie avec ce courant plafonné.
        final double chargeurW = resOnduleur!.courantChargeurMax *
            resOnduleur!.nombreOnduleursNecessaires *
            _tensionBus;
        final premier = calc();
        resBatterie = BatteryCalculator.calculer(
          energieJournaliereWh: resEnergie!.totalEnergy,
          tensionBus: _tensionBus,
          autonomieJours: _autonomie,
          rendementOnduleur: _rendementOnduleurReel,
          tensionUnite: _safeDouble(batterieFinale, 'tension', 12.8),
          capaciteUniteAh: _safeDouble(batterieFinale, 'capacite', 100.0),
          puissanceOnduleurW: resEnergie!.powerForInverter,
          consommationNuitWh: resEnergie!.totalEnergyNight,
          puissancePvWc: premier.puissanceDcCibleWc +
              math.min(premier.puissanceAcWc, chargeurW),
          technologie: _techno,
        );
        final cp = calc();
        resCouplage = cp;

        // Partie restée en couplage DC : même méthode qu'avant, mais sur
        // le nombre de modules restants
        PvResult? pvDc;
        if (cp.modulesDcCible > 0) {
          pvDc = PvCalculator.calculer(
            energieJournaliereWh:
                (cp.modulesDcCible - 0.5) * pMod * _site!.pshDefavorable * _pr,
            site: _site!,
            puissanceModuleWc: pMod,
            vocModule: vocM,
            vmpModule: vmpM,
            coefTempVoc: cVoc,
            coefTempVmp: cVmp,
            vBus: _tensionBus,
            vMpptMax: _safeDouble(regulateurFinal, 'vMpptMax', 100.0),
            iscModule: iscM,
            performanceRatio: _pr,
          );
        }
        final PvResult ref = resPv!;
        final int nbDc = pvDc?.nombreModules ?? 0;
        final int nbTot = cp.modulesAc + nbDc;
        resPv = PvResult(
          puissancePvNecessaire: ref.puissancePvNecessaire,
          puissancePvInstallee: nbTot * pMod,
          nombreModules: nbTot,
          modulesEnSerie: pvDc?.modulesEnSerie ?? cp.nsAc,
          stringsEnParallele: pvDc?.stringsEnParallele ?? cp.npAc,
          tensionVocFroid: pvDc?.tensionVocFroid ?? ref.tensionVocFroid,
          tensionVmpChaud: pvDc?.tensionVmpChaud ?? ref.tensionVmpChaud,
          alerteTension: pvDc?.alerteTension ?? false,
          nombreModulesAvantArrondi: ref.nombreModulesAvantArrondi,
          modulesSerieMax: pvDc?.modulesSerieMax ?? cp.nsMax,
          modulesSerieMin: pvDc?.modulesSerieMin ?? cp.nsMin,
          courantCourtCircuitChamp:
              pvDc?.courantCourtCircuitChamp ?? cp.iscChampAc,
        );

        // Régulateurs : uniquement pour la partie DC
        _regulateurInutile = pvDc == null;
        resMppt = MpptInverterCalculator.calculerMppt(
          puissanceCreePv: pvDc?.puissancePvInstallee ?? 0.0,
          tensionBus: _tensionBus,
          tensionVocFroidChamp:
              pvDc == null ? 0.0 : pvDc.tensionVocFroid * pvDc.modulesEnSerie,
          tensionMaxMppt: _safeDouble(regulateurFinal, 'vMpptMax', 150.0),
          courantMaxMpptUnitaire:
              _safeDouble(regulateurFinal, 'courant', 100.0),
          tensionMiniMppt: _safeDouble(regulateurFinal, 'vMpptMin', 15.0),
          stringsMaxParMppt: _safeInt(regulateurFinal, 'stringsMax', 10),
          stringsEnParallele: pvDc?.stringsEnParallele ?? 0,
        );
      }

      final double iscModule = _safeDouble(moduleFinal, 'isc', 6.1);
      final double courantStringPv =
          _safeDouble(moduleFinal, 'imp', iscModule * 0.9);
      final double tensionStringVmp =
          resPv!.tensionVmpChaud * resPv!.modulesEnSerie;
      // Câble et fusible batterie : un onduleur à pleine puissance
      final double courantDcBatterie = resOnduleur!.courantDcMaxParOnduleur;

      // Protections d'abord : chaque câble doit supporter le calibre de sa
      // protection (courant admissible), en plus de la chute de tension.
      protections = CableProtectionCalculator.calculerProtections(
        courantNominalPv: resPv!.courantCourtCircuitChamp,
        courantNominalBatterie: courantDcBatterie,
        puissanceOnduleurVa: _puissanceApparenteAcVA(),
        tensionAc: 230.0,
        estTriphase: _acTriphase,
      );

      // String PV : 1,25 × Isc d'un module (courant d'un seul string)
      cablePv = CableProtectionCalculator.calculerCable(
        longueurMetres: _longueurPv,
        courantAmperes: courantStringPv,
        tensionVolts: tensionStringVmp > 0 ? tensionStringVmp : _tensionBus,
        estDc: true,
        estTriphase: false,
        chuteMaxPourcent: constantes.chuteMaxDc,
        sectionChoisieMm2: 4.0,
        calibreProtectionA: iscModule * 1.25,
      );

      // Batterie ↔ un onduleur : calibre du fusible de CE circuit
      cableBatterie = CableProtectionCalculator.calculerCable(
        longueurMetres: _longueurBatterie,
        courantAmperes: courantDcBatterie,
        tensionVolts: _tensionBus,
        estDc: true,
        estTriphase: false,
        chuteMaxPourcent: 1.0,
        sectionChoisieMm2: 10.0,
        calibreProtectionA: CableProtectionCalculator.calibreNormalise(
            courantDcBatterie * 1.25),
        autoriserParalleles: true,
      );

      cableAc = CableProtectionCalculator.calculerCable(
        longueurMetres: _longueurAc,
        courantAmperes: _courantAcSortie(),
        tensionVolts: _acTriphase ? 400.0 : 230.0,
        estDc: false,
        estTriphase: _acTriphase,
        chuteMaxPourcent: constantes.chuteMaxAc,
        sectionChoisieMm2: 2.5,
        calibreProtectionA: protections!.calibreDisjoncteurAc,
      );

      _productionJournaliere =
          (resPv!.puissancePvInstallee * _site!.pshDefavorable * _pr) / 1000.0;

      _tauxCouverture = resEnergie!.totalEnergy > 0
          ? (_productionJournaliere * 1000.0) / resEnergie!.totalEnergy * 100.0
          : 0.0;

      final double surfaceUnitaireModule =
          _safeDouble(moduleFinal, 'surface', 1.95);
      // Surface à prévoir = surface des modules × 1,2 (accès, espacement)
      _surfaceTotale = resPv!.nombreModules * surfaceUnitaireModule * 1.2;

      resGroupe = GroupeCalculator.calculer(
        typeSysteme: _typeSysteme,
        secours: _secours,
        puissanceSimultaneeW: resEnergie!.totalInstalledPower * _sim,
        surchargeDemarrageW: resEnergie!.powerForInverter,
        tensionBus: _tensionBus,
        capaciteBatterieAh: resBatterie!.capaciteInstalleeAh,
        technoBatterie: _techno,
      );

      _accessoires = _calculerBesoinsAccessoires();
      _genererOptimisations();

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        final String errStr = e.toString();

        if (errStr.contains("REGULATEUR_MANQUANT")) {
          final reqA = errStr.split("|")[1];
          _suggestionComposant = {
            'type': 'Régulateur',
            'nom': 'Régulateur Virtuel ${reqA}A',
            'courant': reqA,
            'vMpptMax': '250',
            'tension': _tensionBus.toStringAsFixed(0),
            'image': 'regulateur.jpg',
          };
          _erreur = "Aucun régulateur ne couvre le courant requis ($reqA A).";
        } else if (errStr.contains("ONDULEUR_MANQUANT")) {
          final reqW = errStr.split("|")[1];
          _suggestionComposant = {
            'type': 'Onduleur',
            'nom':
                'Onduleur Virtuel ${((double.tryParse(reqW) ?? 0) / 1000).toStringAsFixed(0)}kW',
            'puissance': reqW,
            'tension': _tensionBus.toStringAsFixed(0),
            'image': 'onduleur.jpg',
          };
          _erreur = "Aucun onduleur ne couvre la puissance requise ($reqW W).";
        } else if (errStr.contains("PANNEAU_MANQUANT")) {
          final reqW = errStr.split("|")[1];
          _suggestionComposant = {
            'type': 'Panneau Solaire',
            'nom': 'Panneau Virtuel 600Wc',
            'puissance': '600',
            'tension': '48',
            'image': 'panneau.jpg',
          };
          _erreur = "Aucun panneau solaire n'est disponible dans le catalogue. "
              "Il faut couvrir environ $reqW Wc.";
        } else if (errStr.contains("PANNEAU_EXCESSIF")) {
          final parts = errStr.split("|");
          final nbModules = parts[1];
          final reqW = parts[2];
          _suggestionComposant = {
            'type': 'Panneau Solaire (Alerte)',
            'nom': 'Panneau Haute Puissance 700Wc',
            'puissance': '700',
            'tension': '48',
            'image': 'panneau.jpg',
          };
          _erreur =
              "Le logiciel doit installer $nbModules panneaux pour couvrir vos $reqW Wc. "
              "C'est beaucoup trop de câblage. Nous vous conseillons d'ajouter un panneau plus puissant.";
        } else if (errStr.contains("BATTERIE_MANQUANTE")) {
          final reqAh = errStr.split("|")[1];
          _suggestionComposant = {
            'type': 'Batterie',
            'nom': 'Batterie Virtuelle 200Ah',
            'capacite': '200',
            'tension': _tensionBus.toStringAsFixed(0),
            'image': 'batterie.jpg',
          };
          _erreur =
              "Aucune batterie compatible n'est disponible dans le catalogue. "
              "Il faut couvrir environ $reqAh Ah.";
        } else if (errStr.contains("BATTERIE_EXCESSIVE")) {
          final parts = errStr.split("|");
          final nbBatteries = parts[1];
          final reqAh = parts[2];
          _suggestionComposant = {
            'type': 'Batterie (Alerte)',
            'nom': 'Batterie Haute Capacité 300Ah',
            'capacite': '300',
            'tension': _tensionBus.toStringAsFixed(0),
            'image': 'batterie.jpg',
          };
          _erreur =
              "Le logiciel doit installer $nbBatteries batteries pour couvrir vos $reqAh Ah. "
              "Nous vous conseillons d'ajouter une batterie de plus grande capacité (ex: 300 Ah).";
        } else {
          _erreur = errStr.replaceFirst('Exception: ', '');
        }
      });
    }
  }

  // ============================================================
  // DONNÉES POUR LE RAPPORT PDF
  // ============================================================
  List<AccessoireRapport> _accessoiresPourPdf() => _accessoires
      .map((b) => AccessoireRapport(
            designation: b.designation,
            quantite: b.quantite,
            unite: b.unite,
            note: b.note,
            dansCatalogue: b.produit != null,
            prixUnitaire: b.prixUnitaire,
            cout: b.cout,
          ))
      .toList();

  List<AlerteRapport> _alertesPourPdf() => _optimisations
      .map((o) => AlerteRapport(
            titre: o.titre,
            description: o.description,
            niveau: o.niveau,
            action: o.actionRecommandee ?? '',
          ))
      .toList();

  List<ControleRapport> _controlesPourPdf() {
    if (resEnergie == null ||
        resPv == null ||
        resBatterie == null ||
        resMppt == null ||
        resOnduleur == null) {
      return [];
    }
    ControleRapport c(String libelle, bool ok, {String sinon = 'ALERTE'}) =>
        ControleRapport(libelle: libelle, ok: ok, etat: ok ? 'OK' : sinon);

    final bool technoOk = batterieFinale != null &&
        (batterieFinale!['technologie'] ?? '').toString().toLowerCase() ==
            _techno.toLowerCase();
    final bool busOk =
        _tensionBus == 12.0 || _tensionBus == 24.0 || _tensionBus == 48.0;
    final bool plombOk = !BatteryParams.pour(_techno).estPlomb ||
        resBatterie!.branchesEnParallele <= 4;

    return [
      c('Charges saisies (énergie > 0)', resEnergie!.totalEnergyBase > 0,
          sinon: 'ERREUR'),
      c('Heures par appareil valides (jour + nuit ≤ 24 h)', _chargesValides(),
          sinon: 'ERREUR'),
      c('Données du site complètes (PSH, températures)', _siteValide(),
          sinon: 'ERREUR'),
      c('Module valide (Pmax, Voc, Vmp, Isc)', _moduleValide(),
          sinon: 'ERREUR'),
      c('Configuration série réalisable avec le régulateur',
          !resPv!.alerteTension),
      c(
          'Courant PV par régulateur ≤ I PV max',
          _regulateurInutile ||
              resMppt!.courantParMppt <= resMppt!.courantMaxMppt),
      c('Unité de batterie compatible avec la tension du bus',
          _batterieCompatibleBus(),
          sinon: 'ERREUR'),
      c('Technologie de l\'unité = technologie choisie', technoOk),
      c('Autonomie réelle ≥ autonomie visée',
          resBatterie!.autonomieReelleJours >= _autonomie),
      c('La batterie couvre la consommation nocturne',
          resBatterie!.capaciteInstalleeWh >= resBatterie!.consommationNuitWh),
      c('Régime de charge ≤ limite de la technologie',
          resBatterie!.regimeChargeReel <= resBatterie!.regimeChargeMaxAdmis),
      c(
          'Régime de décharge ≤ limite de la technologie',
          resBatterie!.regimeDechargeReel <=
              resBatterie!.regimeDechargeMaxAdmis),
      c('Plomb : strings en parallèle ≤ 4', plombOk),
      c('Onduleur : puissance continue et pointe de démarrage',
          resOnduleur!.surchargeOk),
      c('Tension de l\'onduleur = tension du bus', resOnduleur!.tensionOk),
      c('Tension Voc à l\'entrée du régulateur',
          _regulateurInutile || resMppt!.tensionEntreeOk),
      c('Production PV ≥ besoin (couverture ≥ 100 %)', _tauxCouverture >= 100),
      c('Tension du bus dans la plage 12/24/48 V', busOk, sinon: 'ERREUR'),
      if (resCouplage != null)
        c('Couplage AC cohérent', resCouplage!.tousControlesOk),
    ];
  }

  /// Lignes [libellé, valeur] du couplage AC (PDF)
  List<List<String>> _lignesCouplageAc() {
    final cp = resCouplage;
    final ch = _champAc;
    if (cp == null || ch == null || resPv == null || resOnduleur == null) {
      return [];
    }
    return [
      ['Onduleur de champ', '${cp.nbOnduleursChamp} × ${ch.nom}'],
      ['Modules en AC', '${cp.modulesAc} = ${_f(cp.puissanceAcWc)} Wc'],
      ['Modules en DC (régulateurs)', '${resPv!.nombreModules - cp.modulesAc}'],
      ['Disposition AC', '${cp.nsAc} en série × ${cp.npAc} strings'],
      [
        'Voc d\'un string à froid',
        '${_f(cp.vocStringFroid)} V (max ${_f(ch.vMax)} V)'
      ],
      [
        'Vmp d\'un string à chaud',
        '${_f(cp.vmpStringChaud)} V (mini ${_f(ch.vMpptMin)} V)'
      ],
      [
        'Courant DC par entrée MPPT',
        '${_f(cp.courantParMppt, 1)} A (max ${_f(ch.courantMaxMppt, 1)} A)'
      ],
      ['Rapport DC/AC', _f(cp.ratioDcAc, 2)],
      ['Onduleur de champ / onduleur-chargeur', _f(cp.ratioChampSurMulti, 2)],
      [
        'Surplus de midi / absorbable',
        '${_f(cp.surplusPicW / 1000, 1)} / ${_f(cp.absorptionMaxW / 1000, 1)} kW'
      ],
      [
        'Énergie stockable / besoin de nuit',
        '${_f(cp.energieStockableWh / 1000, 1)} / ${_f(cp.energieNuitAStockerWh / 1000, 1)} kWh'
      ],
      ['Statut couplage AC', cp.tousControlesOk ? 'Cohérent' : 'À corriger'],
    ];
  }

  RapportData _construireRapport() {
    final params = _safeReadMap('parametres') ?? {};

    String? alerteReg;
    if (resMppt != null && _nbReg > 4) {
      alerteReg =
          'Le courant total requis est de ${resMppt!.courantMpptRecommande.toStringAsFixed(0)} A. '
          'Avec des régulateurs de ${resMppt!.courantMaxMppt.toStringAsFixed(0)} A, il faut ${resMppt!.nombreMpptNecessaires} régulateurs. '
          'Au-delà de 4, le câblage devient complexe. '
          '${resCouplage != null ? 'Augmentez la part AC du champ.' : 'Envisagez un onduleur Grid-Tie.'}';
    }

    String? alerteTension;
    if (resPv != null && _puissanceDcWc > 30000 && _tensionBus <= 48.0) {
      alerteTension =
          'Avec ${_puissanceDcWc.toStringAsFixed(0)} Wc en DC sous ${_tensionBus.toStringAsFixed(0)} V, les courants sont extrêmes. '
          '${resCouplage != null ? 'Augmentez la part AC du champ.' : 'Utilisez un onduleur Grid-Tie (ex: Fronius).'}';
    }

    final evals = _evaluationsOnduleurs();
    final double ondOptimise = evals.isNotEmpty
        ? (evals.first['total'] as double)
        : _puissanceOnduleurOptimisee();

    final double puissancePv = resPv?.puissancePvInstallee ?? 0;

    return RapportData(
      clientNom: (params['clientNom'] ?? '').toString(),
      clientContact: (params['clientContact'] ?? '').toString(),
      installateurNom: (params['installateurNom'] ?? '').toString(),
      installateurContact: (params['installateurContact'] ?? '').toString(),
      cableBatterieLibelle: cableBatterie?.libelleSection ?? '',
      acTriphase: _acTriphase,
      nomProjet: (params['nomProjet'] ?? 'Mon Projet').toString(),
      ville: _site?.nom ?? 'Inconnu',
      typeSysteme: _typeSysteme,
      secours: _secours,
      moduleNom: (moduleFinal?['nom'] ?? '').toString(),
      modulePuissance: _safeDouble(moduleFinal, 'puissance', 0),
      moduleVoc: _safeDouble(moduleFinal, 'voc', 0),
      moduleVmp: _safeDouble(moduleFinal, 'vmp', 0),
      moduleIsc: _safeDouble(moduleFinal, 'isc', 0),
      moduleImp: _safeDouble(moduleFinal, 'imp', 0),
      moduleLongueur: _safeDouble(moduleFinal, 'longueur', 0),
      moduleSurface: _safeDouble(moduleFinal, 'surface', 0),
      moduleCoefTempVoc: _safeDouble(moduleFinal, 'coefTempVoc', 0),
      moduleCoefTempVmp: _safeDouble(moduleFinal, 'coefTempVmp', 0),
      moduleNoct: _safeDouble(moduleFinal, 'noct', 0),
      nombreModules: resPv?.nombreModules ?? 0,
      modulesEnSerie: resPv?.modulesEnSerie ?? 0,
      stringsEnParallele: resPv?.stringsEnParallele ?? 0,
      puissancePvInstallee: puissancePv,
      puissancePvNecessaire: resPv?.puissancePvNecessaire ?? 0,
      tensionVocFroid: resPv?.tensionVocFroid ?? 0,
      tensionVmpChaud: resPv?.tensionVmpChaud ?? 0,
      courantCourtCircuitChamp: resPv?.courantCourtCircuitChamp ?? 0,
      regulateurNom: (regulateurFinal?['nom'] ?? '').toString(),
      regulateurCourant: _safeDouble(regulateurFinal, 'courant', 0),
      regulateurTensionMax: _safeDouble(regulateurFinal, 'vMpptMax', 0),
      nombreMpptNecessaires: _nbReg,
      sansRegulateur: _regulateurInutile,
      lignesCouplageAc: _lignesCouplageAc(),
      budgetOnduleurChamp: _coutOnduleurChamp(),
      batterieNom: (batterieFinale?['nom'] ?? '').toString(),
      batterieTechno: _techno,
      batterieTensionUnitaire: _safeDouble(batterieFinale, 'tension', 0),
      batterieCapaciteUnitaire: _safeDouble(batterieFinale, 'capacite', 0),
      batterieUnitesEnSerie: resBatterie?.unitesEnSerie ?? 0,
      batterieBranchesParallele: resBatterie?.branchesEnParallele ?? 0,
      batterieTotalUnites: resBatterie?.totalUnites ?? 0,
      batterieCapaciteInstalleeAh: resBatterie?.capaciteInstalleeAh ?? 0,
      batterieCapaciteInstalleeWh: resBatterie?.capaciteInstalleeWh ?? 0,
      batterieAutonomieReelleJours: resBatterie?.autonomieReelleJours ?? 0,
      batterieDodUtilise: resBatterie?.dodUtilise ?? 0,
      batterieRendementUtilise: resBatterie?.rendementUtilise ?? 0,
      batterieKTUtilise: resBatterie?.kTUtilise ?? 0,
      batterieRegimeChargeReel: resBatterie?.regimeChargeReel ?? 0,
      batterieRegimeChargeMax: resBatterie?.regimeChargeMaxAdmis ?? 0,
      batterieRegimeDechargeReel: resBatterie?.regimeDechargeReel ?? 0,
      batterieRegimeDechargeMax: resBatterie?.regimeDechargeMaxAdmis ?? 0,
      batterieTensionChargeMaxBanc: resBatterie?.tensionChargeMaxBanc ?? 0,
      batterieCoutKwhRestitue: resBatterie?.coutKwhRestitue ?? 0,
      batterieDureeVieIndicative: resBatterie?.dureeVieIndicative ?? 0,
      onduleurNom: (onduleurFinal?['nom'] ?? '').toString(),
      onduleurTension: _safeDouble(onduleurFinal, 'tension', 0),
      onduleurPuissanceUnitaire: resOnduleur?.puissanceUnitaireOnduleur ?? 0,
      onduleurPuissanceSurcharge: resOnduleur?.puissanceSurchargeOnduleur ?? 0,
      onduleurRendement: resOnduleur?.rendementOnduleur ?? 0,
      onduleurCourantChargeurMax: resOnduleur?.courantChargeurMax ?? 0,
      onduleurNombreNecessaires: resOnduleur?.nombreOnduleursNecessaires ?? 0,
      onduleurPuissanceContinueTotale:
          resOnduleur?.puissanceContinueTotale ?? 0,
      onduleurTensionMiniBanc: resOnduleur?.tensionMiniBanc ?? 0,
      onduleurCourantDcMaxParOnduleur:
          resOnduleur?.courantDcMaxParOnduleur ?? 0,
      energieJour: resEnergie?.totalEnergyDay ?? 0,
      energieNuit: resEnergie?.totalEnergyNight ?? 0,
      energieBase: resEnergie?.totalEnergyBase ?? 0,
      energieDimensionnement: resEnergie?.totalEnergy ?? 0,
      puissanceInstallee: resEnergie?.totalInstalledPower ?? 0,
      puissanceSimultanee: (resEnergie?.totalInstalledPower ?? 0) * _sim,
      maxStartSurge: resEnergie?.maxStartSurge ?? 0,
      puissancePourOnduleur: resEnergie?.powerForInverter ?? 0,
      partConsommationNuit: resEnergie?.partConsommationNuit ?? 0,
      pshDefavorable: _site?.pshDefavorable ?? 0,
      pshMoyen: _site?.pshMoyen ?? 0,
      performanceRatio: _pr,
      tempMax: _site?.tempMax ?? 0,
      tempMin: _site?.tempMin ?? 0,
      cablePvSection: cablePv?.sectionRecommandeeMm2 ?? 0,
      cablePvSectionMin: cablePv?.sectionMinimaleCalculeeMm2 ?? 0,
      cableBatterieSection: cableBatterie?.sectionRecommandeeMm2 ?? 0,
      cableBatterieSectionMin: cableBatterie?.sectionMinimaleCalculeeMm2 ?? 0,
      cableAcSection: cableAc?.sectionRecommandeeMm2 ?? 0,
      cableAcSectionMin: cableAc?.sectionMinimaleCalculeeMm2 ?? 0,
      fusibleDc: protections?.calibreFusibleDc ?? 0,
      disjoncteurAc: protections?.calibreDisjoncteurAc ?? 0,
      surfaceTotale: _surfaceTotale,
      surfaceAuSol: puissancePv / 1000 * 8,
      productionJournaliere: _productionJournaliere,
      tauxCouverture: _tauxCouverture,
      productionAnnuelle: _productionJournaliere * 365,
      productibleSpecifique: puissancePv > 0
          ? (_productionJournaliere * 365) / (puissancePv / 1000)
          : 0,
      groupeApplicable: resGroupe?.applicable ?? false,
      groupeCourantChargeBatterie: resGroupe?.courantChargeBatterie ?? 0,
      groupePuissanceChargeBatterie: resGroupe?.puissanceChargeBatterie ?? 0,
      groupePuissanceGenMini1: resGroupe?.puissanceGenMini1 ?? 0,
      groupePuissanceGenMini2: resGroupe?.puissanceGenMini2 ?? 0,
      groupePuissanceMinimale: resGroupe?.puissanceMinimaleGen ?? 0,
      groupeChargeMinimaleConseillee: resGroupe?.chargeMinimaleConseillee ?? 0,
      groupePuissanceConseillee: resGroupe?.puissanceConseilleeGen ?? 0,
      reseauApplicable:
          _typeSysteme == 'Hybride' && _secours.contains('Réseau'),
      budgetDisponible: _prixCatalogueDisponible(),
      budgetModules:
          _calculerCout('Panneaux solaires', resPv?.nombreModules ?? 0),
      budgetBatteries:
          _calculerCout('Batteries', resBatterie?.totalUnites ?? 0),
      budgetRegulateurs: _calculerCout('Régulateurs', _nbReg),
      budgetOnduleurs: _calculerCout(
          'Onduleurs', resOnduleur?.nombreOnduleursNecessaires ?? 0),
      budgetSousTotal: _calculerSousTotalEquipements(),
      budgetCables: _budgetCables(),
      budgetTotal: _budgetTotal(),
      budgetParWc: puissancePv > 0 ? _budgetTotal() / puissancePv : 0,
      budgetInstallation: _calculerSousTotalEquipements() * 0.15,
      alerteRegulateur: alerteReg,
      alerteTensionBus: alerteTension,
      mpptCourantParMppt: resMppt?.courantParMppt ?? 0,
      mpptStringsMaxParMppt: resMppt?.stringsMaxParMppt ?? 0,
      mpptCourantTotal: resMppt?.courantMpptRecommande ?? 0,
      statutGlobalOk: _statutGlobalOk(),
      simulations: _simulationsPourPdf(),
      // --- champs supplémentaires ---
      province: (_villeInfo['province'] ?? '').toString(),
      latitude: _site?.latitude ?? 0,
      longitude: _site?.longitude ?? 0,
      altitude: _site?.altitude ?? 0,
      pshStandard: VillesService.nombre(_villeInfo['pshStandard']) ?? 0,
      pshCritique: VillesService.nombre(_villeInfo['pshCritique']) ?? 0,
      tempAmbMoy: VillesService.nombre(_villeInfo['tempAmbMoy']) ?? 0,
      fiabilite: (_villeInfo['fiabilite'] ?? '').toString(),
      tensionBus: _tensionBus,
      autonomieCible: _autonomie,
      puissanceContinueOnduleurRequise: _puissanceContinueRequise(),
      puissanceApparente: (resEnergie?.totalInstalledPower ?? 0) / 0.8,
      moduleCoefTempPmax: _safeDouble(moduleFinal, 'coefTempPmax', 0),
      nombreModulesAvantArrondi: resPv?.nombreModulesAvantArrondi ?? 0,
      modulesSerieMax: resPv?.modulesSerieMax ?? 0,
      modulesSerieMin: resPv?.modulesSerieMin ?? 0,
      surfaceModules: (resPv?.nombreModules ?? 0) *
          _safeDouble(moduleFinal, 'surface', 1.95),
      batterieCapaciteNecessaireWh: resBatterie?.capaciteNecessaireWh ?? 0,
      batterieCapaciteNecessaireAh: resBatterie?.capaciteNecessaireAh ?? 0,
      batterieTensionReelleBanc: resBatterie?.tensionReelleParc ?? 0,
      batterieCourantChargeMaxPv: resBatterie?.courantChargeMaxPv ?? 0,
      batterieRatioCapaciteCourant: resBatterie?.ratioCapaciteCourant ?? 0,
      batterieBranchesRegimeCharge:
          resBatterie?.branchesParalleleRegimeCharge ?? 0,
      batterieEnergieUtileWh: resBatterie?.energieUtileWh ?? 0,
      batterieConsommationNuitWh: resBatterie?.consommationNuitWh ?? 0,
      batterieTensionChargeMaxPar12V: resBatterie?.tensionChargeMaxPar12V ?? 0,
      regulateurTensionMini: resMppt?.tensionMiniMppt ?? 0,
      longueurPv: _longueurPv,
      longueurBatterie: _longueurBatterie,
      longueurAc: _longueurAc,
      chuteTensionPv: cablePv?.chuteTensionPourcent ?? 0,
      chuteTensionBatterie: cableBatterie?.chuteTensionPourcent ?? 0,
      chuteTensionAc: cableAc?.chuteTensionPourcent ?? 0,
      courantAcSortie: _courantAcSortie(),
      accessoires: _accessoiresPourPdf(),
      alertes: _alertesPourPdf(),
      controles: _controlesPourPdf(),
      tableauSeries: _calculerTableauIntermediaire(),
      onduleurPuissanceOptimisee: ondOptimise > 0 ? ondOptimise : null,
      explicationIA:
          _explicationIA.startsWith('Générez') ? null : _explicationIA,
    );
  }

  // ============================================================
  // BUILD
  // ============================================================
  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    if (_erreur != null) {
      return _buildEcranErreur();
    }

    if (resEnergie == null ||
        resPv == null ||
        resBatterie == null ||
        resMppt == null ||
        resOnduleur == null ||
        moduleFinal == null ||
        batterieFinale == null ||
        regulateurFinal == null ||
        onduleurFinal == null ||
        cablePv == null ||
        cableBatterie == null ||
        cableAc == null ||
        protections == null ||
        resGroupe == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Complétez d\'abord la Saisie et les Charges, puis revenez ici.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: Colors.black54),
          ),
        ),
      );
    }

    final controles = _controlesPourPdf();
    final double coefTempVoc = _safeDouble(moduleFinal, 'coefTempVoc', -0.28);
    final double coefTempVmp = _safeDouble(moduleFinal, 'coefTempVmp', -0.37);
    final double noct = _safeDouble(moduleFinal, 'noct', 45);
    final double tCelluleMax = _site!.tempMax + (noct > 0 ? noct : 45) - 20;
    final double surfaceModules =
        resPv!.nombreModules * _safeDouble(moduleFinal, 'surface', 1.95);

    // Implantation : calculée (et non plus écrite en dur)
    final double lat = _site!.latitude.abs();
    final double inclinaison = lat > 10 ? lat : 10;
    final double gammaDeg = (90 - lat - 23.45).clamp(10.0, 90.0).toDouble();
    final double longueurModule = _safeDouble(moduleFinal, 'longueur', 0);
    final double betaRad = inclinaison * math.pi / 180;
    final double gammaRad = gammaDeg * math.pi / 180;
    final double hauteurArriere = longueurModule * math.sin(betaRad);
    final double pasRangees = longueurModule * math.cos(betaRad) +
        hauteurArriere / math.tan(gammaRad);
    final double gcr = pasRangees > 0 ? longueurModule / pasRangees : 0;
    final double surfaceAuSol = resPv!.puissancePvInstallee / 1000 * 8;
    final bool auSol = _implantation == 'Sol';

    return Container(
      color: const Color(0xFFF5F6F8),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            _mobile(context) ? 8.0 : 16.0,
            _mobile(context) ? 8.0 : 16.0,
            _mobile(context) ? 8.0 : 16.0,
            16 + MediaQuery.of(context).padding.bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderCard(context),
            const SizedBox(height: 24),

            // ==================== SYNTHÈSE ====================
            _buildInfoCard(
                'SYNTHÈSE — NOMENCLATURE DE LA CENTRALE', Icons.dashboard, [
              _buildDataRow('Statut global des contrôles', _libelleStatut(),
                  isOk: _statutGlobalOk(), isBold: true),
              _buildDataRow('Type de système', _typeSysteme),
              _buildDataRow('Source de secours', _secours),
              _buildDataRowWithImage(
                'Champ photovoltaïque',
                '${resPv!.nombreModules} × ${moduleFinal!['nom']} (${resPv!.modulesEnSerie}S × ${resPv!.stringsEnParallele}P)',
                'assets/images/pannel.jpg',
              ),
              _buildDataRowWithImage(
                'Régulateur MPPT',
                _regulateurInutile
                    ? 'Aucun (tout le champ est en AC)'
                    : '$_nbReg × ${regulateurFinal!['nom'] ?? 'Auto'}',
                'assets/images/regulateur.jpg',
              ),
              _buildDataRowWithImage(
                'Batterie',
                '${resBatterie!.totalUnites} × ${batterieFinale!['nom']} (${resBatterie!.unitesEnSerie}S × ${resBatterie!.branchesEnParallele}P)',
                'assets/images/batterie.jpg',
              ),
              _buildDataRowWithImage(
                'Onduleur-chargeur',
                '${resOnduleur!.nombreOnduleursNecessaires} × ${onduleurFinal!['nom']}',
                'assets/images/onduleur.jpg',
              ),
              _buildDataRow('Câbles',
                  'PV: ${cablePv!.libelleSection} · Bat: ${cableBatterie!.libelleSection} · AC: ${cableAc!.libelleSection}'),
              _buildDataRow('Protections',
                  'Fusible DC: ${_f(protections!.calibreFusibleDc)} A · Disj AC: ${_f(protections!.calibreDisjoncteurAc)} A'),
              _buildDataRow('Puissance PV installée',
                  '${_f(resPv!.puissancePvInstallee)} Wc'),
              _buildDataRow('Énergie batterie installée',
                  '${_f(resBatterie!.capaciteInstalleeWh / 1000, 2)} kWh'),
              _buildDataRow('Puissance onduleur (totale)',
                  '${_f(resOnduleur!.puissanceContinueTotale)} W'),
              _buildDataRow('Surface à prévoir', '${_f(_surfaceTotale, 1)} m²'),
            ]),
            const SizedBox(height: 24),

            // ==================== EXPLICATION IA ====================
            _buildExplicationIA(context),
            const SizedBox(height: 24),

            // ==================== OPTIMISATIONS ====================
            _buildOptimisationCompleteCard(),
            const SizedBox(height: 24),

            // ==================== CONTRÔLES ====================
            _buildInfoCard('CONTRÔLES DE COHÉRENCE', Icons.verified_user, [
              ...controles
                  .map((c) => _buildDataRow(c.libelle, c.etat, isOk: c.ok)),
              _buildDataRow('STATUT GLOBAL', _libelleStatut(),
                  isOk: _statutGlobalOk(), isBold: true),
            ]),
            const SizedBox(height: 24),

            // ==================== 1. BESOINS ====================
            _buildInfoCard('1. BESOINS (feuille Charges)', Icons.bolt, [
              _buildDataRow('Énergie journalière E_j',
                  '${_f(resEnergie!.totalEnergyBase)} Wh/j'),
              _buildDataRow(
                  'Énergie de dimensionnement E_dim = E_j × (1 + marge)',
                  '${_f(resEnergie!.totalEnergy)} Wh/j'),
              _buildDataRow('Part de la consommation la nuit',
                  '${_f(resEnergie!.partConsommationNuit)} %'),
              _buildDataRow('Puissance installée P_inst (tout allumé)',
                  '${_f(resEnergie!.totalInstalledPower)} W'),
              _buildDataRow('Puissance simultanée P_sim = P_inst × k_sim',
                  '${_f(resEnergie!.totalInstalledPower * _sim)} W'),
              _buildDataRow('Surcharge du plus fort démarrage',
                  '${_f(resEnergie!.maxStartSurge)} W'),
              _buildDataRow('Puissance de crête P_crête = P_sim + surcharge',
                  '${_f(resEnergie!.powerForInverter)} W'),
              _buildDataRow(
                  'Puissance continue onduleur requise (P_sim × 1,10)',
                  '${_f(_puissanceContinueRequise())} W'),
              _buildDataRow('Puissance apparente requise S = P_inst / cosφ',
                  '${_f(resEnergie!.totalInstalledPower / 0.8)} VA'),
            ]),
            const SizedBox(height: 24),

            // ==================== 2. SITE ====================
            _buildInfoCard('2. SITE ET CONDITIONS', Icons.wb_sunny, [
              _buildDataRow('Site', _site!.nom),
              _buildDataRow(
                  'Province', (_villeInfo['province'] ?? '-').toString()),
              _buildDataRow('Coordonnées / altitude',
                  '${_f(_site!.latitude, 2)}°, ${_f(_site!.longitude, 2)}° · ${_f(_site!.altitude)} m'),
              _buildDataRow('PSH de dimensionnement',
                  '${_f(_site!.pshDefavorable, 2)} h/j'),
              _buildDataRow(
                  'PSH moyen annuel', '${_f(_site!.pshMoyen, 2)} h/j'),
              _buildDataRow('PSH standard',
                  '${VillesService.nombre(_villeInfo['pshStandard'])?.toStringAsFixed(2) ?? '-'} h/j'),
              _buildDataRow('PSH critique',
                  '${VillesService.nombre(_villeInfo['pshCritique'])?.toStringAsFixed(2) ?? '-'} h/j'),
              _buildDataRow('Température ambiante moyenne',
                  '${VillesService.nombre(_villeInfo['tempAmbMoy'])?.toStringAsFixed(1) ?? '-'} °C'),
              _buildDataRow('Fiabilité des données',
                  (_villeInfo['fiabilite'] ?? '-').toString()),
              _buildDataRow('Performance Ratio retenu', _f(_pr, 2)),
              _buildDataRow(
                  'Température ambiante max', '${_f(_site!.tempMax, 1)} °C'),
              _buildDataRow('Température min (Voc à froid)',
                  '${_f(_site!.tempMin, 1)} °C'),
              _buildDataRow(
                  'Température de cellule max (T amb max + NOCT − 20)',
                  '${_f(tCelluleMax, 1)} °C'),
              _buildDataRow('Inclinaison recommandée', '${_f(inclinaison)} °'),
              _buildDataRow('Orientation recommandée',
                  'Nord ou Sud (écart faible près de l\'équateur)'),
            ]),
            const SizedBox(height: 24),

            // ==================== 3. MODULE ====================
            _buildInfoCard(
                '3. MODULE RETENU (feuille Catalogue)', Icons.solar_power, [
              _buildDataRow('Module', (moduleFinal!['nom'] ?? '').toString()),
              _buildDataRow('Puissance crête',
                  '${_f(_safeDouble(moduleFinal, 'puissance', 0))} Wc'),
              _buildDataRow('Voc (STC)',
                  '${_f(_safeDouble(moduleFinal, 'voc', 0), 1)} V'),
              _buildDataRow('Vmp (STC)',
                  '${_f(_safeDouble(moduleFinal, 'vmp', 0), 1)} V'),
              _buildDataRow('Isc (STC)',
                  '${_f(_safeDouble(moduleFinal, 'isc', 0), 2)} A'),
              _buildDataRow('Imp (STC)',
                  '${_f(_safeDouble(moduleFinal, 'imp', 0), 2)} A'),
              _buildDataRow('Longueur',
                  '${_f(_safeDouble(moduleFinal, 'longueur', 0), 3)} m'),
              _buildDataRow('Surface unitaire',
                  '${_f(_safeDouble(moduleFinal, 'surface', 0), 2)} m²'),
              _buildDataRow('γ Pmax',
                  '${_f(_safeDouble(moduleFinal, 'coefTempPmax', 0), 2)} %/°C'),
              _buildDataRow('β Voc', '${_f(coefTempVoc, 2)} %/°C'),
              _buildDataRow('β Vmp', '${_f(coefTempVmp, 2)} %/°C'),
              _buildDataRow('NOCT', '${_f(noct)} °C'),
              // La tension monte quand il fait froid : on utilise |β|
              _buildDataRow('Facteur de froid sur Voc',
                  _f(1 + coefTempVoc.abs() / 100 * (25 - _site!.tempMin), 3)),
              _buildDataRow(
                  'Voc à froid', '${_f(resPv!.tensionVocFroid, 1)} V'),
              _buildDataRow('Facteur de chaleur sur Vmp (cellule à 65 °C)',
                  _f(1 - coefTempVmp.abs() / 100 * (65 - 25), 3)),
              _buildDataRow(
                  'Vmp à chaud', '${_f(resPv!.tensionVmpChaud, 1)} V'),
            ]),
            const SizedBox(height: 24),

            // ==================== 4. CHAMP PV ====================
            _buildInfoCard(
                '4. CHAMP PHOTOVOLTAÏQUE ET STRINGS', Icons.grid_view, [
              _buildDataRow('Puissance PV nécessaire P_pv = E_dim / (PSH × PR)',
                  '${_f(resPv!.puissancePvNecessaire)} Wc'),
              _buildDataRow('Nombre de modules (avant arrondi aux strings)',
                  '${resPv!.nombreModulesAvantArrondi}'),
              _buildDataRow('Modules en série max (régulateur retenu)',
                  '${resPv!.modulesSerieMax}'),
              _buildDataRow('Modules en série min (régulateur retenu)',
                  '${resPv!.modulesSerieMin}'),
              _buildDataRow(
                  'Modules en série par string Ns', '${resPv!.modulesEnSerie}'),
              _buildDataRow(
                  'Strings en parallèle Np', '${resPv!.stringsEnParallele}'),
              _buildDataRow(
                  'Nombre total de modules', '${resPv!.nombreModules}'),
              _buildDataRow('Puissance PV installée',
                  '${_f(resPv!.puissancePvInstallee)} Wc'),
              _buildDataRow('Tension à vide du string à froid (Ns × Voc froid)',
                  '${_f(resPv!.tensionVocFroid * resPv!.modulesEnSerie, 1)} V'),
              _buildDataRow('Tension du string à chaud (Ns × Vmp chaud)',
                  '${_f(resPv!.tensionVmpChaud * resPv!.modulesEnSerie, 1)} V'),
              _buildDataRow('Courant de court-circuit du champ (Np × Isc)',
                  '${_f(resPv!.courantCourtCircuitChamp, 1)} A'),
              _buildDataRow('Production journalière au PSH de calcul',
                  '${_f(_productionJournaliere, 2)} kWh/j'),
              _buildDataRow('Couverture du besoin (production / E_dim)',
                  '${_f(_tauxCouverture)} %',
                  isOk: _tauxCouverture >= 100),
              _buildDataRow('Production annuelle estimée',
                  '${_f(_productionJournaliere * 365)} kWh/an'),
              _buildDataRow(
                  'Productible spécifique Y_f',
                  resPv!.puissancePvInstallee > 0
                      ? '${_f((_productionJournaliere * 365) / (resPv!.puissancePvInstallee / 1000))} kWh/kWc'
                      : '- kWh/kWc'),
            ]),
            const SizedBox(height: 24),

            // ==================== 5. BATTERIE ====================
            _buildInfoCard(
                '5. BATTERIE ET TENSION DU BUS', Icons.battery_charging_full, [
              _buildDataRow('Tension du bus retenue', '${_f(_tensionBus)} V'),
              _buildDataRow('Rendement de l\'onduleur retenu',
                  _f(resOnduleur!.rendementOnduleur, 2)),
              _buildDataRow('Énergie vue par la batterie E_DC = E_dim / η_inv',
                  '${_f(resEnergie!.totalEnergy / resOnduleur!.rendementOnduleur)} Wh/j'),
              _buildDataRow('Jours d\'autonomie', '${_f(_autonomie, 2)} j'),
              _buildDataRow('DoD utile', _f(resBatterie!.dodUtilise, 2)),
              _buildDataRow('Rendement aller-retour de la batterie',
                  _f(resBatterie!.rendementUtilise, 2)),
              _buildDataRow(
                  'Facteur de température k_T', _f(resBatterie!.kTUtilise, 2)),
              _buildDataRow(
                  'Capacité nominale nécessaire C_Wh = E_DC × N_aut / (DoD × η × k_T)',
                  '${_f(resBatterie!.capaciteNecessaireWh)} Wh'),
              _buildDataRow('Capacité nécessaire C_Ah = C_Wh / V_bus',
                  '${_f(resBatterie!.capaciteNecessaireAh, 1)} Ah'),
              _buildDataRow(
                  'Unité retenue', (batterieFinale!['nom'] ?? '').toString()),
              _buildDataRow('Technologie de l\'unité', _techno),
              _buildDataRow('Tension nominale de l\'unité',
                  '${_f(_safeDouble(batterieFinale, 'tension', 0), 1)} V'),
              _buildDataRow('Capacité de l\'unité',
                  '${_f(_safeDouble(batterieFinale, 'capacite', 0))} Ah'),
              _buildDataRow('Unités en série Ns_bat = V_bus / V_unité',
                  '${resBatterie!.unitesEnSerie}'),
              _buildDataRow('Tension nominale réelle du banc',
                  '${_f(resBatterie!.tensionReelleParc, 1)} V'),
              _buildDataRow('Branches en parallèle (énergie)',
                  '${resBatterie!.branchesEnParallele}'),
              _buildDataRow('Courant de charge max du PV I_chg = P_pv / V',
                  '${_f(resBatterie!.courantChargeMaxPv, 1)} A'),
              _buildDataRow('Ratio capacité / courant de charge exigé',
                  _f(resBatterie!.ratioCapaciteCourant, 1)),
              _buildDataRow('Branches en parallèle (régime de charge)',
                  '${resBatterie!.branchesParalleleRegimeCharge}'),
              _buildDataRow(
                  'Nombre total d\'unités', '${resBatterie!.totalUnites}'),
              _buildDataRow('Capacité installée au bus',
                  '${_f(resBatterie!.capaciteInstalleeAh)} Ah'),
              _buildDataRow('Énergie nominale installée',
                  '${_f(resBatterie!.capaciteInstalleeWh / 1000, 2)} kWh'),
              _buildDataRow('Énergie utilisable (DoD × η × k_T)',
                  '${_f(resBatterie!.energieUtileWh / 1000, 2)} kWh'),
              _buildDataRow('Autonomie réelle',
                  '${_f(resBatterie!.autonomieReelleJours, 2)} j'),
              _buildDataRow('Consommation nocturne vue par la batterie',
                  '${_f(resBatterie!.consommationNuitWh)} Wh'),
              _buildDataRow('Régime de charge réel (I_chg / C)',
                  '${_f(resBatterie!.regimeChargeReel, 2)} C'),
              _buildDataRow('Régime de charge max admis',
                  '${_f(resBatterie!.regimeChargeMaxAdmis, 2)} C'),
              _buildDataRow(
                  'Régime de décharge réel à pleine puissance onduleur',
                  '${_f(resBatterie!.regimeDechargeReel, 2)} C'),
              _buildDataRow('Régime de décharge max admis',
                  '${_f(resBatterie!.regimeDechargeMaxAdmis, 2)} C'),
              _buildDataRow('Tension de charge max par 12 V',
                  '${_f(resBatterie!.tensionChargeMaxPar12V, 1)} V'),
              _buildDataRow('Tension de charge max du banc',
                  '${_f(resBatterie!.tensionChargeMaxBanc, 1)} V'),
              _buildDataRow('Coût par kWh restitué sur la durée de vie',
                  '${_f(resBatterie!.coutKwhRestitue, 2)} \$'),
              _buildDataRow(
                  'Durée de vie indicative de la batterie (climat chaud)',
                  '${_f(resBatterie!.dureeVieIndicative)} ans'),
            ]),
            const SizedBox(height: 24),

            // ==================== 5 bis. COUPLAGE AC ====================
            if (resCouplage != null && _champAc != null) ...[
              _buildInfoCard('5 bis. COUPLAGE AC (onduleur de champ)',
                  Icons.compare_arrows, [
                _buildDataRow('Onduleur de champ', _champAc!.nom),
                _buildDataRow(
                    'Part du champ sur l\'onduleur de champ',
                    '${_f(resCouplage!.partAcPct, 0)} % '
                        '(${resCouplage!.partAuto ? 'automatique' : 'imposée'})'),
                _buildDataRow('Modules sur onduleur de champ (AC)',
                    '${resCouplage!.modulesAc}  =  ${_f(resCouplage!.puissanceAcWc)} Wc'),
                _buildDataRow('Modules en couplage DC (MPPT)',
                    '${resPv!.nombreModules - resCouplage!.modulesAc}'),
                _buildDataRow('Nombre d\'onduleurs de champ',
                    '${resCouplage!.nbOnduleursChamp}'),
                _buildDataRow('Disposition côté onduleur de champ',
                    '${resCouplage!.nsAc} en série × ${resCouplage!.npAc} strings'),
                _buildDataRow('Plage de modules en série admise',
                    '${resCouplage!.nsMin} à ${resCouplage!.nsMax}',
                    isOk: resCouplage!.tensionOk),
                _buildDataRow('Voc d\'un string à froid',
                    '${_f(resCouplage!.vocStringFroid)} V (max ${_f(_champAc!.vMax)} V)'),
                _buildDataRow('Vmp d\'un string à chaud',
                    '${_f(resCouplage!.vmpStringChaud)} V (MPPT mini ${_f(_champAc!.vMpptMin)} V)'),
                _buildDataRow('Courant DC par entrée MPPT',
                    '${_f(resCouplage!.courantParMppt, 1)} A (max ${_f(_champAc!.courantMaxMppt, 1)} A)',
                    isOk: resCouplage!.courantOk),
                _buildDataRow('Rapport DC/AC de l\'onduleur de champ',
                    _f(resCouplage!.ratioDcAc, 2),
                    isOk: resCouplage!.ratioDcAcOk),
                _buildDataRow(
                    'Onduleur de champ / onduleur-chargeur',
                    '${_f(resCouplage!.puissanceOnduleursChampW / 1000, 1)} kW / '
                        '${_f(resOnduleur!.puissanceContinueTotale / 1000, 1)} kW = '
                        '${_f(resCouplage!.ratioChampSurMulti, 2)}',
                    isOk: resCouplage!.ratioMultiOk),
                _buildDataRow('Surplus de midi à absorber',
                    '${_f(resCouplage!.surplusPicW / 1000, 1)} kW (absorbable : ${_f(resCouplage!.absorptionMaxW / 1000, 1)} kW)',
                    isOk: resCouplage!.surplusOk),
                _buildDataRow('Énergie du champ AC / jour',
                    '${_f(resCouplage!.energieAcJourWh / 1000, 1)} kWh'),
                _buildDataRow('Dont consommée directement le jour',
                    '${_f(resCouplage!.energieDirecteJourWh / 1000, 1)} kWh'),
                _buildDataRow('Énergie disponible pour charger la batterie',
                    '${_f(resCouplage!.energieStockableWh / 1000, 1)} kWh (besoin nuit : ${_f(resCouplage!.energieNuitAStockerWh / 1000, 1)} kWh)',
                    isOk: resCouplage!.bilanNuitOk),
                for (final a in resCouplage!.alertes)
                  _buildDataRow('⚠ Alerte', a),
                _buildDataRow('Statut couplage AC',
                    resCouplage!.tousControlesOk ? 'Cohérent' : 'À corriger',
                    isOk: resCouplage!.tousControlesOk, isBold: true),
                _buildDataRow(
                    'Prix de l\'onduleur de champ',
                    _coutOnduleurChamp() > 0
                        ? '${_f(_coutOnduleurChamp())} \$'
                        : 'Prix non renseigné'),
              ]),
              const SizedBox(height: 24),
            ],

            // ==================== 6. RÉGULATEUR MPPT ====================
            _buildInfoCard('6. RÉGULATEUR MPPT', Icons.electrical_services, [
              if (_regulateurInutile)
                _buildDataRow('Remarque',
                    'Aucun module en couplage DC : régulateur non nécessaire'),
              _buildDataRow('Courant de sortie requis I_out ≥ 1,1 × P_pv / V',
                  '${_f(resMppt!.courantMpptRecommande, 1)} A'),
              _buildDataRow('Régulateur retenu',
                  (regulateurFinal!['nom'] ?? '').toString()),
              _buildDataRow('Tension PV max du régulateur',
                  '${_f(resMppt!.tensionMaxMppt)} V'),
              _buildDataRow('Courant max par régulateur',
                  '${_f(resMppt!.courantMaxMppt)} A'),
              _buildDataRow('Courant PV par régulateur',
                  '${_f(resMppt!.courantParMppt, 1)} A'),
              _buildDataRow('Tension mini de fonctionnement',
                  '${_f(resMppt!.tensionMiniMppt)} V'),
              _buildDataRow('Strings en parallèle max par régulateur',
                  '${resMppt!.stringsMaxParMppt}'),
              _buildDataRow('Régulateurs selon le courant de sortie',
                  '${resMppt!.nbParCourant}'),
              _buildDataRow(
                  'Régulateurs selon les strings (${resMppt!.stringsMaxParMppt} max chacun)',
                  '${resMppt!.nbParStrings}'),
              _buildDataRow(
                  'Nombre de régulateurs nécessaires (critère : ${resMppt!.critereLimitant})',
                  '$_nbReg'),
            ]),
            const SizedBox(height: 24),

            // ==================== 7. ONDULEUR ====================
            _buildInfoCard('7. ONDULEUR-CHARGEUR', Icons.power, [
              _buildDataRow(
                  'Onduleur retenu', (onduleurFinal!['nom'] ?? '').toString()),
              _buildDataRow('Tension DC de l\'onduleur',
                  '${_f(_safeDouble(onduleurFinal, 'tension', 0))} V'),
              _buildDataRow('Puissance continue (par onduleur)',
                  '${_f(resOnduleur!.puissanceUnitaireOnduleur)} W'),
              _buildDataRow('Puissance de surcharge (par onduleur)',
                  '${_f(resOnduleur!.puissanceSurchargeOnduleur)} W'),
              _buildDataRow('Rendement', _f(resOnduleur!.rendementOnduleur, 2)),
              _buildDataRow('Courant chargeur max (par onduleur)',
                  '${_f(resOnduleur!.courantChargeurMax)} A'),
              _buildDataRow('Nombre d\'onduleurs nécessaires',
                  '${resOnduleur!.nombreOnduleursNecessaires}'),
              _buildDataRow('Puissance continue totale',
                  '${_f(resOnduleur!.puissanceContinueTotale)} W'),
              _buildDataRow('Tension mini du banc (fin de décharge)',
                  '${_f(resOnduleur!.tensionMiniBanc, 1)} V'),
              _buildDataRow('Courant DC max par onduleur',
                  '${_f(resOnduleur!.courantDcMaxParOnduleur, 1)} A'),
            ]),
            const SizedBox(height: 24),

            // ==================== 8. CÂBLES ET PROTECTIONS ====================
            _buildInfoCard('8. CÂBLES ET PROTECTIONS', Icons.cable, [
              _buildDataRow('Longueurs retenues (aller simple)',
                  'PV ${_f(_longueurPv, 1)} m · Batterie ${_f(_longueurBatterie, 1)} m · AC ${_f(_longueurAc, 1)} m'),
              _buildDataRow(
                  'Fusible batterie (calibre normalisé ≥ 1,25 × I_DC)',
                  '${_f(protections!.calibreFusibleDc)} A'),
              _buildDataRow(
                  'Section batterie ↔ onduleur — critère chute de tension',
                  '${_f(cableBatterie!.sectionMinimaleCalculeeMm2, 2)} mm²'),
              _buildDataRow(
                  'Section batterie ↔ onduleur — critère courant admissible (≥ fusible)',
                  '${_f(cableBatterie!.sectionCourantMm2, 1)} mm² par conducteur'),
              _buildDataRow(
                  'Section batterie ↔ onduleur retenue (par onduleur)',
                  cableBatterie!.libelleSection),
              _buildDataRow('Chute de tension batterie (limite 1 %)',
                  '${_f(cableBatterie!.chuteTensionPourcent, 2)} %'),
              _buildDataRow('Courant de calcul d\'un string I_b = 1,25 × Isc',
                  '${_f(_safeDouble(moduleFinal, 'isc', 0) * 1.25, 2)} A'),
              _buildDataRow(
                  'Section string — critère chute de tension (courant de service Imp)',
                  '${_f(cablePv!.sectionMinimaleCalculeeMm2, 2)} mm²'),
              _buildDataRow('Section string — critère courant admissible',
                  '${_f(cablePv!.sectionCourantMm2, 1)} mm²'),
              _buildDataRow('Section string retenue (câble solaire H1Z2Z2-K)',
                  cablePv!.libelleSection),
              _buildDataRow('Chute de tension PV (limite 1,5 %)',
                  '${_f(cablePv!.chuteTensionPourcent, 2)} %'),
              _buildDataRow(
                  'Fusible gPV par string',
                  resPv!.stringsEnParallele < 3
                      ? 'Non requis (< 3 strings)'
                      : 'Requis'),
              _buildDataRow(
                  'Tension nominale du sectionneur DC (≥ Ns × Voc froid)',
                  '${_f(resPv!.tensionVocFroid * resPv!.modulesEnSerie)} V DC'),
              _buildDataRow(
                  _acTriphase
                      ? 'Courant AC par phase (triphasé) I = S / (3 × 230)'
                      : 'Courant AC de sortie I = S / 230',
                  '${_f(_courantAcSortie(), 2)} A'),
              _buildDataRow('Disjoncteur AC (≥ 1,25 × I)',
                  '${_f(protections!.calibreDisjoncteurAc)} A'),
              _buildDataRow('Section AC — critère chute de tension',
                  '${_f(cableAc!.sectionMinimaleCalculeeMm2, 2)} mm²'),
              _buildDataRow(
                  'Section AC — critère courant admissible (≥ disjoncteur)',
                  '${_f(cableAc!.sectionCourantMm2, 1)} mm²'),
              _buildDataRow('Section AC retenue', cableAc!.libelleSection),
              _buildDataRow('Chute de tension AC',
                  '${_f(cableAc!.chuteTensionPourcent, 2)} %'),
              _buildDataRow('Parafoudres et terre (Guide §9.3)',
                  'Parafoudre DC type 2 (côté PV), parafoudre AC type 2'),
              const SizedBox(height: 16),
              _buildAccessoiresCard(),
            ]),
            const SizedBox(height: 24),

            // ==================== 9. IMPLANTATION ====================
            _buildInfoCard('9. IMPLANTATION ET SURFACE', Icons.home_work, [
              _buildDataRow('Implantation choisie', _implantation),
              _buildDataRow(
                  'Surface des modules', '${_f(surfaceModules, 1)} m²'),
              _buildDataRow('Surface de toiture à prévoir (× 1,2)',
                  '${_f(_surfaceTotale, 1)} m²'),
              _buildDataRow(
                  'Surface au sol (8 m²/kWc)', '${_f(surfaceAuSol, 1)} m²'),
              _buildDataRow('Surface à prévoir selon l\'implantation choisie',
                  '${_f(auSol ? surfaceAuSol : _surfaceTotale, 1)} m²',
                  isBold: true),
              if (longueurModule > 0) ...[
                _buildDataRow(
                    'Hauteur arrière d\'une rangée inclinée h = L × sin β',
                    '${_f(hauteurArriere, 2)} m',
                    comment:
                        'β = ${_f(inclinaison)} °, L = ${_f(longueurModule, 2)} m'),
                _buildDataRow('Pas entre rangées p = L × cos β + h / tan γ',
                    '${_f(pasRangees, 2)} m',
                    comment:
                        'γ = hauteur du soleil au solstice d\'hiver à midi = ${_f(gammaDeg, 1)} °'),
                _buildDataRow('Rapport de couverture GCR = L / p', _f(gcr, 2)),
              ],
              _buildDataRow('Distance minimale à un obstacle',
                  '≈ 2 × hauteur de l\'obstacle (arbre, mur)'),
            ]),
            const SizedBox(height: 24),

            // ==================== 10. GROUPE ÉLECTROGÈNE ====================
            _buildInfoCard('10. GROUPE ÉLECTROGÈNE (hybride avec groupe)',
                Icons.electrical_services, [
              _buildDataRow('Dimensionnement applicable ?',
                  resGroupe!.applicable ? 'Oui' : 'Non applicable',
                  isOk: resGroupe!.applicable),
              if (resGroupe!.applicable) ...[
                _buildDataRow('Courant de charge de la batterie par le groupe',
                    '${_f(resGroupe!.courantChargeBatterie, 1)} A'),
                _buildDataRow('Puissance de charge de la batterie',
                    '${_f(resGroupe!.puissanceChargeBatterie, 2)} kW'),
                _buildDataRow('P_gen ≥ 1,25 × (P_charges + P_charge batterie)',
                    '${_f(resGroupe!.puissanceGenMini1, 2)} kW'),
                _buildDataRow('P_gen ≥ P_surge / 2,5',
                    '${_f(resGroupe!.puissanceGenMini2, 2)} kW'),
                _buildDataRow('Puissance minimale du groupe',
                    '${_f(resGroupe!.puissanceMinimaleGen, 2)} kW',
                    isBold: true),
                _buildDataRow('Charge minimale conseillée',
                    '${_f(resGroupe!.chargeMinimaleConseillee)} %'),
                _buildDataRow('Puissance conseillée du groupe',
                    '${_f(resGroupe!.puissanceConseilleeGen, 2)} kW',
                    isBold: true),
              ] else ...[
                _buildDataRow('Statut',
                    'Système non hybride ou sans groupe → non applicable'),
              ],
            ]),
            const SizedBox(height: 24),

            // ==================== 10 bis. RÉSEAU ====================
            if (_typeSysteme == 'Hybride' && _secours.contains('Réseau')) ...[
              _buildInfoCard(
                  '10 bis. RACCORDEMENT RÉSEAU (hybride)', Icons.grid_3x3, [
                _buildDataRow(
                    'Type de raccordement',
                    _acTriphase
                        ? 'Triphasé 400 V / 50 Hz'
                        : 'Monophasé 230 V / 50 Hz'),
                _buildDataRow('Puissance de raccordement recommandée',
                    '${_f(resEnergie!.totalInstalledPower / 1000 * 1.2, 2)} kVA'),
                _buildDataRow('Disjoncteur de branchement (≥ 1,25 × P / U)',
                    '${_f(resEnergie!.totalInstalledPower / (_acTriphase ? 690 : 230) * 1.25)} A'),
                _buildDataRow('Compteur de production / injection',
                    'Compteur bidirectionnel (si injection autorisée)'),
                _buildDataRow('Protection de découplage (anti-îlotage)',
                    'Relais de découplage intégré à l\'onduleur hybride'),
                _buildDataRow('Mise à la terre du neutre',
                    'Régime TT (obligatoire en RDC)'),
              ]),
              const SizedBox(height: 24),
            ],

            // ==================== 11. BUDGET ====================
            _buildInfoCard('11. BUDGET INDICATIF (USD)', Icons.attach_money, [
              if (_prixCatalogueDisponible()) ...[
                _buildDataRow('Modules PV',
                    '${_f(_calculerCout('Panneaux solaires', resPv!.nombreModules))} \$'),
                _buildDataRow('Batteries',
                    '${_f(_calculerCout('Batteries', resBatterie!.totalUnites))} \$'),
                _buildDataRow('Régulateurs MPPT',
                    '${_f(_calculerCout('Régulateurs', _nbReg))} \$'),
                _buildDataRow('Onduleurs',
                    '${_f(_calculerCout('Onduleurs', resOnduleur!.nombreOnduleursNecessaires))} \$'),
                if (resCouplage != null)
                  _buildDataRow(
                      'Onduleur de champ', '${_f(_coutOnduleurChamp())} \$'),
                _buildDataRow('Sous-total équipements',
                    '${_f(_calculerSousTotalEquipements())} \$',
                    isBold: true),
                _buildDataRow(
                    _accessoiresChiffres()
                        ? 'Câbles, protections et accessoires (catalogue)'
                        : 'Câbles + protections (estimé 5%)',
                    '${_f(_budgetCables())} \$'),
                _buildDataRow('Installation + logistique (estimé 15%)',
                    '${_f(_calculerSousTotalEquipements() * 0.15)} \$'),
                _buildDataRow('TOTAL INDICATIF', '${_f(_budgetTotal())} \$',
                    isBold: true),
                _buildDataRow(
                    'Coût par Wc installé',
                    resPv!.puissancePvInstallee > 0
                        ? '${_f(_budgetTotal() / resPv!.puissancePvInstallee, 2)} \$/Wc'
                        : '- \$/Wc'),
              ] else ...[
                _buildDataRow('Statut',
                    'Renseignez les prix dans le Catalogue pour activer le budget',
                    isOk: false),
                _buildDataRow('Astuce',
                    'Ajoutez un champ "prix" à chaque composant du catalogue.'),
              ],
            ]),
            const SizedBox(height: 24),

            // ==================== 12. CALCULS INTERMÉDIAIRES ====================
            _buildTableauIntermediaireCard(),
            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  Widget _buildEcranErreur() {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(_mobile(context) ? 12.0 : 24.0),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.red.shade200, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline,
                      color: Colors.red.shade700, size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _erreur!,
                      style: TextStyle(
                          color: Colors.red.shade900,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          height: 1.4),
                    ),
                  ),
                ],
              ),
              if (_suggestionComposant != null) ...[
                const SizedBox(height: 24),
                const Divider(color: Colors.grey),
                const SizedBox(height: 16),
                const Text(
                  'Voici le composant que vous devez ajouter dans la page Catalogue :',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F9FA),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          'assets/images/${_suggestionComposant!['image']}',
                          width: 70,
                          height: 70,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 70,
                              height: 70,
                              color: Colors.grey.shade200,
                              child: const Icon(Icons.broken_image,
                                  color: Colors.grey),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildDataRow(
                                'Catégorie', _suggestionComposant!['type']),
                            _buildDataRow('Nom de l\'équipement',
                                _suggestionComposant!['nom']),
                            if (_suggestionComposant!['type'] ==
                                'Régulateur') ...[
                              _buildDataRow('Courant sortie (A)',
                                  _suggestionComposant!['courant']),
                              _buildDataRow('Tension PV max (V)',
                                  _suggestionComposant!['vMpptMax']),
                            ],
                            if (_suggestionComposant!['type'] ==
                                'Onduleur') ...[
                              _buildDataRow('Puissance (W)',
                                  _suggestionComposant!['puissance']),
                            ],
                            if (_suggestionComposant!['type'] ==
                                    'Panneau Solaire' ||
                                _suggestionComposant!['type'] ==
                                    'Panneau Solaire (Alerte)') ...[
                              _buildDataRow('Puissance (Wc)',
                                  _suggestionComposant!['puissance']),
                            ],
                            if (_suggestionComposant!['type'] == 'Batterie' ||
                                _suggestionComposant!['type'] ==
                                    'Batterie (Alerte)') ...[
                              _buildDataRow('Capacité (Ah)',
                                  _suggestionComposant!['capacite']),
                            ],
                            _buildDataRow('Tension bus (V)',
                                _suggestionComposant!['tension']),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _executerCalculsAvecAuto,
                    icon: const Icon(Icons.refresh),
                    label: const Text('J\'ai ajouté le composant, recalculer',
                        style: TextStyle(fontSize: 15)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A5F),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _executerCalculsAvecAuto,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Recalculer'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SIMULATION
  // ============================================================
  bool _donneesSimulationPretes() =>
      resPv != null &&
      resBatterie != null &&
      resMppt != null &&
      resOnduleur != null &&
      resEnergie != null &&
      _site != null;

  ModeSysteme _modeSimulationInitial() {
    if (_typeSysteme != 'Hybride') return ModeSysteme.autonome;
    if (_secours == 'Réseau + groupe') return ModeSysteme.hybrideReseauGroupe;
    if (_secours == 'Groupe') return ModeSysteme.hybrideGroupe;
    if (_secours == 'Réseau') return ModeSysteme.hybrideReseau;
    return ModeSysteme.autonome;
  }

  String _libelleMode(ModeSysteme m) {
    switch (m) {
      case ModeSysteme.autonome:
        return 'Autonome';
      case ModeSysteme.hybrideReseau:
        return 'Hybride + reseau';
      case ModeSysteme.hybrideGroupe:
        return 'Hybride + groupe';
      case ModeSysteme.hybrideReseauGroupe:
        return 'Hybride + reseau + groupe';
    }
  }

  /// Rapport PSH critique / PSH moyen, borné entre 0,3 et 1
  double _facteurPireCas() {
    if (_site == null) return 0.8;
    final double pshMoyen = _site!.pshMoyen;
    final double pshCrit =
        _safeDouble(_villeInfo, 'pshCritique', _site!.pshDefavorable);
    return pshMoyen > 0 ? (pshCrit / pshMoyen).clamp(0.3, 1.0).toDouble() : 0.8;
  }

  /// Couplage AC : part du champ raccordée à un onduleur réseau, avec
  /// l'onduleur choisi dans le catalogue (catégorie « Onduleurs réseau »).
  Map<String, dynamic> _couplageAc() {
    final double total = resPv?.puissancePvInstallee ?? 0.0;
    final Map<String, dynamic> aucun = {
      'pvDcWc': total,
      'pvAcWc': 0.0,
      'champW': 0.0,
      'rendement': 0.98,
      'entree': false,
    };
    if (resPv == null) return aucun;

    final params = _safeReadMap('parametres') ?? {};
    double part = _safeDouble(params, 'partPvAc', 0); // ← clé à adapter
    if (part > 1) part /= 100;
    part = part.clamp(0.0, 1.0).toDouble();
    if (part <= 0) return aucun;

    final List<dynamic> cat = _box.get('catalogue', defaultValue: []);
    final reseau = cat
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((e) =>
            e['categorie'] == 'Onduleurs réseau' &&
            _safeDouble(e, 'puissanceAcW', 0) > 0)
        .toList()
      ..sort((a, b) => _safeDouble(a, 'puissanceAcW', 0)
          .compareTo(_safeDouble(b, 'puissanceAcW', 0)));
    if (reseau.isEmpty) return aucun;

    final double pvAc = total * part;
    Map<String, dynamic>? choisi;
    final String nom = (params['onduleurReseau'] ?? 'Auto').toString();
    if (nom != 'Auto') {
      for (final o in reseau) {
        if (o['nom'] == nom) choisi = o;
      }
    }
    // Auto : le plus petit modèle qui couvre la puissance AC (ratio DC/AC 1,2)
    choisi ??= reseau.firstWhere(
        (o) => _safeDouble(o, 'puissanceAcW', 0) >= pvAc / 1.2,
        orElse: () => reseau.last);

    final double pUnit = _safeDouble(choisi, 'puissanceAcW', 0);
    int nb = (pvAc / 1.2 / pUnit).ceil();
    if (nb < 1) nb = 1;

    return {
      'pvDcWc': total - pvAc,
      'pvAcWc': pvAc,
      'champW': pUnit * nb,
      'rendement': _safeDouble(choisi, 'rendement', 0.98),
      'entree': params['pvAcSurEntreeAc'] == true, // ← clé à adapter
    };
  }

  /// PSH mensuels (12 valeurs) si la table des villes les fournit
  List<double>? _pshMensuel() {
    final v = _villeInfo['pshMensuel'];
    if (v is List && v.length == 12) {
      final l =
          v.map((e) => (VillesService.nombre(e) ?? 0.0).toDouble()).toList();
      if (l.every((x) => x > 0)) return l;
    }
    return null;
  }

  SimConfig _configSimulation(
      ModeSysteme mode, int jours, double scenario, int heuresReseau) {
    final ac = _couplageAc();
    final double groupeW = (resGroupe != null && resGroupe!.applicable)
        ? resGroupe!.puissanceConseilleeGen * 1000
        : resOnduleur!.puissanceContinueTotale;
    final double chargeurW = resOnduleur!.courantChargeurMax *
        resOnduleur!.nombreOnduleursNecessaires *
        _tensionBus;
    return SimConfig(
      mode: mode,
      technoBatterie: _techno,
      puissancePvWc: ac['pvDcWc'] as double,
      capaciteBatterieWh: resBatterie!.capaciteInstalleeWh,
      tensionBus: _tensionBus,
      puissanceOnduleurW: resOnduleur!.puissanceContinueTotale,
      rendementOnduleur: _rendementOnduleurReel,
      courantMaxMpptA: resMppt!.courantMaxMppt * resMppt!.nombreMpptNecessaires,
      prChampPv: _pr,
      dureeVieAns: resBatterie!.dureeVieIndicative,
      chargeJourWh: resEnergie!.totalEnergyDay,
      chargeNuitWh: resEnergie!.totalEnergyNight,
      pshMoyen: _site!.pshMoyen,
      pshMensuel: _pshMensuel(),
      facteurScenario: scenario,
      nbJours: jours,
      reseauHeuresParJour: heuresReseau,
      reseauHeureDebut: _reseauDebut,
      groupePuissanceW: groupeW,
      chargeurMaxW: chargeurW,
      puissancePvAcWc: ac['pvAcWc'] as double,
      puissanceOnduleurChampW: ac['champW'] as double,
      rendementOnduleurChamp: ac['rendement'] as double,
      chargeurAcMaxW: chargeurW,
      pvAcSurEntreeAc: ac['entree'] as bool,
    );
  }

  void _ouvrirSimulation(BuildContext context) {
    if (!_donneesSimulationPretes()) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Calculez d\'abord le dimensionnement.')));
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SimulationPage(
        nomSite: _site!.nom,
        construire: _configSimulation,
        facteurPireCas: _facteurPireCas(),
        modeInitial: _modeSimulationInitial(),
        heuresReseauInitiales: _reseauHeures,
      ),
    ));
  }

  /// Deux simulations d'un an (météo moyenne, puis pire cas) pour le PDF
  List<SimulationRapport> _simulationsPourPdf() {
    if (!_donneesSimulationPretes()) return [];
    try {
      final mode = _modeSimulationInitial();
      final scenarios = <String, double>{
        'Meteo moyenne': 1.0,
        'Mauvaise meteo (pire cas)': _facteurPireCas(),
      };
      final out = <SimulationRapport>[];
      scenarios.forEach((nom, facteur) {
        final r = SimulationEngine.lancer(
            _configSimulation(mode, 365, facteur, _reseauHeures));
        out.add(SimulationRapport(
          scenario: nom,
          mode: _libelleMode(mode),
          jours: 365,
          tauxServi: r.tauxServi,
          tauxSolaire: r.tauxSolaire,
          probabiliteCoupure: r.probabiliteCoupure,
          heuresCoupure: r.heuresCoupure,
          joursBatterieMin: r.joursSocMin,
          nonServiKwh: r.nonServiWh / 1000,
          pertePvKwh: r.pertePvWh / 1000,
          cycles: r.cyclesEquivalents,
          capaciteFinalePct: r.capaciteNominaleWh > 0
              ? 100 * r.capaciteFinaleWh / r.capaciteNominaleWh
              : 0,
          reseauKwh: r.reseauWh / 1000,
          groupeHeures: r.groupeHeures,
          carburantL: r.carburantL,
        ));
      });
      return out;
    } catch (e) {
      debugPrint('Simulation PDF impossible : $e');
      return [];
    }
  }

  // ============================================================
  // WIDGETS PERSONNALISÉS
  // ============================================================
  Widget _buildHeaderCard(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: const [
            Icon(Icons.analytics, size: 40, color: Color(0xFF1E3A5F)),
            SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Résultats du dimensionnement',
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E3A5F))),
                  Text('Tout est calculé automatiquement.',
                      style: TextStyle(
                          fontSize: 13,
                          color: Colors.black54,
                          fontStyle: FontStyle.italic)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () async {
              try {
                final rapport = _construireRapport();
                await PdfService.genererRapport(rapport);
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(
                    content: Text('Erreur PDF : $e'),
                    backgroundColor: Colors.red));
              }
            },
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Exporter en PDF'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A5F),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _ouvrirSimulation(context),
            icon: const Icon(Icons.timeline),
            label: const Text('Simuler le comportement du système'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF1E3A5F),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard(String title, IconData icon, List<Widget> children) {
    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(_mobile(context) ? 8.0 : 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xFF1E3A5F), size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(title,
                      style: TextStyle(
                          fontSize: _mobile(context) ? 15 : 18,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF1E3A5F))),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(thickness: 1),
            ),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildExplicationIA(BuildContext context) {
    return _buildInfoCard('EXPLICATION DE L\'INSTALLATION', Icons.smart_toy, [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.blue.shade200),
        ),
        child: _isLoadingIA
            ? const Center(child: CircularProgressIndicator())
            : Text(
                _explicationIA,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Colors.black87,
                ),
              ),
      ),
      const SizedBox(height: 12),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _isLoadingIA
              ? null
              : () async {
                  setState(() => _isLoadingIA = true);
                  String text;
                  try {
                    text = await AiService.expliquerResultats(
                      puissancePv: resPv?.puissancePvInstallee ?? 0,
                      capaciteBatterie: resBatterie?.capaciteInstalleeWh ?? 0,
                      autonomie: resBatterie?.autonomieReelleJours ?? 0,
                      ville: _site?.nom ?? 'Inconnue',
                      typeSysteme: _typeSysteme,
                      secours: _secours,
                      groupeApplicable: resGroupe?.applicable ?? false,
                      puissanceGroupe: resGroupe?.puissanceConseilleeGen ?? 0,
                      reseauApplicable: _typeSysteme == 'Hybride' &&
                          _secours.contains('Réseau'),
                      nombrePanneaux: resPv?.nombreModules ?? 0,
                      typePanneau:
                          (moduleFinal?['nom'] ?? 'Standard').toString(),
                      typeBatterie:
                          (batterieFinale?['nom'] ?? 'Standard').toString(),
                      typeOnduleur:
                          (onduleurFinal?['nom'] ?? 'Standard').toString(),
                      tensionBus: _tensionBus,
                    );
                  } catch (e) {
                    text = 'Explication indisponible (connexion ?). '
                        'Réessayez plus tard.';
                  }
                  if (!mounted) return;
                  setState(() {
                    _explicationIA = text;
                    _isLoadingIA = false;
                  });
                },
          icon: const Icon(Icons.auto_awesome),
          label: const Text('Générer l\'explication avec l\'IA'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1E3A5F),
            foregroundColor: Colors.white,
          ),
        ),
      ),
    ]);
  }

  // ============================================================
  // CARTE UNIQUE : OPTIMISATIONS + SOLUTION OPTIMALE + CHOIX ONDULEUR
  // ============================================================
  Widget _ligneOptimisation(Optimisation opt) {
    final Color fond;
    final Color texte;
    final IconData icone;
    switch (opt.niveau) {
      case 'critical':
        fond = const Color(0xFFFFEBEE);
        texte = Colors.red.shade900;
        icone = Icons.error;
        break;
      case 'warning':
        fond = const Color(0xFFFFF3E0);
        texte = Colors.orange.shade900;
        icone = Icons.warning;
        break;
      default:
        fond = const Color(0xFFE3F2FD);
        texte = Colors.blue.shade900;
        icone = Icons.info;
    }
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: texte.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, color: texte, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(opt.titre,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: texte,
                        fontSize: 13)),
                const SizedBox(height: 2),
                Text(opt.description,
                    style:
                        const TextStyle(fontSize: 12, color: Colors.black87)),
                if (opt.actionRecommandee != null) ...[
                  const SizedBox(height: 4),
                  Text('💡 ${opt.actionRecommandee}',
                      style: const TextStyle(
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                          color: Colors.black54)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptimisationCompleteCard() {
    final crit = _optimisations.where((o) => o.niveau == 'critical').toList();
    final warn = _optimisations.where((o) => o.niveau == 'warning').toList();
    final info = _optimisations
        .where((o) => o.niveau != 'critical' && o.niveau != 'warning')
        .toList();
    final prioritaires = [...crit, ...warn];

    return _buildInfoCard('OPTIMISATIONS ET SOLUTION OPTIMALE', Icons.eco, [
      _buildDataRow(
          'Bilan',
          prioritaires.isEmpty
              ? 'Aucune alerte'
              : '${crit.length} critique(s) · ${warn.length} avertissement(s)',
          isBold: true),
      if (prioritaires.isEmpty)
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text('Votre dimensionnement respecte les critères du guide.',
              style: TextStyle(fontSize: 12, color: Colors.black54)),
        ),
      ...prioritaires.map(_ligneOptimisation),
      if (info.isNotEmpty)
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text('${info.length} conseil(s) complémentaire(s)',
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          children: info.map(_ligneOptimisation).toList(),
        ),
      const Divider(height: 24),
      const Text('Solution optimisée (actuel → optimisé)',
          style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Color(0xFF2E7D32))),
      const SizedBox(height: 4),
      _buildDataRow('Panneaux solaires',
          '${resPv!.nombreModules} → ${(resPv!.nombreModules * 0.8).ceil()}',
          comment:
              'Hypothèse : -20 % de besoin (LED, réduction du gaspillage)'),
      _buildDataRow('Batteries',
          '${resBatterie!.totalUnites} → ${(resBatterie!.totalUnites * 0.85).ceil()} unités',
          comment:
              '${_f(resBatterie!.capaciteInstalleeWh / 1000, 1)} kWh → ${_f(resBatterie!.capaciteInstalleeWh / 1000 * 0.85, 1)} kWh (hypothèse -15 %)'),
      _buildDataRow('Onduleur (puissance continue)',
          '${_f(resOnduleur!.puissanceContinueTotale)} W → ${_f(_puissanceOnduleurOptimisee())} W',
          comment:
              'Minimum : P simultanée + 10 %, démarrage couvert par la surcharge'),
      _buildDataRow('Régulateurs MPPT', '$_nbReg → ${(_nbReg * 0.8).ceil()}'),
      if (_prixCatalogueDisponible())
        _buildDataRow('Budget équipements',
            '${_f(_calculerSousTotalEquipements())} \$ → ${_f(_calculerSousTotalEquipements() * 0.8)} \$',
            comment:
                'Économie estimée : ${_f(_calculerSousTotalEquipements() * 0.2)} \$'),
      const Divider(height: 24),
      ExpansionTile(
        initiallyExpanded: true,
        tilePadding: EdgeInsets.zero,
        title: const Text('Choix de l\'onduleur : besoin et compromis',
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xFF1E3A5F))),
        children: _buildChoixOnduleurContenu(),
      ),
    ]);
  }

  /// Évalue un onduleur du catalogue par rapport au besoin
  Map<String, dynamic> _evalOnduleur(Map<String, dynamic> o) {
    final double pSim = resEnergie!.totalInstalledPower * _sim;
    final double pCont = pSim * 1.10;
    final double pic = resEnergie!.powerForInverter;
    final double p = _safeDouble(o, 'puissance', 0);
    double surch = _safeDouble(o, 'surchargeMax', 2.0);
    if (surch < 1.0) surch = 1.0;

    final int nbCont = p > 0 ? (pCont / p).ceil() : 99;
    final int nbPic = p > 0 ? (pic / (p * surch)).ceil() : 99;
    int nb = nbCont > nbPic ? nbCont : nbPic;
    if (nb < 1) nb = 1;

    final double total = nb * p;
    final double marge = pSim > 0 ? (total / pSim - 1) * 100 : 0;
    final double capacitePic = total * surch;
    final double prix = _safePrix(o) * nb;

    final List<String> avantages = [];
    final List<String> inconvenients = [];

    if (nb == 1) {
      avantages
          .add('Un seul appareil : câblage simple, pas de mise en parallèle.');
    } else {
      inconvenients.add(
          '$nb onduleurs en parallèle : câblage plus complexe, le modèle doit autoriser le couplage.');
    }
    if (marge < 15) {
      avantages.add('Coût et consommation à vide réduits.');
      inconvenients.add(
          'Marge de seulement ${marge.toStringAsFixed(0)} % : tout appareil ajouté obligera à changer d\'onduleur.');
    } else if (marge <= 60) {
      avantages.add(
          'Marge de ${marge.toStringAsFixed(0)} % : ajout de quelques appareils possible.');
    } else {
      avantages.add(
          'Grande marge (${marge.toStringAsFixed(0)} %) pour agrandir l\'installation.');
      inconvenients.add(
          'Surdimensionné : coût plus élevé et rendement plus faible à faible charge.');
    }
    final double margePic = pic > 0 ? (capacitePic / pic - 1) * 100 : 0;
    if (margePic < 20) {
      inconvenients.add(
          'Pointe de démarrage juste couverte (${capacitePic.toStringAsFixed(0)} W pour ${pic.toStringAsFixed(0)} W).');
    } else {
      avantages.add(
          'Démarrage bien couvert (${capacitePic.toStringAsFixed(0)} W de pointe).');
    }
    if (prix > 0) {
      avantages.add('Coût estimé : ${prix.toStringAsFixed(0)} \$.');
    }

    return {
      'onduleur': o,
      'nb': nb,
      'total': total,
      'capacitePic': capacitePic,
      'avantages': avantages,
      'inconvenients': inconvenients,
    };
  }

  /// Onduleurs du catalogue compatibles avec le bus, triés du plus
  /// économe (moins d'appareils, puis moins de puissance) au plus gros.
  List<Map<String, dynamic>> _evaluationsOnduleurs() {
    if (resEnergie == null) return [];
    final List<dynamic> catalogue = _box.get('catalogue', defaultValue: []);
    final evals = catalogue
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((e) =>
            e['categorie'] == 'Onduleurs' &&
            _safeDouble(e, 'puissance', 0) > 0 &&
            tensionNominale(_safeDouble(e, 'tension', 0.0)) == _tensionBus)
        .map(_evalOnduleur)
        .toList();
    evals.sort((a, b) {
      final c = (a['nb'] as int).compareTo(b['nb'] as int);
      return c != 0
          ? c
          : (a['total'] as double).compareTo(b['total'] as double);
    });
    return evals;
  }

  Future<void> _choisirOnduleur(Map<String, dynamic>? o) async {
    if (o == null) {
      await _box.put('onduleur_choisi', {'nom': 'Auto'});
    } else {
      await _box.put('onduleur_choisi', {'nom': o['nom'], 'details': o});
    }
    if (!mounted) return;
    _executerCalculsAvecAuto();
  }

  List<Widget> _buildChoixOnduleurContenu() {
    if (resEnergie == null || resOnduleur == null || onduleurFinal == null) {
      return [];
    }
    final double pSim = resEnergie!.totalInstalledPower * _sim;
    final double pCont = pSim * 1.10;
    final double pic = resEnergie!.powerForInverter;

    final evals = _evaluationsOnduleurs();
    if (evals.isEmpty) return [];
    final minimum = evals.first['onduleur'] as Map<String, dynamic>;

    final saved = _safeReadMap('onduleur_choisi');
    final bool auto = saved == null || saved['nom'] == 'Auto';
    final String nomActuel = (onduleurFinal!['nom'] ?? '').toString();

    final actuel = evals
        .where((e) => (e['onduleur'] as Map)['nom'].toString() == nomActuel);
    final bool ecart = actuel.isNotEmpty &&
        (actuel.first['nb'] as int) != resOnduleur!.nombreOnduleursNecessaires;

    Widget option(
        {required String titre,
        required bool choisi,
        required VoidCallback onTap,
        String? detail,
        List<String> av = const [],
        List<String> inc = const []}) {
      return InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: choisi ? const Color(0xFFE8F5E9) : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: choisi ? const Color(0xFF4CAF50) : Colors.black12,
                width: choisi ? 2 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titre,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14)),
              if (detail != null) ...[
                const SizedBox(height: 4),
                Text(detail,
                    style:
                        const TextStyle(fontSize: 12, color: Colors.black54)),
              ],
              if (av.isNotEmpty || inc.isNotEmpty) const SizedBox(height: 6),
              ...av.map(
                  (t) => Text('✅ $t', style: const TextStyle(fontSize: 12))),
              ...inc.map(
                  (t) => Text('⚠️ $t', style: const TextStyle(fontSize: 12))),
            ],
          ),
        ),
      );
    }

    return [
      _buildDataRow('Puissance continue requise (P simultanée × 1,10)',
          '${_f(pSim)} × 1,10 = ${_f(pCont)} W'),
      _buildDataRow(
          'Pointe de démarrage (P simultanée + surcharge)', '${_f(pic)} W',
          comment:
              'Couverte par la surcharge de l\'onduleur (surchargeMax), pas par la puissance continue.'),
      _buildDataRow(
          'Minimum recommandé', '${evals.first['nb']} × ${minimum['nom']}',
          isBold: true),
      if (ecart)
        _buildDataRow('Attention',
            'Le calcul principal retient ${resOnduleur!.nombreOnduleursNecessaires} onduleur(s) pour $nomActuel : il applique des marges supplémentaires.'),
      const SizedBox(height: 8),
      const Text('Cliquez pour choisir selon la puissance continue :',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      const SizedBox(height: 8),
      option(
          titre: 'Auto (choix du logiciel)${auto ? '  ✔' : ''}',
          choisi: auto,
          onTap: () => _choisirOnduleur(null)),
      ...evals.map((ev) {
        final o = ev['onduleur'] as Map<String, dynamic>;
        final bool choisi = !auto && o['nom'].toString() == nomActuel;
        final bool estMin = identical(o, minimum);
        return option(
          titre:
              '${ev['nb']} × ${o['nom']}${estMin ? '  (minimum)' : ''}${choisi ? '  ✔' : ''}',
          choisi: choisi,
          onTap: () => _choisirOnduleur(o),
          detail:
              'Continu : ${_f(ev['total'] as double)} W (besoin ${_f(pCont)} W) · Pointe : ${_f(ev['capacitePic'] as double)} W (besoin ${_f(pic)} W)',
          av: (ev['avantages'] as List).cast<String>(),
          inc: (ev['inconvenients'] as List).cast<String>(),
        );
      }),
    ];
  }

  Widget _buildTableauIntermediaireCard() {
    final tableau = _calculerTableauIntermediaire();

    Widget cellule(String t, double w,
            {bool entete = false, bool gras = false}) =>
        SizedBox(
          width: w,
          child: Text(t,
              style: TextStyle(
                  color: entete ? Colors.white : Colors.black87,
                  fontWeight:
                      (entete || gras) ? FontWeight.bold : FontWeight.normal,
                  fontSize: 13)),
        );

    return _buildInfoCard(
        '12. CALCULS INTERMÉDIAIRES — modules en série', Icons.table_chart, [
      if (tableau.isEmpty)
        const Center(
            child: Text('Complétez les données pour afficher le tableau.'))
      else ...[
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                decoration: BoxDecoration(
                    color: const Color(0xFF2C3E50),
                    borderRadius: BorderRadius.circular(4)),
                child: Row(
                  children: [
                    cellule('Ns testé', 60, entete: true),
                    cellule('Faisable', 80, entete: true),
                    cellule('Modules', 90, entete: true),
                    cellule('Np (strings)', 100, entete: true),
                    cellule('Puissance (Wc)', 120, entete: true),
                  ],
                ),
              ),
              ...tableau.map((row) {
                final bool faisable = row['faisable'] == 1;
                final int ns = row['ns'] as int;
                return Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                  decoration: BoxDecoration(
                    color: faisable
                        ? (ns % 2 == 0 ? Colors.white : const Color(0xFFF8F9FA))
                        : Colors.red.withValues(alpha: 0.1),
                    border:
                        const Border(bottom: BorderSide(color: Colors.black12)),
                  ),
                  child: Row(
                    children: [
                      cellule('$ns', 60, gras: true),
                      SizedBox(
                          width: 80,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Icon(
                                faisable ? Icons.check_circle : Icons.cancel,
                                color: faisable ? Colors.green : Colors.red,
                                size: 18),
                          )),
                      cellule(
                          faisable ? '${row['nbModulesArrondi']}' : '-', 90),
                      cellule(
                          faisable ? '${row['stringsParallele']}' : '-', 100),
                      cellule(
                          faisable ? _f(row['puissanceInstallee'] as num) : '-',
                          120),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Ns = modules en série, Np = strings en parallèle.',
          style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
        ),
      ],
    ]);
  }

  Widget _buildDataRow(String label, String value,
      {bool isOk = false, bool isBold = false, String? comment}) {
    final bool badge =
        label == 'Statut global des contrôles' || label == 'STATUT GLOBAL';
    final bool mobile = _mobile(context);

    final TextStyle labelStyle = TextStyle(
        fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
        fontSize: mobile ? 13 : 14,
        color: Colors.black87);
    final TextStyle valueStyle = TextStyle(
        fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
        fontSize: mobile ? 13 : 14,
        color: isBold ? const Color(0xFF1E3A5F) : Colors.black87);

    Widget ligne;
    if (badge) {
      ligne = Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: Text(label, style: labelStyle)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isOk ? Colors.green : Colors.orange,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12)),
          ),
        ],
      );
    } else {
      ligne = LayoutBuilder(builder: (ctx, c) {
        final bool etroit = c.maxWidth < 480;
        if (etroit) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: labelStyle),
              if (value.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(value, style: valueStyle),
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(label, style: labelStyle)),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: c.maxWidth * 0.5),
              child: Text(value, style: valueStyle, textAlign: TextAlign.right),
            ),
          ],
        );
      });
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ligne,
          if (comment != null) ...[
            const SizedBox(height: 2),
            Text(comment,
                style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                    fontStyle: FontStyle.italic)),
          ],
          const Divider(height: 12, thickness: 0.5),
        ],
      ),
    );
  }

  Widget _buildDataRowWithImage(String label, String value, String imagePath) {
    final bool mobile = _mobile(context);
    final TextStyle labelStyle =
        TextStyle(color: Colors.black87, fontSize: mobile ? 13 : 14);
    final TextStyle valueStyle = TextStyle(
        fontWeight: FontWeight.w500,
        color: Colors.black87,
        fontSize: mobile ? 13 : 14);

    final Widget image = ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.asset(
        imagePath,
        width: 40,
        height: 40,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          width: 40,
          height: 40,
          color: Colors.grey.shade200,
          child: const Icon(Icons.broken_image, color: Colors.grey, size: 20),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(builder: (ctx, c) {
            final bool etroit = c.maxWidth < 480;
            if (etroit) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  image,
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: labelStyle),
                        const SizedBox(height: 2),
                        Text(value, style: valueStyle),
                      ],
                    ),
                  ),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                image,
                const SizedBox(width: 12),
                Expanded(child: Text(label, style: labelStyle)),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: c.maxWidth * 0.5),
                  child: Text(value,
                      style: valueStyle, textAlign: TextAlign.right),
                ),
              ],
            );
          }),
          const Divider(height: 12, thickness: 0.5),
        ],
      ),
    );
  }

  Widget _buildAccessoiresCard() {
    final besoins = _besoinsAccessoires();
    final manquants = besoins.where((b) => b.produit == null).toList();

    String valeur(AccessoireBesoin b) {
      final q = b.unite == 'm' ? _f(b.quantite, 1) : _f(b.quantite);
      if (b.produit == null) return '$q ${b.unite} — absent du catalogue';
      if (b.prixUnitaire <= 0) return '$q ${b.unite} — prix non renseigné';
      return '$q ${b.unite} × ${_f(b.prixUnitaire, 2)} \$ = ${_f(b.cout)} \$';
    }

    return _buildInfoCard(
        'ACCESSOIRES ET MATÉRIEL DE RACCORDEMENT', Icons.handyman, [
      ...besoins.map((b) => _buildDataRow(b.designation, valeur(b),
          comment: b.note.isEmpty ? null : b.note)),
      _buildDataRow(
          'Total accessoires chiffrés', '${_f(_coutAccessoires())} \$',
          isBold: true),
      if (manquants.isNotEmpty)
        _buildDataRow('Statut',
            '${manquants.length} accessoire(s) à ajouter dans le Catalogue (catégorie Accessoires)',
            isOk: false),
    ]);
  }
}
