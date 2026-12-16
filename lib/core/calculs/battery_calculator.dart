// lib/core/calculs/battery_calculator.dart

/// Paramètres de chaque technologie : source UNIQUE pour toute l'application.
/// Valeurs indicatives, à vérifier avec la fiche technique de la batterie
/// (surtout Plomb ouvert et Sodium-Ion).
class BatteryParams {
  final String famille;
  final double dod, rendement, kT;
  final double cRateCharge, cRateDecharge, vChargeMax;
  final double coutKwh, dureeVie;
  final double cChargeur, cChargeurMax; // courant de chargeur conseillé / max

  const BatteryParams(
      this.famille,
      this.dod,
      this.rendement,
      this.kT,
      this.cRateCharge,
      this.cRateDecharge,
      this.vChargeMax,
      this.coutKwh,
      this.dureeVie,
      this.cChargeur,
      this.cChargeurMax);

  bool get estPlomb => famille == 'Plomb';

  /// Autonomie conseillée plus courte (1–2 j au lieu de 2–3 j).
  bool get autonomieCourte => famille == 'Lithium' || famille == 'Sodium-Ion';

  static const Map<String, BatteryParams> table = {
    'LiFePO4': BatteryParams('Lithium', 0.80, 0.95, 1.00, 0.50, 1.00, 14.6, 0.12, 12.0, 0.50, 1.00),
    'NMC': BatteryParams('Lithium', 0.80, 0.95, 1.00, 0.50, 1.00, 16.8, 0.15, 8.0, 0.50, 1.00),
    'NCA': BatteryParams('Lithium', 0.80, 0.95, 1.00, 0.50, 1.00, 16.8, 0.15, 8.0, 0.50, 1.00),
    'LTO': BatteryParams('Lithium', 0.90, 0.98, 1.00, 1.00, 2.00, 11.6, 0.25, 20.0, 0.50, 1.00),
    'NiCd': BatteryParams('Nickel-Cadmium', 0.80, 0.80, 0.90, 0.20, 0.20, 14.5, 0.20, 15.0, 0.20, 0.30),
    'AGM': BatteryParams('Plomb', 0.50, 0.85, 0.95, 0.20, 0.20, 14.4, 0.20, 4.0, 0.20, 0.30),
    'Gel': BatteryParams('Plomb', 0.50, 0.85, 0.95, 0.20, 0.20, 14.4, 0.20, 4.0, 0.20, 0.30),
    'OPzS': BatteryParams('Plomb', 0.50, 0.85, 0.95, 0.20, 0.20, 15.0, 0.20, 10.0, 0.20, 0.30),
    'OPzV': BatteryParams('Plomb', 0.50, 0.85, 0.95, 0.20, 0.20, 15.0, 0.20, 10.0, 0.20, 0.30),
    'Plomb ouvert': BatteryParams('Plomb', 0.50, 0.80, 0.95, 0.20, 0.20, 14.8, 0.25, 4.0, 0.15, 0.20),
    'Sodium-Ion': BatteryParams('Sodium-Ion', 0.80, 0.92, 1.00, 0.50, 1.00, 15.8, 0.15, 8.0, 0.30, 0.50),
  };

  static BatteryParams pour(String technologie) {
    const alias = {'AGM / Gel': 'AGM', 'OPzS / OPzV': 'OPzS'};
    return table[alias[technologie] ?? technologie] ?? table['LiFePO4']!;
  }
}

/// Tension de bus conseillée selon la puissance installée (W).
double tensionBusConseillee(double puissanceW) =>
    puissanceW < 1000 ? 12.0 : (puissanceW < 3000 ? 24.0 : 48.0);

/// Ramène 12,8 / 25,6 / 51,2 V (LiFePO4) à 12 / 24 / 48 V.
double tensionNominale(double v) {
  final blocs = v / 12.8;
  return blocs >= 0.99 && (blocs - blocs.roundToDouble()).abs() < 0.01
      ? blocs.roundToDouble() * 12.0
      : v;
}

/// Vrai si des unités de [vUnite] volts peuvent former le bus en série.
bool uniteCompatibleBus(double vUnite, double bus) {
  if (vUnite <= 0) return false;
  final n = bus / tensionNominale(vUnite);
  return n >= 0.99 && (n - n.roundToDouble()).abs() < 0.01;
}

class BatteryResult {
  final double capaciteNecessaireWh;
  final double capaciteNecessaireAh;
  final int unitesEnSerie;
  final int branchesEnParallele;
  final int totalUnites;
  final double tensionReelleParc;
  final double capaciteInstalleeAh;
  final double capaciteInstalleeWh;

  final double autonomieReelleJours;
  final double regimeChargeReel;
  final double regimeDechargeReel;
  final double consommationNuitWh;
  final double energieUtileWh;

  final double courantChargeMaxPv;
  final double ratioCapaciteCourant;
  final int branchesParalleleRegimeCharge;
  final double regimeChargeMaxAdmis;
  final double regimeDechargeMaxAdmis;
  final double tensionChargeMaxPar12V;
  final double tensionChargeMaxBanc;
  final double coutKwhRestitue;
  final double dureeVieIndicative;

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
    // ==================== PARAMÈTRES PAR TECHNOLOGIE ====================
    final p = BatteryParams.pour(technologie);
    final double dod = p.dod, rendement = p.rendement, kT = p.kT;
    final double cRateCharge = p.cRateCharge, cRateDecharge = p.cRateDecharge;
    final double ratioCI = 1 / cRateCharge;
    final double vChargeMax = p.vChargeMax;
    final double coutKwh = p.coutKwh, dureeVie = p.dureeVie;

    double eDC = energieJournaliereWh / rendementOnduleur;
    double capaciteWh = (eDC * autonomieJours) / (dod * rendement * kT);
    double capaciteAh = capaciteWh / tensionBus;

    int unitesSerie = (tensionBus / tensionUnite).ceil();
    if (unitesSerie < 1) unitesSerie = 1;

    int branchesParallele = (capaciteAh / capaciteUniteAh).ceil();
    if (branchesParallele < 1) branchesParallele = 1;

    int total = unitesSerie * branchesParallele;

    double tensionReelle = unitesSerie * tensionUnite;
    double capaciteInstalleeAh = branchesParallele * capaciteUniteAh;
    double capaciteInstalleeWh = capaciteInstalleeAh * tensionReelle;

    double energieUtile = capaciteInstalleeWh * dod * rendement * kT;
    double autonomieReelle = (eDC > 0) ? (energieUtile / eDC) : 0.0;

    double courantCharge = (tensionReelle > 0) ? (puissancePvWc / tensionReelle) : 0.0;
    double regimeCharge = (capaciteInstalleeAh > 0) ? (courantCharge / capaciteInstalleeAh) : 0.0;

    double courantDecharge = (tensionReelle > 0) ? (puissanceOnduleurW / tensionReelle) : 0.0;
    double regimeDecharge = (capaciteInstalleeAh > 0) ? (courantDecharge / capaciteInstalleeAh) : 0.0;

    int branchesParalleleRegimeCharge = (courantCharge / (capaciteUniteAh / ratioCI)).ceil();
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