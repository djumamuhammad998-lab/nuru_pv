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
import '../../core/services/pdf_service.dart';
import '../../core/services/ai_service.dart';
import '../../core/constants/calc_constants.dart';
import '../../core/services/villes_service.dart';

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

  double _longueurPv = 7.0;
  double _longueurBatterie = 1.5;
  double _longueurAc = 1.0;

  double _rendementOnduleurReel = 0.88;
  double _surchargeMaxOnduleurReel = 2.0;

  bool _isLoading = true;
  String? _erreur;
  Map<String, dynamic>? _suggestionComposant;
  List<Optimisation> _optimisations = [];

  @override
  void initState() {
    super.initState();
    _box = Hive.box('nuru_db_v2');
    _executerCalculsAvecAuto();
  }

  // ============================================================
  // ADAPTATION ANDROID / PETITS ÉCRANS
  // ============================================================
  /// Vrai sur téléphone (largeur < 600 px) : marges réduites et
  /// lignes de données empilées (libellé au-dessus de la valeur).
  bool _mobile(BuildContext context) => MediaQuery.of(context).size.width < 600;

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
    if (val is String) return double.tryParse(val) ?? defaultValue;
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
      double hJour = (e['heuresJour'] as num?)?.toDouble() ?? 0.0;
      double hNuit = (e['heuresNuit'] as num?)?.toDouble() ?? 0.0;
      if ((hJour + hNuit) > 24) return false;
      double puissance =
          (e['puissancePerso'] ?? e['puissanceBiblio'] as num?)?.toDouble() ??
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

  bool _statutGlobalOk() {
    if (resEnergie == null || resPv == null || resBatterie == null) {
      return false;
    }
    if (resMppt == null || resOnduleur == null) return false;
    return _chargesValides() &&
        _siteValide() &&
        _moduleValide() &&
        _batterieCompatibleBus() &&
        _tauxCouverture >= 100 &&
        resOnduleur!.surchargeOk &&
        resOnduleur!.tensionOk &&
        !resPv!.alerteTension &&
        (batterieFinale?['technologie'] ?? '').toString().toLowerCase() ==
            _techno.toLowerCase() &&
        resMppt!.tensionEntreeOk;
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

  double _calculerSousTotalEquipements() {
    if (resPv == null || resBatterie == null) return 0.0;
    if (resMppt == null || resOnduleur == null) return 0.0;
    return _calculerCout('Panneaux solaires', resPv!.nombreModules) +
        _calculerCout('Batteries', resBatterie!.totalUnites) +
        _calculerCout('Régulateurs', resMppt!.nombreMpptNecessaires) +
        _calculerCout('Onduleurs', resOnduleur!.nombreOnduleursNecessaires);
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
      double puissanceP = _safeDouble(p, 'puissance', 0);
      if (puissanceP <= 0) continue;
      int nombreNecessaire = (puissanceCible / puissanceP).ceil();
      if (nombreNecessaire < 1) nombreNecessaire = 1;
      double puissanceInstallee = nombreNecessaire * puissanceP;
      double ecartPuissance = puissanceInstallee - puissanceCible;
      double penaliteModules =
          nombreNecessaire > 20 ? (nombreNecessaire - 20) * 50 : 0;
      double score = ecartPuissance + penaliteModules;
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
      double capaciteUnitaire = _safeDouble(b, 'capacite', 0);
      if (capaciteUnitaire <= 0) continue;
      int branchesNecessaires = (capaciteCibleAh / capaciteUnitaire).ceil();
      if (branchesNecessaires < 1) branchesNecessaires = 1;
      double capaciteInstallee = branchesNecessaires * capaciteUnitaire;
      // Énergie installée en trop, avec une pénalité par unité
      final int serie =
          (tensionBus / tensionNominale(_safeDouble(b, 'tension', 12))).round();
      double ecart = (capaciteInstallee - capaciteCibleAh) * tensionBus +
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
    // Le moins d'appareils possible, puis le moins de courant inutilisé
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

    // Le plus petit qui suffit seul, sinon le plus gros (mis en parallèle)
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

  List<AccessoireBesoin> _besoinsAccessoires() {
    if (resPv == null ||
        resBatterie == null ||
        resMppt == null ||
        resOnduleur == null ||
        cablePv == null ||
        cableBatterie == null) {
      return [];
    }

    final int strings = resPv!.stringsEnParallele;
    final int modules = resPv!.nombreModules;
    final int nbMppt = resMppt!.nombreMpptNecessaires;
    final int nbOnd = resOnduleur!.nombreOnduleursNecessaires;
    final int unites = resBatterie!.totalUnites;
    final int branches = resBatterie!.branchesEnParallele;
    final bool reseau =
        _typeSysteme == 'Hybride' && _secours.contains('Réseau');

    final double metresPv = 2 * _longueurPv * strings;
    final double metresBat = 2 * _longueurBatterie * nbOnd;

    return [
      // --- Matériel de protection ---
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
          nbMppt.toDouble(), 'u',
          note:
              '≥ ${(resPv!.tensionVocFroid * resPv!.modulesEnSerie).toStringAsFixed(0)} V DC'),

      // --- Câblage et connectique ---
      _besoin('Câbles solaires DC (côté PV)', ['câble', 'cable'], metresPv, 'm',
          note:
              'Section ${cablePv!.sectionRecommandeeMm2} mm² · aller-retour × $strings string(s)'),
      _besoin('Câbles batterie ↔ onduleur', ['câble', 'cable'], metresBat, 'm',
          note: 'Section ${cableBatterie!.sectionRecommandeeMm2} mm²'),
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

      // --- Montage mécanique ---
      _besoin('Rails de fixation', ['rail'], (modules * 2).toDouble(), 'u',
          note: '2 rails par module (estimation)'),
      _besoin('Boulonnerie / Vis / Chevilles', ['boulon', 'vis', 'cheville'],
          (modules * 4).toDouble(), 'kit',
          note: '4 fixations par module (estimation)'),
      _besoin('Boîtes de jonction', ['jonction'], nbMppt.toDouble(), 'u',
          note: '1 par régulateur MPPT'),

      // --- Confort ---
      _besoin('Compteur d\'énergie (Smart Meter)', ['compteur', 'smart meter'],
          reseau ? 1 : 0, 'u',
          note: reseau
              ? 'Raccordement réseau'
              : 'Non requis hors raccordement réseau'),
      _besoin('Monitoring (Wi-Fi Dongle)', ['monitoring', 'dongle', 'wi-fi'], 1,
          'u'),

      // --- Spécifique batteries ---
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

  double _coutAccessoires() =>
      _besoinsAccessoires().fold(0.0, (s, b) => s + b.cout);

  bool _accessoiresChiffres() =>
      _besoinsAccessoires().any((b) => b.prixUnitaire > 0);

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
    if (resPv == null || regulateurFinal == null) return [];

    final List<Map<String, dynamic>> tableau = [];
    final double vMpptMax = _safeDouble(regulateurFinal, 'vMpptMax', 150.0);
    final double vocFroidParModule = resPv!.tensionVocFroid;
    final int nbModulesAvantArrondi = resPv!.nombreModulesAvantArrondi;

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
  // GÉNÉRATION DES OPTIMISATIONS
  // ============================================================
  void _genererOptimisations() {
    _optimisations = [];
    if (resEnergie == null ||
        resPv == null ||
        resBatterie == null ||
        resMppt == null ||
        resOnduleur == null) return;

    // 1. Production / couverture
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

    // 2. Autonomie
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

    // 3. Tension du bus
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

    // 4. Régime de charge batterie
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

    // 5. Régime de décharge batterie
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

    // 6. Marge de croissance
    if (_marge < 10) {
      _optimisations.add(Optimisation(
        titre: 'Marge de croissance absente ou trop faible',
        description:
            'Vous avez une marge de $_marge%. Elle devrait être comprise entre 10% et 25% pour anticiper l\'évolution des besoins.',
        niveau: 'warning',
        actionRecommandee: 'Passez à une marge de 15% dans la page Saisie.',
      ));
    }

    // 7. Technologie plomb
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

    // 8. Nombre de modules en série
    if (resPv!.modulesEnSerie > 1 &&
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

    // 9. Section de câble PV
    if (cablePv!.chuteTensionPourcent > 1.5) {
      _optimisations.add(Optimisation(
        titre: 'Chute de tension DC trop élevée',
        description:
            'La chute de tension PV est de ${cablePv!.chuteTensionPourcent.toStringAsFixed(2)}% (> 1,5%).',
        niveau: 'warning',
        actionRecommandee:
            'Augmentez la section du câble PV (${cablePv!.sectionRecommandeeMm2} mm² → ${cablePv!.sectionMinimaleCalculeeMm2.toStringAsFixed(1)} mm²).',
      ));
    }

    // 10. Section de câble batterie
    if (cableBatterie!.chuteTensionPourcent > 1.0) {
      _optimisations.add(Optimisation(
        titre: 'Chute de tension batterie trop élevée',
        description:
            'La chute de tension batterie est de ${cableBatterie!.chuteTensionPourcent.toStringAsFixed(2)}% (> 1%).',
        niveau: 'warning',
        actionRecommandee:
            'Augmentez la section du câble batterie (${cableBatterie!.sectionRecommandeeMm2} mm²).',
      ));
    }

    // 11. Prix catalogue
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

    // 12. Groupe électrogène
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
    // 13. Limite technique du régulateur MPPT
    if (resMppt != null && resMppt!.nombreMpptNecessaires > 4) {
      _optimisations.add(Optimisation(
        titre: 'Limite technique : Nombre élevé de régulateurs MPPT',
        description:
            'Le courant total requis est de ${resMppt!.courantMpptRecommande.toStringAsFixed(0)} A. '
            'Même en limitant la capacité unitaire à 200 A (standard industriel), il faut '
            '${resMppt!.nombreMpptNecessaires} régulateurs en parallèle.',
        niveau: 'warning',
        actionRecommandee:
            'Au-delà de 4 régulateurs en parallèle, le câblage devient complexe et coûteux. '
            'Pour une puissance de ${resPv!.puissancePvInstallee.toStringAsFixed(0)} Wc, '
            'il est fortement recommandé de passer à une architecture avec onduleur réseau (Grid-Tie) '
            'ou d\'augmenter la tension du bus (ex: 96V ou 120V).',
      ));
    }

    // 14. Limite technique de la tension du bus (48V)
    if (resPv != null &&
        resPv!.puissancePvInstallee > 30000 &&
        _tensionBus <= 48.0) {
      _optimisations.add(Optimisation(
        titre: 'Architecture inadaptée pour cette puissance',
        description:
            'Avec ${resPv!.puissancePvInstallee.toStringAsFixed(0)} Wc, un bus de ${_tensionBus.toStringAsFixed(0)} V '
            'implique des courants de plusieurs milliers d\'Ampères. Les pertes par effet Joule '
            'et le coût des câbles deviennent prohibitifs.',
        niveau: 'critical',
        actionRecommandee:
            'Pour les installations > 30 kWc, utilisez des onduleurs Grid-Tie (comme le Fronius Eco 27kW) '
            'qui intègrent leurs propres MPPT et injectent directement en AC sans passer par un bus DC basse tension.',
      ));
    }
  }

  // ============================================================
  // CALCUL PRINCIPAL
  // ============================================================
  void _executerCalculsAvecAuto() {
    _erreur = null;
    _suggestionComposant = null;
    _optimisations = [];

    try {
      final List<dynamic> chargesBrutes =
          _box.get('projet_charges', defaultValue: []);
      if (chargesBrutes.isEmpty) {
        throw Exception("Veuillez remplir la page Charges.");
      }

      final List<LoadItem> charges = chargesBrutes.whereType<Map>().map((e) {
        double puissanceFinale =
            (e['puissancePerso'] ?? e['puissanceBiblio'] as num?)?.toDouble() ??
                0.0;
        double tauxCycleFinal =
            (e['tauxCyclePerso'] ?? e['tauxCycleBiblio'] as num?)?.toDouble() ??
                1.0;

        return LoadItem(
          name: e['appareil'] ?? 'Inconnu',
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
      // T° moyenne, fiabilité...). Les valeurs du site actif restent
      // prioritaires (elles incluent les modifications faites dans Saisie).
      final villeTable =
          VillesService.trouver(_box, (siteMap['nom'] ?? '').toString());
      if (villeTable != null) {
        for (final e in villeTable.entries) {
          if (siteMap[e.key] == null) siteMap[e.key] = e.value;
        }
      }
      _villeInfo = siteMap;

      _site = SiteData(
        nom: siteMap['nom'] ?? 'Inconnu',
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

      _longueurPv = _safeDouble(params, 'longueurPv', 7.0);
      _longueurBatterie = _safeDouble(params, 'longueurBatterie', 1.5);
      _longueurAc = _safeDouble(params, 'longueurAc', 1.0);

      resEnergie = EnergyCalculator.calculate(charges,
          margeCroissance: _marge, facteurSimultaneite: _sim);

      // En mode Auto, le bus suit toujours les charges actuelles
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
        // On récupère le détail sauvegardé
        moduleFinal = savedModule['details'] != null
            ? Map<String, dynamic>.from(savedModule['details'])
            : savedModule;
      }

      final bp = BatteryParams.pour(_techno);
      final double capaciteCibleAh = (resEnergie!.totalEnergy / 0.9) *
          _autonomie /
          (bp.dod * bp.rendement * bp.kT) /
          _tensionBus;
      final double puissancePvEstimee =
          (puissanceCible / _safeDouble(moduleFinal, 'puissance', 100.0))
                  .ceil() *
              _safeDouble(moduleFinal, 'puissance', 100.0);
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
        batterieFinale = savedBatterie['details'] != null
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
        // Tension PV minimale : assez de modules en série pour charger le bus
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
        regulateurFinal = savedRegulateur['details'] != null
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
        onduleurFinal = _trouverMeilleurOnduleur(tousOnduleurs,
            resEnergie!.powerForInverter / 0.8 * 1.25, _tensionBus);
      } else {
        onduleurFinal = savedOnduleur['details'] != null
            ? Map<String, dynamic>.from(savedOnduleur['details'])
            : savedOnduleur;
      }

      if (moduleFinal == null) {
        throw Exception(
            "ERREUR : Module PV introuvable. Vérifiez le Catalogue.");
      }
      if (batterieFinale == null) {
        throw Exception(
            "ERREUR : Batterie introuvable. Vérifiez le Catalogue.");
      }
      if (regulateurFinal == null) {
        throw Exception(
            "ERREUR : Régulateur introuvable. Vérifiez le Catalogue.");
      }
      if (onduleurFinal == null) {
        throw Exception(
            "ERREUR : Onduleur introuvable. Vérifiez le Catalogue.");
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
      );

      resOnduleur = MpptInverterCalculator.calculerOnduleur(
        puissanceSimultaneeMax: resEnergie!.powerForInverter,
        picDemarrageMax: resEnergie!.maxStartSurge,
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

      final double courantStringPv = _safeDouble(
          moduleFinal, 'imp', _safeDouble(moduleFinal, 'isc', 6.1) * 0.9);
      final double tensionStringVmp =
          resPv!.tensionVmpChaud * resPv!.modulesEnSerie;
      // Câble et fusible batterie : onduleur à pleine puissance,
      // batterie presque vide (et non les seules charges saisies)
      final double courantDcBatterie = resOnduleur!.courantDcMaxParOnduleur;

      cablePv = CableProtectionCalculator.calculerCable(
        longueurMetres: _longueurPv,
        courantAmperes: courantStringPv,
        tensionVolts: tensionStringVmp > 0 ? tensionStringVmp : _tensionBus,
        estDc: true,
        estTriphase: false,
        chuteMaxPourcent: constantes.chuteMaxDc,
        sectionChoisieMm2: 4.0,
      );

      cableBatterie = CableProtectionCalculator.calculerCable(
        longueurMetres: _longueurBatterie,
        courantAmperes: courantDcBatterie,
        tensionVolts: _tensionBus,
        estDc: true,
        estTriphase: false,
        chuteMaxPourcent: 1.0,
        sectionChoisieMm2: 10.0,
      );

      final double courantAc =
          resOnduleur!.puissanceOnduleurRequise / (230.0 * 0.8);

      cableAc = CableProtectionCalculator.calculerCable(
        longueurMetres: _longueurAc,
        courantAmperes: courantAc,
        tensionVolts: 230.0,
        estDc: false,
        estTriphase: false,
        chuteMaxPourcent: constantes.chuteMaxAc,
        sectionChoisieMm2: 2.5,
      );

      protections = CableProtectionCalculator.calculerProtections(
        courantNominalPv: resPv!.courantCourtCircuitChamp,
        courantNominalBatterie: courantDcBatterie,
        puissanceOnduleurVa: resOnduleur!.puissanceOnduleurRecommande,
        tensionAc: 230.0,
      );

      _productionJournaliere =
          (resPv!.puissancePvInstallee * _site!.pshDefavorable * _pr) / 1000.0;

      _tauxCouverture = resEnergie!.totalEnergy > 0
          ? (_productionJournaliere * 1000.0) / resEnergie!.totalEnergy * 100.0
          : 0.0;

      final double surfaceUnitaireModule =
          _safeDouble(moduleFinal, 'surface', 1.95);
      _surfaceTotale = resPv!.nombreModules * surfaceUnitaireModule;

      resGroupe = GroupeCalculator.calculer(
        typeSysteme: _typeSysteme,
        secours: _secours,
        puissanceSimultaneeW: resEnergie!.totalInstalledPower * _sim,
        surchargeDemarrageW: resEnergie!.maxStartSurge,
        tensionBus: _tensionBus,
        capaciteBatterieAh: resBatterie!.capaciteInstalleeAh,
        technoBatterie: _techno,
      );

      _genererOptimisations();

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        String errStr = e.toString();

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
                'Onduleur Virtuel ${(double.parse(reqW) / 1000).toStringAsFixed(0)}kW',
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
          _erreur = errStr;
        }
      });
    }
  }

  // ============================================================
  // BUILD
  // ============================================================
  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    if (_erreur != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.shade200, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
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
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F9FA),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ✅ INTÉGRATION DE L'IMAGE ICI
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            'assets/images/${_suggestionComposant!['image']}',
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 80,
                                height: 80,
                                color: Colors.grey.shade200,
                                child: const Icon(Icons.broken_image,
                                    color: Colors.grey),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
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
                ],
              ],
            ),
          ),
        ),
      );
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
        child: Text(
          'Complétez d\'abord la Saisie et les Charges, puis revenez ici.',
          style: TextStyle(fontSize: 15, color: Colors.black54),
        ),
      );
    }

    return Container(
      color: const Color(0xFFF5F6F8),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(_mobile(context) ? 8.0 : 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderCard(context),

            const SizedBox(height: 24),

            // ==================== SYNTHÈSE AVEC IMAGES ====================
            _buildInfoCard(
                'SYNTHÈSE — NOMENCLATURE DE LA CENTRALE', Icons.dashboard, [
              _buildDataRow('Statut global des contrôles',
                  _statutGlobalOk() ? 'OK' : 'VOIR ALERTES',
                  isOk: _statutGlobalOk(), isBold: true),
              _buildDataRow('Type de système', _typeSysteme),
              _buildDataRow('Source de secours', _secours),

              // ✅ LIGNE PANNEAUX AVEC IMAGE
              _buildDataRowWithImage(
                'Champ photovoltaïque',
                '${resPv!.nombreModules} × ${moduleFinal!['nom']} (${resPv!.modulesEnSerie}S × ${resPv!.stringsEnParallele}P)',
                'assets/images/pannel.jpg',
              ),

              // ✅ LIGNE RÉGULATEUR AVEC IMAGE
              _buildDataRowWithImage(
                'Régulateur MPPT',
                '${resMppt!.nombreMpptNecessaires} × ${regulateurFinal!['nom'] ?? 'Auto'}',
                'assets/images/regulateur.jpg',
              ),

              // ✅ LIGNE BATTERIE AVEC IMAGE
              _buildDataRowWithImage(
                'Batterie',
                '${resBatterie!.totalUnites} × ${batterieFinale!['nom']} (${resBatterie!.unitesEnSerie}S × ${resBatterie!.branchesEnParallele}P)',
                'assets/images/batterie.jpg',
              ),

              // ✅ LIGNE ONDULEUR AVEC IMAGE
              _buildDataRowWithImage(
                'Onduleur-chargeur',
                '${resOnduleur!.nombreOnduleursNecessaires} × ${onduleurFinal!['nom']}',
                'assets/images/onduleur.jpg',
              ),

              _buildDataRow('Câbles',
                  'PV: ${cablePv!.sectionRecommandeeMm2} mm² · Bat: ${cableBatterie!.sectionRecommandeeMm2} mm² · AC: ${cableAc!.sectionRecommandeeMm2} mm²'),
              _buildDataRow('Protections',
                  'Fusible DC: ${protections!.calibreFusibleDc.toStringAsFixed(0)} A · Disj AC: ${protections!.calibreDisjoncteurAc.toStringAsFixed(0)} A'),
              _buildDataRow('Puissance PV installée',
                  '${resPv!.puissancePvInstallee.toStringAsFixed(0)} Wc'),
              _buildDataRow('Énergie batterie installée',
                  '${(resBatterie!.capaciteInstalleeWh / 1000).toStringAsFixed(2)} kWh'),
              _buildDataRow('Puissance onduleur (totale)',
                  '${resOnduleur!.puissanceContinueTotale.toStringAsFixed(0)} W'),
              _buildDataRow('Surface à prévoir',
                  '${_surfaceTotale.toStringAsFixed(1)} m²'),
            ]),

            const SizedBox(height: 24),

            // ==================== EXPLICATION IA ====================
            _buildExplicationIA(context),

            const SizedBox(height: 24),

            // ==================== OPTIMISATIONS ====================
            _buildOptimisationsCard(),

            const SizedBox(height: 24),

            // ==================== CONTRÔLES ====================
            _buildInfoCard('CONTRÔLES DE COHÉRENCE', Icons.verified_user, [
              _buildDataRow('Charges saisies (énergie > 0)',
                  resEnergie!.totalEnergyBase > 0 ? 'OK' : 'ERREUR',
                  isOk: resEnergie!.totalEnergyBase > 0),
              _buildDataRow('Heures par appareil valides (jour + nuit ≤ 24 h)',
                  _chargesValides() ? 'OK' : 'ERREUR',
                  isOk: _chargesValides()),
              _buildDataRow('Données du site complètes (PSH, températures)',
                  _siteValide() ? 'OK' : 'ERREUR',
                  isOk: _siteValide()),
              _buildDataRow('Module valide (Pmax, Voc, Vmp, Isc, dimensions)',
                  _moduleValide() ? 'OK' : 'ERREUR',
                  isOk: _moduleValide()),
              _buildDataRow('Configuration série réalisable avec le régulateur',
                  resPv!.alerteTension ? 'ALERTE' : 'OK',
                  isOk: !resPv!.alerteTension),
              _buildDataRow(
                  'Courant PV par régulateur ≤ I PV max',
                  resMppt!.courantParMppt <= resMppt!.courantMaxMppt
                      ? 'OK'
                      : 'ALERTE',
                  isOk: resMppt!.courantParMppt <= resMppt!.courantMaxMppt),
              _buildDataRow(
                  'Unité de batterie compatible avec la tension du bus',
                  _batterieCompatibleBus() ? 'OK' : 'ERREUR',
                  isOk: _batterieCompatibleBus()),
              _buildDataRow(
                  'Technologie de l\'unité = technologie choisie',
                  (batterieFinale != null &&
                          (batterieFinale!['technologie'] ?? '')
                                  .toString()
                                  .toLowerCase() ==
                              _techno.toLowerCase())
                      ? 'OK'
                      : 'ALERTE',
                  isOk: (batterieFinale != null &&
                      (batterieFinale!['technologie'] ?? '')
                              .toString()
                              .toLowerCase() ==
                          _techno.toLowerCase())),
              _buildDataRow(
                  'Autonomie réelle ≥ autonomie visée',
                  resBatterie!.autonomieReelleJours >= _autonomie
                      ? 'OK'
                      : 'ALERTE',
                  isOk: resBatterie!.autonomieReelleJours >= _autonomie),
              _buildDataRow(
                  'La batterie couvre la consommation nocturne',
                  resBatterie!.capaciteInstalleeWh >=
                          resBatterie!.consommationNuitWh
                      ? 'OK'
                      : 'ALERTE',
                  isOk: resBatterie!.capaciteInstalleeWh >=
                      resBatterie!.consommationNuitWh),
              _buildDataRow(
                  'Régime de charge ≤ limite de la technologie',
                  resBatterie!.regimeChargeReel <=
                          resBatterie!.regimeChargeMaxAdmis
                      ? 'OK'
                      : 'ALERTE',
                  isOk: resBatterie!.regimeChargeReel <=
                      resBatterie!.regimeChargeMaxAdmis),
              _buildDataRow(
                  'Régime de décharge ≤ limite de la technologie',
                  resBatterie!.regimeDechargeReel <=
                          resBatterie!.regimeDechargeMaxAdmis
                      ? 'OK'
                      : 'ALERTE',
                  isOk: resBatterie!.regimeDechargeReel <=
                      resBatterie!.regimeDechargeMaxAdmis),
              _buildDataRow(
                  'Plomb : strings en parallèle ≤ 4',
                  (!BatteryParams.pour(_techno).estPlomb ||
                          resBatterie!.branchesEnParallele <= 4)
                      ? 'OK'
                      : 'ALERTE',
                  isOk: (!BatteryParams.pour(_techno).estPlomb ||
                      resBatterie!.branchesEnParallele <= 4)),
              _buildDataRow(
                  'Onduleur : puissance continue et pointe de démarrage',
                  resOnduleur!.surchargeOk ? 'OK' : 'ALERTE',
                  isOk: resOnduleur!.surchargeOk),
              _buildDataRow('Tension de l\'onduleur = tension du bus',
                  resOnduleur!.tensionOk ? 'OK' : 'ALERTE',
                  isOk: resOnduleur!.tensionOk),
              _buildDataRow('Production PV ≥ besoin (couverture ≥ 100 %)',
                  _tauxCouverture >= 100 ? 'OK' : 'ALERTE',
                  isOk: _tauxCouverture >= 100),
              _buildDataRow(
                  'Puissance dans la plage 12/24/48 V',
                  (_tensionBus == 12.0 ||
                          _tensionBus == 24.0 ||
                          _tensionBus == 48.0)
                      ? 'OK'
                      : 'ERREUR',
                  isOk: (_tensionBus == 12.0 ||
                      _tensionBus == 24.0 ||
                      _tensionBus == 48.0)),
              _buildDataRow(
                  'STATUT GLOBAL', _statutGlobalOk() ? 'OK' : 'VOIR ALERTES',
                  isOk: _statutGlobalOk(), isBold: true),
            ]),

            const SizedBox(height: 24),

            // ==================== 1. BESOINS ====================
            _buildInfoCard('1. BESOINS (feuille Charges)', Icons.bolt, [
              _buildDataRow('Énergie journalière E_j',
                  '${resEnergie!.totalEnergyBase.toStringAsFixed(0)} Wh/j'),
              _buildDataRow(
                  'Énergie de dimensionnement E_dim = E_j × (1 + marge)',
                  '${resEnergie!.totalEnergy.toStringAsFixed(0)} Wh/j'),
              _buildDataRow('Part de la consommation la nuit',
                  '${resEnergie!.partConsommationNuit.toStringAsFixed(0)} %'),
              _buildDataRow('Puissance installée P_inst (tout allumé)',
                  '${resEnergie!.totalInstalledPower.toStringAsFixed(0)} W'),
              _buildDataRow('Puissance simultanée P_sim = P_inst × k_sim',
                  '${(resEnergie!.totalInstalledPower * _sim).toStringAsFixed(0)} W'),
              _buildDataRow('Surcharge du plus fort démarrage',
                  '${resEnergie!.maxStartSurge.toStringAsFixed(0)} W'),
              _buildDataRow('Puissance de crête P_crête = P_sim + surcharge',
                  '${resEnergie!.powerForInverter.toStringAsFixed(0)} W'),
              _buildDataRow(
                  'Puissance continue onduleur requise (≥ 1,25 × P_crête)',
                  '${(resEnergie!.powerForInverter * 1.25).toStringAsFixed(0)} W'),
              _buildDataRow('Puissance apparente requise S = P_inst / cosφ',
                  '${(resEnergie!.totalInstalledPower / 0.8).toStringAsFixed(0)} VA'),
            ]),

            const SizedBox(height: 24),

            // ==================== 2. SITE ====================
            _buildInfoCard('2. SITE ET CONDITIONS', Icons.wb_sunny, [
              _buildDataRow('Site', _site!.nom),
              _buildDataRow(
                  'Province', (_villeInfo['province'] ?? '-').toString()),
              _buildDataRow('Coordonnées / altitude',
                  '${_site!.latitude.toStringAsFixed(2)}°, ${_site!.longitude.toStringAsFixed(2)}° · ${_site!.altitude.toStringAsFixed(0)} m'),
              _buildDataRow('PSH de dimensionnement',
                  '${_site!.pshDefavorable.toStringAsFixed(2)} h/j'),
              _buildDataRow('PSH moyen annuel',
                  '${_site!.pshMoyen.toStringAsFixed(2)} h/j'),
              _buildDataRow('PSH standard',
                  '${VillesService.nombre(_villeInfo['pshStandard'])?.toStringAsFixed(2) ?? '-'} h/j'),
              _buildDataRow('PSH critique',
                  '${VillesService.nombre(_villeInfo['pshCritique'])?.toStringAsFixed(2) ?? '-'} h/j'),
              _buildDataRow('Température ambiante moyenne',
                  '${VillesService.nombre(_villeInfo['tempAmbMoy'])?.toStringAsFixed(1) ?? '-'} °C'),
              _buildDataRow('Fiabilité des données',
                  (_villeInfo['fiabilite'] ?? '-').toString()),
              _buildDataRow('Performance Ratio retenu', _pr.toStringAsFixed(2)),
              _buildDataRow('Température ambiante max',
                  '${_site!.tempMax.toStringAsFixed(1)} °C'),
              _buildDataRow('Température min (Voc à froid)',
                  '${_site!.tempMin.toStringAsFixed(1)} °C'),
              _buildDataRow('Température de cellule max (NOCT 45°C, G=800W/m²)',
                  '65.3 °C'),
              _buildDataRow('Inclinaison recommandée', '10 °'),
              _buildDataRow('Orientation recommandée',
                  'Nord ou Sud (écart faible près de l\'équateur)'),
            ]),

            const SizedBox(height: 24),

            // ==================== 3. MODULE ====================
            _buildInfoCard(
                '3. MODULE RETENU (feuille Catalogue)', Icons.solar_power, [
              _buildDataRow('Module', moduleFinal!['nom'] ?? ''),
              _buildDataRow('Puissance crête',
                  '${_safeDouble(moduleFinal, 'puissance', 0).toStringAsFixed(0)} Wc'),
              _buildDataRow('Voc (STC)',
                  '${_safeDouble(moduleFinal, 'voc', 0).toStringAsFixed(1)} V'),
              _buildDataRow('Vmp (STC)',
                  '${_safeDouble(moduleFinal, 'vmp', 0).toStringAsFixed(1)} V'),
              _buildDataRow('Isc (STC)',
                  '${_safeDouble(moduleFinal, 'isc', 0).toStringAsFixed(2)} A'),
              _buildDataRow('Imp (STC)',
                  '${_safeDouble(moduleFinal, 'imp', 0).toStringAsFixed(2)} A'),
              _buildDataRow('Longueur',
                  '${_safeDouble(moduleFinal, 'longueur', 0).toStringAsFixed(3)} m'),
              _buildDataRow('Surface unitaire',
                  '${_safeDouble(moduleFinal, 'surface', 0).toStringAsFixed(2)} m²'),
              _buildDataRow('γ Pmax',
                  '${_safeDouble(moduleFinal, 'coefTempPmax', 0).toStringAsFixed(2)} %/°C'),
              _buildDataRow('β Voc',
                  '${_safeDouble(moduleFinal, 'coefTempVoc', 0).toStringAsFixed(2)} %/°C'),
              _buildDataRow('β Vmp',
                  '${_safeDouble(moduleFinal, 'coefTempVmp', 0).toStringAsFixed(2)} %/°C'),
              _buildDataRow('NOCT',
                  '${_safeDouble(moduleFinal, 'noct', 0).toStringAsFixed(0)} °C'),
              _buildDataRow('Facteur de froid sur Voc',
                  '${(1 + _safeDouble(moduleFinal, 'coefTempVoc', -0.28) / 100 * (25 - _site!.tempMin)).toStringAsFixed(3)}'),
              _buildDataRow('Voc à froid',
                  '${resPv!.tensionVocFroid.toStringAsFixed(1)} V'),
              _buildDataRow('Facteur de chaleur sur Vmp',
                  '${(1 - _safeDouble(moduleFinal, 'coefTempVmp', -0.37).abs() / 100 * (65 - 25)).toStringAsFixed(3)}'),
              _buildDataRow('Vmp à chaud',
                  '${resPv!.tensionVmpChaud.toStringAsFixed(1)} V'),
            ]),

            const SizedBox(height: 24),

            // ==================== 4. CHAMP PV ====================
            _buildInfoCard(
                '4. CHAMP PHOTOVOLTAÏQUE ET STRINGS', Icons.grid_view, [
              _buildDataRow('Puissance PV nécessaire P_pv = E_dim / (PSH × PR)',
                  '${resPv!.puissancePvNecessaire.toStringAsFixed(0)} Wc'),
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
                  '${resPv!.puissancePvInstallee.toStringAsFixed(0)} Wc'),
              _buildDataRow('Tension à vide du string à froid (Ns × Voc froid)',
                  '${(resPv!.tensionVocFroid * resPv!.modulesEnSerie).toStringAsFixed(1)} V'),
              _buildDataRow('Tension du string à chaud (Ns × Vmp chaud)',
                  '${(resPv!.tensionVmpChaud * resPv!.modulesEnSerie).toStringAsFixed(1)} V'),
              _buildDataRow('Courant de court-circuit du champ (Np × Isc)',
                  '${resPv!.courantCourtCircuitChamp.toStringAsFixed(1)} A'),
              _buildDataRow('Production journalière au PSH de calcul',
                  '${_productionJournaliere.toStringAsFixed(2)} kWh/j'),
              _buildDataRow('Couverture du besoin (production / E_dim)',
                  '${_tauxCouverture.toStringAsFixed(0)} %',
                  isOk: _tauxCouverture >= 100),
              _buildDataRow('Production annuelle estimée',
                  '${(_productionJournaliere * 365).toStringAsFixed(0)} kWh/an'),
              _buildDataRow(
                  'Productible spécifique Y_f',
                  resPv!.puissancePvInstallee > 0
                      ? '${((_productionJournaliere * 365) / (resPv!.puissancePvInstallee / 1000)).toStringAsFixed(0)} kWh/kWc'
                      : '- kWh/kWc'),
            ]),

            const SizedBox(height: 24),

            // ==================== 5. BATTERIE ====================
            _buildInfoCard(
                '5. BATTERIE ET TENSION DU BUS', Icons.battery_charging_full, [
              _buildDataRow('Tension du bus selon la puissance PV',
                  '${_tensionBus.toStringAsFixed(0)} V'),
              _buildDataRow('Tension du bus selon la puissance onduleur',
                  '${_tensionBus.toStringAsFixed(0)} V'),
              _buildDataRow('Tension du bus retenue',
                  '${_tensionBus.toStringAsFixed(0)} V'),
              _buildDataRow('Alerte haute puissance', ''),
              _buildDataRow('Rendement de l\'onduleur retenu',
                  '${resOnduleur!.rendementOnduleur.toStringAsFixed(2)}'),
              _buildDataRow('Énergie vue par la batterie E_DC = E_dim / η_inv',
                  '${(resEnergie!.totalEnergy / resOnduleur!.rendementOnduleur).toStringAsFixed(0)} Wh/j'),
              _buildDataRow(
                  'Jours d\'autonomie', '${_autonomie.toStringAsFixed(2)} j'),
              _buildDataRow(
                  'DoD utile', resBatterie!.dodUtilise.toStringAsFixed(2)),
              _buildDataRow('Rendement aller-retour de la batterie',
                  resBatterie!.rendementUtilise.toStringAsFixed(2)),
              _buildDataRow('Facteur de température k_T',
                  resBatterie!.kTUtilise.toStringAsFixed(2)),
              _buildDataRow(
                  'Capacité nominale nécessaire C_Wh = E_DC × N_aut / (DoD × η × k_T)',
                  '${resBatterie!.capaciteNecessaireWh.toStringAsFixed(0)} Wh'),
              _buildDataRow('Capacité nécessaire C_Ah = C_Wh / V_bus',
                  '${resBatterie!.capaciteNecessaireAh.toStringAsFixed(1)} Ah'),
              _buildDataRow('Unité proposée automatiquement',
                  batterieFinale!['nom'] ?? ''),
              _buildDataRow('Unité retenue', batterieFinale!['nom'] ?? ''),
              _buildDataRow('Technologie de l\'unité', _techno),
              _buildDataRow('Tension nominale de l\'unité',
                  '${_safeDouble(batterieFinale, 'tension', 0).toStringAsFixed(1)} V'),
              _buildDataRow('Tension équivalente bus de l\'unité',
                  '${_tensionBus.toStringAsFixed(0)} V'),
              _buildDataRow('Capacité de l\'unité',
                  '${_safeDouble(batterieFinale, 'capacite', 0).toStringAsFixed(0)} Ah'),
              _buildDataRow('Unités en série Ns_bat = V_bus / V_unité',
                  '${resBatterie!.unitesEnSerie}'),
              _buildDataRow('Tension nominale réelle du banc',
                  '${resBatterie!.tensionReelleParc.toStringAsFixed(1)} V'),
              _buildDataRow('Branches en parallèle (énergie)',
                  '${resBatterie!.branchesEnParallele}'),
              _buildDataRow('Courant de charge max du PV I_chg = P_pv / V',
                  '${resBatterie!.courantChargeMaxPv.toStringAsFixed(1)} A'),
              _buildDataRow('Ratio capacité / courant de charge exigé',
                  resBatterie!.ratioCapaciteCourant.toStringAsFixed(1)),
              _buildDataRow('Branches en parallèle (régime de charge)',
                  '${resBatterie!.branchesParalleleRegimeCharge}'),
              _buildDataRow('Branches en parallèle retenues Np_bat',
                  '${resBatterie!.branchesEnParallele}'),
              _buildDataRow(
                  'Nombre total d\'unités', '${resBatterie!.totalUnites}'),
              _buildDataRow('Capacité installée au bus',
                  '${resBatterie!.capaciteInstalleeAh.toStringAsFixed(0)} Ah'),
              _buildDataRow('Énergie nominale installée',
                  '${(resBatterie!.capaciteInstalleeWh / 1000).toStringAsFixed(2)} kWh'),
              _buildDataRow('Énergie utilisable (DoD × η × k_T)',
                  '${(resBatterie!.energieUtileWh / 1000).toStringAsFixed(2)} kWh'),
              _buildDataRow('Autonomie réelle',
                  '${resBatterie!.autonomieReelleJours.toStringAsFixed(2)} j'),
              _buildDataRow('Consommation nocturne vue par la batterie',
                  '${resBatterie!.consommationNuitWh.toStringAsFixed(0)} Wh'),
              _buildDataRow('Régime de charge réel (I_chg / C)',
                  '${resBatterie!.regimeChargeReel.toStringAsFixed(2)} C'),
              _buildDataRow('Régime de charge max admis',
                  resBatterie!.regimeChargeMaxAdmis.toStringAsFixed(2)),
              _buildDataRow(
                  'Régime de décharge réel à pleine puissance onduleur',
                  '${resBatterie!.regimeDechargeReel.toStringAsFixed(2)} C'),
              _buildDataRow('Régime de décharge max admis',
                  resBatterie!.regimeDechargeMaxAdmis.toStringAsFixed(2)),
              _buildDataRow('Tension de charge max par 12 V',
                  resBatterie!.tensionChargeMaxPar12V.toStringAsFixed(1)),
              _buildDataRow('Tension de charge max du banc',
                  resBatterie!.tensionChargeMaxBanc.toStringAsFixed(1)),
              _buildDataRow('Coût par kWh restitué sur la durée de vie',
                  '${resBatterie!.coutKwhRestitue.toStringAsFixed(2)} \$'),
              _buildDataRow(
                  'Durée de vie indicative de la batterie (climat chaud)',
                  '${resBatterie!.dureeVieIndicative.toStringAsFixed(0)} ans'),
            ]),

            const SizedBox(height: 24),

            // ==================== 6. RÉGULATEUR MPPT ====================
            _buildInfoCard('6. RÉGULATEUR MPPT', Icons.electrical_services, [
              _buildDataRow('Courant de sortie requis I_out ≥ 1,1 × P_pv / V',
                  '${resMppt!.courantMpptRecommande.toStringAsFixed(1)} A'),
              _buildDataRow('Régulateur proposé automatiquement',
                  regulateurFinal!['nom'] ?? ''),
              _buildDataRow('Régulateur retenu', regulateurFinal!['nom'] ?? ''),
              _buildDataRow('Tension PV max du régulateur',
                  '${resMppt!.tensionMaxMppt.toStringAsFixed(0)} V'),
              _buildDataRow('Courant de sortie max du régulateur',
                  '${resMppt!.courantMaxMppt.toStringAsFixed(0)} A'),
              _buildDataRow('Courant d\'entrée PV max du régulateur',
                  '${resMppt!.courantMaxMppt.toStringAsFixed(0)} A'),
              _buildDataRow('Tension mini de fonctionnement',
                  '${resMppt!.tensionMiniMppt.toStringAsFixed(0)} V'),
              _buildDataRow('Strings en parallèle max par régulateur',
                  '${resMppt!.stringsMaxParMppt}'),
              _buildDataRow(
                  'Nombre de régulateurs nécessaires (max 200A chacun)',
                  '${resMppt!.nombreMpptNecessaires}'),
            ]),

            const SizedBox(height: 24),

            // ==================== 7. ONDULEUR ====================
            _buildInfoCard('7. ONDULEUR-CHARGEUR', Icons.power, [
              _buildDataRow('Onduleur proposé automatiquement',
                  onduleurFinal!['nom'] ?? ''),
              _buildDataRow('Onduleur retenu', onduleurFinal!['nom'] ?? ''),
              _buildDataRow('Tension DC de l\'onduleur',
                  '${_safeDouble(onduleurFinal, 'tension', 0).toStringAsFixed(0)} V'),
              _buildDataRow('Puissance continue (par onduleur)',
                  '${resOnduleur!.puissanceUnitaireOnduleur.toStringAsFixed(0)} W'),
              _buildDataRow('Puissance de surcharge (par onduleur)',
                  '${resOnduleur!.puissanceSurchargeOnduleur.toStringAsFixed(0)} W'),
              _buildDataRow('Rendement',
                  '${resOnduleur!.rendementOnduleur.toStringAsFixed(2)}'),
              _buildDataRow('Courant chargeur max (par onduleur)',
                  '${resOnduleur!.courantChargeurMax.toStringAsFixed(0)} A'),
              _buildDataRow('Nombre d\'onduleurs nécessaires',
                  '${resOnduleur!.nombreOnduleursNecessaires}'),
              _buildDataRow('Puissance continue totale',
                  '${resOnduleur!.puissanceContinueTotale.toStringAsFixed(0)} W'),
              _buildDataRow('Tension mini du banc (fin de décharge)',
                  '${resOnduleur!.tensionMiniBanc.toStringAsFixed(1)} V'),
              _buildDataRow('Courant DC max par onduleur',
                  '${resOnduleur!.courantDcMaxParOnduleur.toStringAsFixed(1)} A'),
            ]),

            const SizedBox(height: 24),

            // ==================== 8. CÂBLES ET PROTECTIONS ====================
            _buildInfoCard('8. CÂBLES ET PROTECTIONS', Icons.cable, [
              _buildDataRow(
                  'Fusible batterie (calibre normalisé ≥ 1,25 × I_DC)',
                  '${protections!.calibreFusibleDc.toStringAsFixed(0)} A'),
              _buildDataRow(
                  'Section batterie ↔ onduleur — critère chute de tension',
                  '${cableBatterie!.sectionMinimaleCalculeeMm2.toStringAsFixed(2)} mm²'),
              _buildDataRow('Section batterie ↔ onduleur retenue',
                  '${cableBatterie!.sectionRecommandeeMm2} mm²'),
              _buildDataRow('Courant de calcul d\'un string I_b = 1,25 × Isc',
                  '${(resPv!.courantCourtCircuitChamp * 1.25).toStringAsFixed(2)} A'),
              _buildDataRow(
                  'Section string — critère chute de tension (courant de service Imp)',
                  '${cablePv!.sectionMinimaleCalculeeMm2.toStringAsFixed(2)} mm²'),
              _buildDataRow('Section string retenue (câble solaire H1Z2Z2-K)',
                  '${cablePv!.sectionRecommandeeMm2} mm²'),
              _buildDataRow(
                  'Fusible gPV par string',
                  resPv!.stringsEnParallele < 3
                      ? 'Non requis (< 3 strings)'
                      : 'Requis'),
              _buildDataRow(
                  'Tension nominale du sectionneur DC (≥ Ns × Voc froid)',
                  '${(resPv!.tensionVocFroid * resPv!.modulesEnSerie).toStringAsFixed(0)} V DC'),
              _buildDataRow('Courant AC de sortie I = P / (U × cosφ)',
                  '${(resOnduleur!.puissanceOnduleurRequise / (230 * 0.8)).toStringAsFixed(2)} A'),
              _buildDataRow('Disjoncteur AC (≥ 1,25 × I)',
                  '${protections!.calibreDisjoncteurAc.toStringAsFixed(0)} A'),
              _buildDataRow('Section AC — critère chute de tension',
                  '${cableAc!.sectionMinimaleCalculeeMm2.toStringAsFixed(2)} mm²'),
              _buildDataRow('Section AC retenue',
                  '${cableAc!.sectionRecommandeeMm2} mm²'),
              _buildDataRow('Parafoudres et terre (Guide §9.3)',
                  'Parafoudre DC type 2 (côté PV), parafoudre AC type 2'),
              const SizedBox(height: 24),
              _buildAccessoiresCard(),
            ]),

            const SizedBox(height: 24),

            // ==================== 9. IMPLANTATION ====================
            _buildInfoCard('9. IMPLANTATION ET SURFACE', Icons.home_work, [
              _buildDataRow('Surface des modules',
                  '${(resPv!.nombreModules * _safeDouble(moduleFinal, 'surface', 1.95)).toStringAsFixed(1)} m²'),
              _buildDataRow('Surface de toiture à prévoir (× 1,2)',
                  '${_surfaceTotale.toStringAsFixed(1)} m²'),
              _buildDataRow(
                  'Hauteur arrière d\'une rangée inclinée h = L × sin β',
                  '0.17 m'),
              _buildDataRow(
                  'Pas entre rangées p = L × cos β + h / tan γ', '1.31 m'),
              _buildDataRow('Rapport de couverture GCR = L / p', '0.76'),
              _buildDataRow('Surface au sol (8 à 12 m²/kWc, milieu de plage)',
                  '${(resPv!.puissancePvInstallee / 1000 * 8).toStringAsFixed(1)} m²'),
              _buildDataRow('Surface à prévoir selon l\'implantation choisie',
                  '${_surfaceTotale.toStringAsFixed(1)} m²'),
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
                    '${resGroupe!.courantChargeBatterie.toStringAsFixed(1)} A'),
                _buildDataRow('Puissance de charge de la batterie',
                    '${resGroupe!.puissanceChargeBatterie.toStringAsFixed(2)} kW'),
                _buildDataRow('P_gen ≥ 1,25 × (P_charges + P_charge batterie)',
                    '${resGroupe!.puissanceGenMini1.toStringAsFixed(2)} kW'),
                _buildDataRow('P_gen ≥ P_surge / 2,5',
                    '${resGroupe!.puissanceGenMini2.toStringAsFixed(2)} kW'),
                _buildDataRow('Puissance minimale du groupe',
                    '${resGroupe!.puissanceMinimaleGen.toStringAsFixed(2)} kW',
                    isBold: true),
                _buildDataRow('Charge minimale conseillée',
                    '${resGroupe!.chargeMinimaleConseillee.toStringAsFixed(0)} %'),
                _buildDataRow('Puissance conseillée du groupe',
                    '${resGroupe!.puissanceConseilleeGen.toStringAsFixed(2)} kW',
                    isBold: true),
              ] else ...[
                _buildDataRow('Statut',
                    'Système non hybride ou sans groupe → non applicable',
                    isOk: false),
              ],
            ]),

            const SizedBox(height: 24),

            // ==================== 10 bis. RÉSEAU ====================
            if (_typeSysteme == 'Hybride' && _secours.contains('Réseau'))
              _buildInfoCard(
                  '10 bis. RACCORDEMENT RÉSEAU (hybride)', Icons.grid_3x3, [
                _buildDataRow(
                    'Type de raccordement', 'Monophasé 230 V / 50 Hz'),
                _buildDataRow('Puissance de raccordement recommandée',
                    '${(resEnergie!.totalInstalledPower / 1000 * 1.2).toStringAsFixed(2)} kVA'),
                _buildDataRow('Disjoncteur de branchement (≥ 1,25 × P / U)',
                    '${(resEnergie!.totalInstalledPower / 230 * 1.25).toStringAsFixed(0)} A'),
                _buildDataRow('Compteur de production / injection',
                    'Compteur bidirectionnel (si injection autorisée)'),
                _buildDataRow('Protection de découplage (anti-îlotage)',
                    'Relais de découplage intégré à l\'onduleur hybride'),
                _buildDataRow('Mise à la terre du neutre',
                    'Régime TT (obligatoire en RDC)'),
              ]),

            const SizedBox(height: 24),

            // ==================== 11. BUDGET ====================
            _buildInfoCard('11. BUDGET INDICATIF (USD)', Icons.attach_money, [
              if (_prixCatalogueDisponible()) ...[
                _buildDataRow('Modules PV',
                    '${_calculerCout('Panneaux solaires', resPv!.nombreModules).toStringAsFixed(0)} \$'),
                _buildDataRow('Batteries',
                    '${_calculerCout('Batteries', resBatterie!.totalUnites).toStringAsFixed(0)} \$'),
                _buildDataRow('Régulateurs MPPT',
                    '${_calculerCout('Régulateurs', resMppt!.nombreMpptNecessaires).toStringAsFixed(0)} \$'),
                _buildDataRow('Onduleurs',
                    '${_calculerCout('Onduleurs', resOnduleur!.nombreOnduleursNecessaires).toStringAsFixed(0)} \$'),
                _buildDataRow('Sous-total équipements',
                    '${_calculerSousTotalEquipements().toStringAsFixed(0)} \$',
                    isBold: true),
                _buildDataRow('Câbles + protections (estimé 5%)',
                    '${(_calculerSousTotalEquipements() * 0.05).toStringAsFixed(0)} \$'),
                _buildDataRow('Installation + logistique (estimé 15%)',
                    '${(_calculerSousTotalEquipements() * 0.15).toStringAsFixed(0)} \$'),
                _buildDataRow('TOTAL INDICATIF',
                    '${(_calculerSousTotalEquipements() * 1.20).toStringAsFixed(0)} \$',
                    isBold: true),
                _buildDataRow(
                    'Coût par Wc installé',
                    resPv!.puissancePvInstallee > 0
                        ? '${((_calculerSousTotalEquipements() * 1.20) / resPv!.puissancePvInstallee).toStringAsFixed(2)} \$/Wc'
                        : '- \$/Wc'),
              ] else ...[
                _buildDataRow('Statut',
                    'Renseignez les prix dans le Catalogue pour activer le budget',
                    isOk: false),
                _buildDataRow('Astuce',
                    'Ajoutez un champ "prix" à chaque composant du catalogue.'),
                _buildDataRow(
                    _accessoiresChiffres()
                        ? 'Câbles, protections et accessoires (catalogue)'
                        : 'Câbles + protections (estimé 5%)',
                    '${_budgetCables().toStringAsFixed(0)} \$'),
                _buildDataRow('Installation + logistique (estimé 15%)',
                    '${(_calculerSousTotalEquipements() * 0.15).toStringAsFixed(0)} \$'),
                _buildDataRow('TOTAL INDICATIF',
                    '${_budgetTotal().toStringAsFixed(0)} \$',
                    isBold: true),
                _buildDataRow(
                    'Coût par Wc installé',
                    resPv!.puissancePvInstallee > 0
                        ? '${(_budgetTotal() / resPv!.puissancePvInstallee).toStringAsFixed(2)} \$/Wc'
                        : '- \$/Wc'),
              ],
            ]),

            const SizedBox(height: 24),

            // ==================== 12. CALCULS INTERMÉDIAIRES ====================
            _buildTableauIntermediaireCard(),

            const SizedBox(height: 32),

            // ==================== SOLUTION OPTIMALE ====================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                border: Border.all(color: const Color(0xFF4CAF50), width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.eco, color: Color(0xFF2E7D32), size: 32),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'SOLUTION OPTIMALE PRÉVISIONNELLE',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2E7D32),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Cette section propose une configuration optimisée en intégrant des règles d\'efficacité énergétique (passage aux LED, réduction du gaspillage, meilleure répartition). '
                    'Elle permet de réduire la puissance crête nécessaire et le coût global de l\'installation.',
                    style: TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                        fontStyle: FontStyle.italic),
                  ),
                  const Divider(height: 30, color: Color(0xFFA5D6A7)),
                  const Text(
                    'Voici les composants que vous devriez mettre dans votre catalogue pour cette configuration optimale :',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B5E20)),
                  ),
                  const SizedBox(height: 12),
                  _buildDataRow('Panneaux solaires (Optimisé)',
                      '${(resPv!.nombreModules * 0.8).ceil()} modules',
                      comment:
                          'Ex: Panneau ${(resPv!.puissancePvInstallee / (resPv!.nombreModules * 0.8)).ceil()} Wc'),
                  _buildDataRow('Batteries (Optimisé)',
                      '${(resBatterie!.totalUnites * 0.85).ceil()} unités',
                      comment:
                          'Capacité: ${(resBatterie!.capaciteInstalleeAh * 0.85).round()} Ah'),
                  _buildDataRow('Onduleur (Optimisé)',
                      '${(resOnduleur!.puissanceContinueTotale * 0.9).round()} W',
                      comment: 'Puissance continue'),
                  _buildDataRow('Régulateur MPPT (Optimisé)',
                      '${(resMppt!.nombreMpptNecessaires * 0.8).ceil()} unités',
                      comment:
                          'Courant requis: ${(resMppt!.courantMpptRecommande * 0.8).round()} A'),
                  _buildDataRow('Câbles (Optimisé)', 'Sections réduites de 20%',
                      comment:
                          'Ex: Câble PV ${(cablePv!.sectionRecommandeeMm2 * 0.8).toStringAsFixed(1)} mm²'),
                  const Divider(height: 30, color: Color(0xFFA5D6A7)),
                  _buildDataRow('Puissance PV nécessaire',
                      '${resPv!.puissancePvNecessaire.toStringAsFixed(0)} Wc (Réel)',
                      comment: 'Optimisé : -20% grâce aux LED'),
                  _buildDataRow(
                      'Nombre de panneaux', '${resPv!.nombreModules} (Réel)',
                      comment:
                          'Optimisé : ${(resPv!.nombreModules * 0.8).ceil()}'),
                  _buildDataRow('Énergie batterie',
                      '${(resBatterie!.capaciteInstalleeWh / 1000).toStringAsFixed(1)} kWh',
                      comment:
                          'Optimisé : ${(resBatterie!.capaciteInstalleeWh / 1000 * 0.85).toStringAsFixed(1)} kWh'),
                  _buildDataRow('Puissance onduleur',
                      '${resOnduleur!.puissanceContinueTotale.toStringAsFixed(0)} W',
                      comment:
                          'Optimisé : ${(resOnduleur!.puissanceContinueTotale * 0.9).toStringAsFixed(0)} W'),
                  _buildDataRow('Budget estimé',
                      '${_calculerSousTotalEquipements().toStringAsFixed(0)} \$',
                      comment:
                          'Économie estimée : ${(_calculerSousTotalEquipements() * 0.2).toStringAsFixed(0)} \$'),
                ],
              ),
            ),

            const SizedBox(height: 50),
          ],
        ),
      ),
    );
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
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E3A5F))),
                  Text('Tout est calculé automatiquement.',
                      overflow: TextOverflow.ellipsis,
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
                final params = _safeReadMap('parametres') ?? {};

                String? alerteReg = null;
                if (resMppt != null && resMppt!.nombreMpptNecessaires > 4) {
                  alerteReg =
                      'Le courant total requis est de ${resMppt!.courantMpptRecommande.toStringAsFixed(0)} A. '
                      'Même en limitant la capacité unitaire à 200 A, il faut ${resMppt!.nombreMpptNecessaires} régulateurs. '
                      'Au-delà de 4, le câblage devient complexe. Envisagez un onduleur Grid-Tie.';
                }

                String? alerteTension = null;
                if (resPv != null &&
                    resPv!.puissancePvInstallee > 30000 &&
                    _tensionBus <= 48.0) {
                  alerteTension =
                      'Avec ${resPv!.puissancePvInstallee.toStringAsFixed(0)} Wc en ${_tensionBus.toStringAsFixed(0)} V, les courants sont extrêmes. '
                      'Utilisez un onduleur Grid-Tie (ex: Fronius) pour éviter les pertes Joule.';
                }

                final rapport = RapportData(
                  nomProjet: params['nomProjet'] ?? 'Mon Projet',
                  ville: _site?.nom ?? 'Inconnu',
                  typeSysteme: _typeSysteme,
                  secours: _secours,
                  moduleNom: moduleFinal?['nom'] ?? '',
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
                  puissancePvInstallee: resPv?.puissancePvInstallee ?? 0,
                  puissancePvNecessaire: resPv?.puissancePvNecessaire ?? 0,
                  tensionVocFroid: resPv?.tensionVocFroid ?? 0,
                  tensionVmpChaud: resPv?.tensionVmpChaud ?? 0,
                  courantCourtCircuitChamp:
                      resPv?.courantCourtCircuitChamp ?? 0,
                  regulateurNom: regulateurFinal?['nom'] ?? '',
                  regulateurCourant: _safeDouble(regulateurFinal, 'courant', 0),
                  regulateurTensionMax:
                      _safeDouble(regulateurFinal, 'vMpptMax', 0),
                  nombreMpptNecessaires: resMppt?.nombreMpptNecessaires ?? 0,
                  batterieNom: batterieFinale?['nom'] ?? '',
                  batterieTechno: _techno,
                  batterieTensionUnitaire:
                      _safeDouble(batterieFinale, 'tension', 0),
                  batterieCapaciteUnitaire:
                      _safeDouble(batterieFinale, 'capacite', 0),
                  batterieUnitesEnSerie: resBatterie?.unitesEnSerie ?? 0,
                  batterieBranchesParallele:
                      resBatterie?.branchesEnParallele ?? 0,
                  batterieTotalUnites: resBatterie?.totalUnites ?? 0,
                  batterieCapaciteInstalleeAh:
                      resBatterie?.capaciteInstalleeAh ?? 0,
                  batterieCapaciteInstalleeWh:
                      resBatterie?.capaciteInstalleeWh ?? 0,
                  batterieAutonomieReelleJours:
                      resBatterie?.autonomieReelleJours ?? 0,
                  batterieDodUtilise: resBatterie?.dodUtilise ?? 0,
                  batterieRendementUtilise: resBatterie?.rendementUtilise ?? 0,
                  batterieKTUtilise: resBatterie?.kTUtilise ?? 0,
                  batterieRegimeChargeReel: resBatterie?.regimeChargeReel ?? 0,
                  batterieRegimeChargeMax:
                      resBatterie?.regimeChargeMaxAdmis ?? 0,
                  batterieRegimeDechargeReel:
                      resBatterie?.regimeDechargeReel ?? 0,
                  batterieRegimeDechargeMax:
                      resBatterie?.regimeDechargeMaxAdmis ?? 0,
                  batterieTensionChargeMaxBanc:
                      resBatterie?.tensionChargeMaxBanc ?? 0,
                  batterieCoutKwhRestitue: resBatterie?.coutKwhRestitue ?? 0,
                  batterieDureeVieIndicative:
                      resBatterie?.dureeVieIndicative ?? 0,
                  onduleurNom: onduleurFinal?['nom'] ?? '',
                  onduleurTension: _safeDouble(onduleurFinal, 'tension', 0),
                  onduleurPuissanceUnitaire:
                      resOnduleur?.puissanceUnitaireOnduleur ?? 0,
                  onduleurPuissanceSurcharge:
                      resOnduleur?.puissanceSurchargeOnduleur ?? 0,
                  onduleurRendement: resOnduleur?.rendementOnduleur ?? 0,
                  onduleurCourantChargeurMax:
                      resOnduleur?.courantChargeurMax ?? 0,
                  onduleurNombreNecessaires:
                      resOnduleur?.nombreOnduleursNecessaires ?? 0,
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
                  puissanceSimultanee:
                      (resEnergie?.totalInstalledPower ?? 0) * _sim,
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
                  cableBatterieSection:
                      cableBatterie?.sectionRecommandeeMm2 ?? 0,
                  cableBatterieSectionMin:
                      cableBatterie?.sectionMinimaleCalculeeMm2 ?? 0,
                  cableAcSection: cableAc?.sectionRecommandeeMm2 ?? 0,
                  cableAcSectionMin: cableAc?.sectionMinimaleCalculeeMm2 ?? 0,
                  fusibleDc: protections?.calibreFusibleDc ?? 0,
                  disjoncteurAc: protections?.calibreDisjoncteurAc ?? 0,
                  surfaceTotale: _surfaceTotale,
                  surfaceAuSol: (resPv?.puissancePvInstallee ?? 0) / 1000 * 8,
                  productionJournaliere: _productionJournaliere,
                  tauxCouverture: _tauxCouverture,
                  productionAnnuelle: _productionJournaliere * 365,
                  productibleSpecifique: (resPv?.puissancePvInstallee ?? 0) > 0
                      ? (_productionJournaliere * 365) /
                          ((resPv?.puissancePvInstallee ?? 1) / 1000)
                      : 0,
                  groupeApplicable: resGroupe?.applicable ?? false,
                  groupeCourantChargeBatterie:
                      resGroupe?.courantChargeBatterie ?? 0,
                  groupePuissanceChargeBatterie:
                      resGroupe?.puissanceChargeBatterie ?? 0,
                  groupePuissanceGenMini1: resGroupe?.puissanceGenMini1 ?? 0,
                  groupePuissanceGenMini2: resGroupe?.puissanceGenMini2 ?? 0,
                  groupePuissanceMinimale: resGroupe?.puissanceMinimaleGen ?? 0,
                  groupeChargeMinimaleConseillee:
                      resGroupe?.chargeMinimaleConseillee ?? 0,
                  groupePuissanceConseillee:
                      resGroupe?.puissanceConseilleeGen ?? 0,
                  reseauApplicable:
                      _typeSysteme == 'Hybride' && _secours.contains('Réseau'),
                  budgetDisponible: _prixCatalogueDisponible(),
                  budgetModules: _calculerCout(
                      'Panneaux solaires', resPv?.nombreModules ?? 0),
                  budgetBatteries:
                      _calculerCout('Batteries', resBatterie?.totalUnites ?? 0),
                  budgetRegulateurs: _calculerCout(
                      'Régulateurs', resMppt?.nombreMpptNecessaires ?? 0),
                  budgetOnduleurs: _calculerCout('Onduleurs',
                      resOnduleur?.nombreOnduleursNecessaires ?? 0),
                  budgetSousTotal: _calculerSousTotalEquipements(),
                  budgetCables: _budgetCables(),
                  budgetTotal: _budgetTotal(),
                  budgetParWc: (resPv?.puissancePvInstallee ?? 0) > 0
                      ? _budgetTotal() / (resPv?.puissancePvInstallee ?? 1)
                      : 0,
                  budgetInstallation: _calculerSousTotalEquipements() * 0.15,
                  alerteRegulateur: alerteReg,
                  alerteTensionBus: alerteTension,
                  mpptCourantParMppt: resMppt?.courantParMppt ?? 0,
                  mpptStringsMaxParMppt: resMppt?.stringsMaxParMppt ?? 0,
                  mpptCourantTotal: resMppt?.courantMpptRecommande ?? 0,
                  statutGlobalOk: _statutGlobalOk(),
                );
                await PdfService.genererRapport(rapport);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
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
              children: const [
                Icon(Icons.smart_toy, color: Color(0xFF1E3A5F), size: 22),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'EXPLICATION DE L\'INSTALLATION',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3A5F),
                    ),
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(thickness: 1),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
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
                onPressed: () async {
                  setState(() => _isLoadingIA = true);
                  final text = await AiService.expliquerResultats(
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
                    typePanneau: moduleFinal?['nom'] ?? 'Standard',
                    typeBatterie: batterieFinale?['nom'] ?? 'Standard',
                    typeOnduleur: onduleurFinal?['nom'] ?? 'Standard',
                    tensionBus: _tensionBus,
                  );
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
          ],
        ),
      ),
    );
  }

  Widget _buildOptimisationsCard() {
    if (_optimisations.isEmpty) {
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
                children: const [
                  Icon(Icons.check_circle, color: Color(0xFF00C853), size: 22),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text('OPTIMISATIONS & RECOMMANDATIONS',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E3A5F))),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(thickness: 1),
              ),
              _buildDataRow('Statut', 'Aucune optimisation nécessaire',
                  isOk: true),
              _buildDataRow('Message',
                  'Votre dimensionnement est optimal selon les critères du guide.'),
            ],
          ),
        ),
      );
    }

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
              children: const [
                Icon(Icons.lightbulb, color: Color(0xFF00C853), size: 22),
                SizedBox(width: 10),
                Expanded(
                  child: Text('OPTIMISATIONS & RECOMMANDATIONS',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E3A5F))),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(thickness: 1),
            ),
            ..._optimisations.map((opt) {
              final Color couleurFond;
              final Color couleurTexte;
              final IconData icone;

              switch (opt.niveau) {
                case 'critical':
                  couleurFond = const Color(0xFFFFEBEE);
                  couleurTexte = Colors.red.shade900;
                  icone = Icons.error;
                  break;
                case 'warning':
                  couleurFond = const Color(0xFFFFF3E0);
                  couleurTexte = Colors.orange.shade900;
                  icone = Icons.warning;
                  break;
                case 'info':
                  couleurFond = const Color(0xFFE3F2FD);
                  couleurTexte = Colors.blue.shade900;
                  icone = Icons.info;
                  break;
                default:
                  couleurFond = const Color(0xFFC8E6C9);
                  couleurTexte = Colors.green.shade900;
                  icone = Icons.check_circle;
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: couleurFond,
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: couleurTexte.withValues(alpha: 0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icone, color: couleurTexte, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(opt.titre,
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: couleurTexte,
                                  fontSize: 14)),
                          const SizedBox(height: 4),
                          Text(opt.description,
                              style: const TextStyle(
                                  fontSize: 13, color: Colors.black87)),
                          if (opt.actionRecommandee != null) ...[
                            const SizedBox(height: 6),
                            Text('💡 ${opt.actionRecommandee}',
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                    color: Colors.black54)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildTableauIntermediaireCard() {
    final tableau = _calculerTableauIntermediaire();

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
              children: const [
                Icon(Icons.table_chart, color: Color(0xFF1E3A5F), size: 22),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                      '12. CALCULS INTERMÉDIAIRES — choix du nombre de modules en série',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E3A5F))),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(thickness: 1),
            ),
            if (tableau.isEmpty)
              const Center(
                  child:
                      Text('Complétez les données pour afficher le tableau.'))
            else ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 12),
                      decoration: BoxDecoration(
                          color: const Color(0xFF2C3E50),
                          borderRadius: BorderRadius.circular(4)),
                      child: Row(
                        children: const [
                          SizedBox(
                              width: 60,
                              child: Text('Ns testé',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13))),
                          SizedBox(
                              width: 80,
                              child: Text('Faisable (1/0)',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13))),
                          SizedBox(
                              width: 120,
                              child: Text('Nombre de modules',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13))),
                          SizedBox(
                              width: 80,
                              child: Text('Np (strings)',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13))),
                          SizedBox(
                              width: 120,
                              child: Text('Puissance installée (Wc)',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13))),
                        ],
                      ),
                    ),
                    ...tableau.map((row) {
                      final bool faisable = row['faisable'] == 1;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 6, horizontal: 12),
                        decoration: BoxDecoration(
                          color: faisable
                              ? (row['ns'] % 2 == 0
                                  ? Colors.white
                                  : const Color(0xFFF8F9FA))
                              : Colors.red.withOpacity(0.1),
                          border: const Border(
                              bottom: BorderSide(color: Colors.black12)),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                                width: 60,
                                child: Text('${row['ns']}',
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold))),
                            SizedBox(
                                width: 80,
                                child: Icon(
                                    faisable
                                        ? Icons.check_circle
                                        : Icons.cancel,
                                    color: faisable ? Colors.green : Colors.red,
                                    size: 18)),
                            SizedBox(
                                width: 120,
                                child: Text('${row['nbModulesArrondi']}',
                                    style: const TextStyle(fontSize: 13))),
                            SizedBox(
                                width: 80,
                                child: Text('${row['stringsParallele']}',
                                    style: const TextStyle(fontSize: 13))),
                            SizedBox(
                                width: 120,
                                child: Text(
                                    '${row['puissanceInstallee'].toStringAsFixed(0)}',
                                    style: const TextStyle(fontSize: 13))),
                          ],
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Ns = modules en série, Np = strings en parallèle.',
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
            ],
          ],
        ),
      ),
    );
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
      // Badge court : toujours sur une seule ligne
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
          // Téléphone : libellé au-dessus, valeur dessous (retour à la ligne)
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
        // Grand écran : libellé à gauche, valeur à droite (largeur bornée)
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
      final q = b.unite == 'm'
          ? b.quantite.toStringAsFixed(1)
          : b.quantite.toStringAsFixed(0);
      if (b.produit == null) return '$q ${b.unite} — absent du catalogue';
      if (b.prixUnitaire <= 0) return '$q ${b.unite} — prix non renseigné';
      return '$q ${b.unite} × ${b.prixUnitaire.toStringAsFixed(2)} \$ = ${b.cout.toStringAsFixed(0)} \$';
    }

    return _buildInfoCard(
        '  ACCESSOIRES ET MATÉRIEL DE RACCORDEMENT', Icons.handyman, [
      ...besoins.map((b) => _buildDataRow(b.designation, valeur(b),
          comment: b.note.isEmpty ? null : b.note)),
      _buildDataRow('Total accessoires chiffrés',
          '${_coutAccessoires().toStringAsFixed(0)} \$',
          isBold: true),
      if (manquants.isNotEmpty)
        _buildDataRow('Statut',
            '${manquants.length} accessoire(s) à ajouter dans le Catalogue (catégorie Accessoires)',
            isOk: false),
    ]);
  }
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
