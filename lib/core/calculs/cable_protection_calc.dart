// lib/core/calculs/cable_protection_calc.dart
//
// Corrections par rapport à la version précédente :
//  1. AC triphasé géré (courant par phase = S / (3 × 230), chute sur 400 V).
//  2. La section retenue respecte DEUX critères : la chute de tension ET le
//     courant admissible (le câble doit supporter le calibre de sa protection).
//  3. La chute de tension affichée est calculée avec la section RETENUE
//     (avant, elle était calculée avec la section de départ, ex. 4 mm²).
//  4. Au-delà de 240 mm², possibilité de câbles en parallèle (batterie).
//
// ⚠️ Fichier non compilé ici : à tester dans votre projet.
// ⚠️ Les courants admissibles sont INDICATIFS (cuivre, méthode C, 30 °C, avec
//    un facteur de correction de 0,90). À vérifier avec la norme locale.

import 'dart:math' as math;

class CableResult {
  final double chuteTensionVolts;
  final double chuteTensionPourcent; // calculée avec la section RETENUE
  final bool chuteTensionOk;
  final double sectionRecommandeeMm2; // section d'UN conducteur
  // Critère « chute de tension » seul (section totale mini)
  final double sectionMinimaleCalculeeMm2;

  // Nouveaux champs (facultatifs : les anciens appels restent valides)
  final int nbConducteursParallele;
  final double sectionCourantMm2; // critère « courant admissible » seul
  final double courantAdmissibleA; // courant admissible total retenu
  final double courantRequisA; // courant que le câble doit supporter

  CableResult({
    required this.chuteTensionVolts,
    required this.chuteTensionPourcent,
    required this.chuteTensionOk,
    required this.sectionRecommandeeMm2,
    required this.sectionMinimaleCalculeeMm2,
    this.nbConducteursParallele = 1,
    this.sectionCourantMm2 = 0.0,
    this.courantAdmissibleA = 0.0,
    this.courantRequisA = 0.0,
  });

  static String _fmt(double s) =>
      s == s.roundToDouble() ? s.toStringAsFixed(0) : s.toString();

  /// Ex. « 10 mm² » ou « 2 × 240 mm² » (câbles en parallèle)
  String get libelleSection => nbConducteursParallele > 1
      ? '$nbConducteursParallele × ${_fmt(sectionRecommandeeMm2)} mm²'
      : '${_fmt(sectionRecommandeeMm2)} mm²';
}

class ProtectionResult {
  final double calibreFusibleDc;
  final double calibreDisjoncteurAc;
  final bool differentielRequis;
  final bool parafoudreRequis;

  // Valeurs exactes calculées avant normalisation
  final double fusibleDcCalcule;
  final double disjoncteurAcCalcule;

  ProtectionResult({
    required this.calibreFusibleDc,
    required this.calibreDisjoncteurAc,
    required this.differentielRequis,
    required this.parafoudreRequis,
    required this.fusibleDcCalcule,
    required this.disjoncteurAcCalcule,
  });
}

class CableProtectionCalculator {
  // Constantes
  static const double resistiviteCuivre = 0.021; // 70°C, selon le Guide
  static const double resistiviteAlu = 0.0282;

  // Sections normalisées disponibles dans le commerce (mm²)
  static const List<double> sectionsNormalisees = [
    1.5,
    2.5,
    4,
    6,
    10,
    16,
    25,
    35,
    50,
    70,
    95,
    120,
    150,
    185,
    240
  ];

  // Courants admissibles indicatifs (A), même ordre que sectionsNormalisees.
  // Cuivre, isolant PVC/XLPE, pose méthode C, 30 °C.
  static const List<double> admissible2Conducteurs = [
    19.5,
    27,
    36,
    46,
    63,
    85,
    112,
    138,
    168,
    213,
    258,
    299,
    344,
    392,
    461
  ]; // DC et monophasé
  static const List<double> admissible3Conducteurs = [
    17.5,
    24,
    32,
    41,
    57,
    76,
    101,
    125,
    151,
    192,
    232,
    269,
    309,
    353,
    415
  ]; // triphasé

  // Calibres normalisés de fusibles/disjoncteurs (A)
  static const List<double> calibresNormalises = [
    6,
    10,
    16,
    20,
    25,
    32,
    40,
    50,
    63,
    80,
    100,
    125,
    160,
    200,
    250,
    320,
    400,
    500,
    630,
    800,
    1000,
    1250,
    1600,
    2000,
    2500
  ];

  /// Premier calibre normalisé ≥ [ampere]
  static double calibreNormalise(double ampere) => calibresNormalises
      .firstWhere((c) => c >= ampere, orElse: () => calibresNormalises.last);

  // ==========================================
  // 1. CALCUL DES CÂBLES
  // ==========================================
  /// [tensionVolts] : DC = tension du circuit ; AC monophasé = 230 ;
  /// AC triphasé = 400 (tension entre phases).
  /// [sectionChoisieMm2] : section minimale d'usage (plancher), ex. 4 mm² en PV.
  /// [calibreProtectionA] : calibre de la protection du circuit. Le câble doit
  /// supporter ce courant (Iz ≥ In). Si 0, on prend le courant de service.
  /// [autoriserParalleles] : permet plusieurs conducteurs en parallèle quand
  /// 240 mm² ne suffit pas (typiquement la batterie).
  static CableResult calculerCable({
    required double longueurMetres,
    required double courantAmperes,
    required double tensionVolts,
    required bool estDc, // true pour DC, false pour AC
    required bool estTriphase, // Uniquement pour AC
    required double chuteMaxPourcent, // ex: 1.5% pour DC, 3% pour AC
    required double sectionChoisieMm2, // plancher de section
    double calibreProtectionA = 0.0,
    bool autoriserParalleles = false,
    double facteurCorrection = 0.90,
    double cosPhi = 0.8,
  }) {
    final double rho = resistiviteCuivre;

    // Coefficient de la formule : ΔU = k × ρ × L × I / S
    final double k =
        estDc ? 2.0 : (estTriphase ? 1.732 * cosPhi : 2.0 * cosPhi);

    final double fraction = chuteMaxPourcent / 100.0;

    // Critère 1 : chute de tension (section totale minimale)
    final double sectionChute = (tensionVolts > 0 && fraction > 0)
        ? (k * rho * longueurMetres * courantAmperes) /
            (tensionVolts * fraction)
        : 0.0;

    // Critère 2 : courant admissible
    final double courantRequis =
        calibreProtectionA > 0 ? calibreProtectionA : courantAmperes;
    final List<double> tableI = (!estDc && estTriphase)
        ? admissible3Conducteurs
        : admissible2Conducteurs;

    double iz(int index, int nb) => tableI[index] * facteurCorrection * nb;

    // Section « courant seul » (un conducteur), pour affichage
    double sectionCourant = sectionsNormalisees.last;
    for (int i = 0; i < sectionsNormalisees.length; i++) {
      if (iz(i, 1) >= courantRequis) {
        sectionCourant = sectionsNormalisees[i];
        break;
      }
    }

    // Choix : d'abord le MOINS de conducteurs en parallèle (1 si possible),
    // puis la plus petite section qui respecte les deux critères.
    final int nbMax = autoriserParalleles ? 12 : 1;
    int meilleurNb = 0;
    int meilleurIdx = 0;
    for (int nbEssai = 1; nbEssai <= nbMax && meilleurNb == 0; nbEssai++) {
      for (int i = 0; i < sectionsNormalisees.length; i++) {
        final double s = sectionsNormalisees[i];
        if (s < sectionChoisieMm2) continue;
        if (nbEssai * s < sectionChute) continue;
        if (iz(i, nbEssai) < courantRequis) continue;
        meilleurNb = nbEssai;
        meilleurIdx = i;
        break;
      }
    }

    int nb;
    double section;
    if (meilleurNb == 0) {
      // Aucun câble ne convient : on garde le plus gros (alerte à l'écran)
      nb = nbMax;
      section = sectionsNormalisees.last;
    } else {
      nb = meilleurNb;
      section = sectionsNormalisees[meilleurIdx];
    }

    // Chute de tension avec la section RETENUE
    final double chuteVolts =
        (k * rho * longueurMetres * courantAmperes) / (nb * section);
    final double chutePourcent =
        tensionVolts > 0 ? (chuteVolts / tensionVolts) * 100 : 0.0;
    final bool ok = chutePourcent <= chuteMaxPourcent + 1e-9;

    final int idxRetenu = math.max(0, sectionsNormalisees.indexOf(section));

    return CableResult(
      chuteTensionVolts: chuteVolts,
      chuteTensionPourcent: chutePourcent,
      chuteTensionOk: ok,
      sectionRecommandeeMm2: section,
      sectionMinimaleCalculeeMm2: sectionChute,
      nbConducteursParallele: nb,
      sectionCourantMm2: sectionCourant,
      courantAdmissibleA: iz(idxRetenu, nb),
      courantRequisA: courantRequis,
    );
  }

  // ==========================================
  // 2. CALCUL DES PROTECTIONS
  // ==========================================
  /// [puissanceOnduleurVa] : puissance apparente SANS marge (la marge de 25 %
  /// est appliquée ici, une seule fois).
  /// [tensionAc] : tension simple (230 V). En triphasé, le courant par phase
  /// est S / (3 × 230).
  static ProtectionResult calculerProtections({
    required double courantNominalPv, // Isc du champ PV
    required double courantNominalBatterie, // Courant max de la batterie
    required double puissanceOnduleurVa, // Puissance apparente (VA)
    required double tensionAc, // 230V par défaut
    bool estTriphase = false,
  }) {
    // --- PROTECTIONS DC (Fusibles) ---
    // Règle : Fusible = 1.25 * Isc (pour le PV) ou 1.25 * I_batterie
    final double fusiblePv = courantNominalPv * 1.25;
    final double fusibleBatterie = courantNominalBatterie * 1.25;

    // On prend le plus grand des deux
    final double calibreFusibleCalcule =
        fusiblePv > fusibleBatterie ? fusiblePv : fusibleBatterie;

    final double calibreFusibleNormalise =
        calibreNormalise(calibreFusibleCalcule);

    // --- PROTECTIONS AC (Disjoncteurs) ---
    // Monophasé : I = S / U ; triphasé : I (par phase) = S / (3 × U)
    final double courantAc = estTriphase
        ? puissanceOnduleurVa / (3 * tensionAc)
        : puissanceOnduleurVa / tensionAc;
    final double disjoncteurAcCalcule = courantAc * 1.25;

    final double disjoncteurAcNormalise =
        calibreNormalise(disjoncteurAcCalcule);

    // Différentiel 30mA : Obligatoire en France (et recommandé partout)
    const bool differentielRequis = true;

    // Parafoudre : Fortement recommandé en RDC (orages fréquents)
    const bool parafoudreRequis = true;

    return ProtectionResult(
      calibreFusibleDc: calibreFusibleNormalise,
      calibreDisjoncteurAc: disjoncteurAcNormalise,
      differentielRequis: differentielRequis,
      parafoudreRequis: parafoudreRequis,
      fusibleDcCalcule: calibreFusibleCalcule,
      disjoncteurAcCalcule: disjoncteurAcCalcule,
    );
  }
}
