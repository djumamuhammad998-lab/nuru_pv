// lib/core/calculs/cable_protection_calc.dart

class CableResult {
  final double chuteTensionVolts;
  final double chuteTensionPourcent;
  final bool chuteTensionOk;
  final double sectionRecommandeeMm2;

  // NOUVEAU : Pour afficher la section minimale calculée (ex: 1.91 mm²)
  final double sectionMinimaleCalculeeMm2;

  CableResult({
    required this.chuteTensionVolts,
    required this.chuteTensionPourcent,
    required this.chuteTensionOk,
    required this.sectionRecommandeeMm2,
    required this.sectionMinimaleCalculeeMm2, // Ajouté
  });
}

class ProtectionResult {
  final double calibreFusibleDc;
  final double calibreDisjoncteurAc;
  final bool differentielRequis;
  final bool parafoudreRequis;

  // NOUVEAU : Pour afficher les valeurs exactes calculées avant normalisation
  final double fusibleDcCalcule;
  final double disjoncteurAcCalcule;

  ProtectionResult({
    required this.calibreFusibleDc,
    required this.calibreDisjoncteurAc,
    required this.differentielRequis,
    required this.parafoudreRequis,
    required this.fusibleDcCalcule, // Ajouté
    required this.disjoncteurAcCalcule, // Ajouté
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
    400
  ];

  // ==========================================
  // 1. CALCUL DES CÂBLES (Chute de tension)
  // ==========================================
  static CableResult calculerCable({
    required double longueurMetres,
    required double courantAmperes,
    required double tensionVolts,
    required bool estDc, // true pour DC, false pour AC
    required bool estTriphase, // Uniquement pour AC
    required double chuteMaxPourcent, // ex: 1.5% pour DC, 3% pour AC
    required double sectionChoisieMm2, // La section actuelle du câble
  }) {
    double resistivite = resistiviteCuivre;
    double chuteVolts = 0.0;

    // Formule de chute de tension
    if (estDc) {
      // DC : Delta U = (2 * rho * L * I) / S
      chuteVolts = (2 * resistivite * longueurMetres * courantAmperes) /
          sectionChoisieMm2;
    } else {
      if (estTriphase) {
        // AC Triphasé : Delta U = (sqrt(3) * rho * L * I * cosPhi) / S
        // On suppose cosPhi = 0.8 par défaut
        chuteVolts =
            (1.732 * resistivite * longueurMetres * courantAmperes * 0.8) /
                sectionChoisieMm2;
      } else {
        // AC Monophasé : Delta U = (2 * rho * L * I * cosPhi) / S
        chuteVolts = (2 * resistivite * longueurMetres * courantAmperes * 0.8) /
            sectionChoisieMm2;
      }
    }

    double chutePourcent = (chuteVolts / tensionVolts) * 100;
    bool ok = chutePourcent <= chuteMaxPourcent;

    // Calcul de la section minimale recommandée pour respecter la chute max
    double sectionMin = 0.0;
    if (estDc) {
      sectionMin = (2 * resistivite * longueurMetres * courantAmperes) /
          (tensionVolts * (chuteMaxPourcent / 100));
    } else if (estTriphase) {
      sectionMin =
          (1.732 * resistivite * longueurMetres * courantAmperes * 0.8) /
              (tensionVolts * (chuteMaxPourcent / 100));
    } else {
      sectionMin = (2 * resistivite * longueurMetres * courantAmperes * 0.8) /
          (tensionVolts * (chuteMaxPourcent / 100));
    }

    // On arrondit à la section normalisée supérieure
    double sectionRecommandee = sectionsNormalisees.firstWhere(
      (s) => s >= sectionMin,
      orElse: () => sectionsNormalisees.last,
    );

    return CableResult(
      chuteTensionVolts: chuteVolts,
      chuteTensionPourcent: chutePourcent,
      chuteTensionOk: ok,
      sectionRecommandeeMm2: sectionRecommandee,
      sectionMinimaleCalculeeMm2: sectionMin, // Ajouté
    );
  }

  // ==========================================
  // 2. CALCUL DES PROTECTIONS
  // ==========================================
  static ProtectionResult calculerProtections({
    required double courantNominalPv, // Isc du champ PV
    required double courantNominalBatterie, // Courant max de la batterie
    required double puissanceOnduleurVa, // Puissance de l'onduleur
    required double tensionAc, // 230V par défaut
  }) {
    // --- PROTECTIONS DC (Fusibles) ---
    // Règle : Fusible = 1.25 * Isc (pour le PV) ou 1.25 * I_batterie
    double fusiblePv = courantNominalPv * 1.25;
    double fusibleBatterie = courantNominalBatterie * 1.25;

    // On prend le plus grand des deux
    double calibreFusibleCalcule =
        fusiblePv > fusibleBatterie ? fusiblePv : fusibleBatterie;

    // Normalisation du calibre du fusible (le premier calibre >= calibre calculé)
    double calibreFusibleNormalise = calibresNormalises.firstWhere(
      (c) => c >= calibreFusibleCalcule,
      orElse: () => calibresNormalises.last,
    );

    // --- PROTECTIONS AC (Disjoncteurs) ---
    // Courant AC = P / U
    double courantAc = puissanceOnduleurVa / tensionAc;
    double disjoncteurAcCalcule = courantAc * 1.25;

    // Normalisation du calibre du disjoncteur
    double disjoncteurAcNormalise = calibresNormalises.firstWhere(
      (c) => c >= disjoncteurAcCalcule,
      orElse: () => calibresNormalises.last,
    );

    // Différentiel 30mA : Obligatoire en France (et recommandé partout)
    bool differentielRequis = true;

    // Parafoudre : Fortement recommandé en RDC (orages fréquents)
    bool parafoudreRequis = true;

    return ProtectionResult(
      calibreFusibleDc: calibreFusibleNormalise,
      calibreDisjoncteurAc: disjoncteurAcNormalise,
      differentielRequis: differentielRequis,
      parafoudreRequis: parafoudreRequis,
      fusibleDcCalcule: calibreFusibleCalcule, // Ajouté
      disjoncteurAcCalcule: disjoncteurAcCalcule, // Ajouté
    );
  }
}
