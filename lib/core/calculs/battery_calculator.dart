// lib/core/calculs/battery_calculator.dart

class BatteryResult {
  final double capaciteNecessaireWh;
  final double capaciteNecessaireAh;
  final int unitesEnSerie;
  final int branchesEnParallele;
  final int totalUnites;
  final double tensionReelleParc;
  final double capaciteInstalleeAh;
  final double capaciteInstalleeWh;

  // Variables pour les contrôles de cohérence
  final double autonomieReelleJours;
  final double regimeChargeReel;
  final double regimeDechargeReel;
  final double consommationNuitWh;
  final double energieUtileWh;

  // Champs pour les 39 lignes de l'Excel
  final double courantChargeMaxPv;
  final double ratioCapaciteCourant;
  final int branchesParalleleRegimeCharge;
  final double regimeChargeMaxAdmis;
  final double regimeDechargeMaxAdmis;
  final double tensionChargeMaxPar12V;
  final double tensionChargeMaxBanc;
  final double coutKwhRestitue;
  final double dureeVieIndicative;

  // ✅ NOUVEAU : paramètres réellement utilisés selon la technologie
  final double dodUtilise;
  final double rendementUtilise;
  final double kTUtilise;

  BatteryResult({
    required this.capaciteNecessaireWh,
    required this.capaciteNecessaireAh,
    required this.unitesEnSerie,
    required this.branchesEnParallele,
    required this.totalUnites,
    required this.tensionReelleParc,
    required this.capaciteInstalleeAh,
    required this.capaciteInstalleeWh,
    required this.autonomieReelleJours,
    required this.regimeChargeReel,
    required this.regimeDechargeReel,
    required this.consommationNuitWh,
    required this.energieUtileWh,
    required this.courantChargeMaxPv,
    required this.ratioCapaciteCourant,
    required this.branchesParalleleRegimeCharge,
    required this.regimeChargeMaxAdmis,
    required this.regimeDechargeMaxAdmis,
    required this.tensionChargeMaxPar12V,
    required this.tensionChargeMaxBanc,
    required this.coutKwhRestitue,
    required this.dureeVieIndicative,
    required this.dodUtilise,
    required this.rendementUtilise,
    required this.kTUtilise,
  });
}

class BatteryCalculator {
  static BatteryResult calculer({
    required double energieJournaliereWh,
    required double tensionBus,
    required double autonomieJours,
    required double rendementOnduleur,
    required double tensionUnite,
    required double capaciteUniteAh,
    required double puissanceOnduleurW,
    required double consommationNuitWh,
    required double puissancePvWc,
    required String technologie,
  }) {
    // ==================== PARAMÈTRES PAR TECHNOLOGIE (Guide §6.4–6.5) ====================
    double dod, rendement, kT;
    double ratioCI, cRateCharge, cRateDecharge, vChargeMax;
    double coutKwh, dureeVie;

    switch (technologie) {
      case 'LiFePO4':
        dod = 0.80;
        rendement = 0.95;
        kT = 1.00;
        ratioCI = 2.0;
        cRateCharge = 0.50;
        cRateDecharge = 1.00;
        vChargeMax = 14.6;
        coutKwh = 0.12;
        dureeVie = 12.0;
        break;
      case 'AGM':
      case 'Gel':
      case 'AGM / Gel':
        dod = 0.50;
        rendement = 0.85;
        kT = 0.95;
        ratioCI = 5.0;
        cRateCharge = 0.20;
        cRateDecharge = 0.20;
        vChargeMax = 14.4;
        coutKwh = 0.20;
        dureeVie = 4.0;
        break;
      case 'OPzS':
      case 'OPzV':
      case 'OPzS / OPzV':
        dod = 0.50;
        rendement = 0.85;
        kT = 0.95;
        ratioCI = 5.0;
        cRateCharge = 0.20;
        cRateDecharge = 0.20;
        vChargeMax = 15.0;
        coutKwh = 0.20;
        dureeVie = 10.0;
        break;
      default:
        dod = 0.80;
        rendement = 0.95;
        kT = 1.00;
        ratioCI = 2.0;
        cRateCharge = 0.50;
        cRateDecharge = 1.00;
        vChargeMax = 14.6;
        coutKwh = 0.12;
        dureeVie = 12.0;
    }

    // 1. Énergie vue par la batterie
    double eDC = energieJournaliereWh / rendementOnduleur;

    // 2. Capacité nécessaire en Wh
    double capaciteWh = (eDC * autonomieJours) / (dod * rendement * kT);

    // 3. Capacité nécessaire en Ah
    double capaciteAh = capaciteWh / tensionBus;

    // 4. Configuration (Séries et Parallèles)
    int unitesSerie = (tensionBus / tensionUnite).ceil();
    if (unitesSerie < 1) unitesSerie = 1;

    int branchesParallele = (capaciteAh / capaciteUniteAh).ceil();
    if (branchesParallele < 1) branchesParallele = 1;

    int total = unitesSerie * branchesParallele;

    // 5. Valeurs réelles installées
    double tensionReelle = unitesSerie * tensionUnite;
    double capaciteInstalleeAh = branchesParallele * capaciteUniteAh;
    double capaciteInstalleeWh = capaciteInstalleeAh * tensionReelle;

    // 6. Calculs pour les contrôles de cohérence
    double energieUtile = capaciteInstalleeWh * dod * rendement * kT;
    double autonomieReelle = (eDC > 0) ? (energieUtile / eDC) : 0.0;

    double courantCharge =
        (tensionReelle > 0) ? (puissancePvWc / tensionReelle) : 0.0;
    double regimeCharge =
        (capaciteInstalleeAh > 0) ? (courantCharge / capaciteInstalleeAh) : 0.0;

    double courantDecharge =
        (tensionReelle > 0) ? (puissanceOnduleurW / tensionReelle) : 0.0;
    double regimeDecharge = (capaciteInstalleeAh > 0)
        ? (courantDecharge / capaciteInstalleeAh)
        : 0.0;

    // 7. Calculs pour les 39 lignes Excel
    // Branches en parallèle pour le régime de charge
    int branchesParalleleRegimeCharge =
        (courantCharge / (capaciteUniteAh / ratioCI)).ceil();
    if (branchesParalleleRegimeCharge < 1) branchesParalleleRegimeCharge = 1;

    double tensionChargeMaxBanc = vChargeMax * unitesSerie;

    return BatteryResult(
      capaciteNecessaireWh: capaciteWh,
      capaciteNecessaireAh: capaciteAh,
      unitesEnSerie: unitesSerie,
      branchesEnParallele: branchesParallele,
      totalUnites: total,
      tensionReelleParc: tensionReelle,
      capaciteInstalleeAh: capaciteInstalleeAh,
      capaciteInstalleeWh: capaciteInstalleeWh,
      autonomieReelleJours: autonomieReelle,
      regimeChargeReel: regimeCharge,
      regimeDechargeReel: regimeDecharge,
      consommationNuitWh: consommationNuitWh,
      energieUtileWh: energieUtile,
      courantChargeMaxPv: courantCharge,
      ratioCapaciteCourant: ratioCI,
      branchesParalleleRegimeCharge: branchesParalleleRegimeCharge,
      regimeChargeMaxAdmis: cRateCharge,
      regimeDechargeMaxAdmis: cRateDecharge,
      tensionChargeMaxPar12V: vChargeMax,
      tensionChargeMaxBanc: tensionChargeMaxBanc,
      coutKwhRestitue: coutKwh,
      dureeVieIndicative: dureeVie,
      dodUtilise: dod,
      rendementUtilise: rendement,
      kTUtilise: kT,
    );
  }
}
