import '../models/load_item.dart';
import '../models/site_data.dart';
import 'energy_calculator.dart';
import 'pv_calculator.dart';
import 'battery_calculator.dart';
import '../constants/calc_constants.dart'; // Assurez-vous que le chemin est correct

class NuruPvResult {
  final EnergyResult energy;
  final PvResult pv;
  final BatteryResult battery;
  final double tensionBus;
  final double performanceRatio;
  final double margeCroissance;
  final double facteurSimultaneite;
  final double autonomieJours;
  final String technologieBatterie;

  NuruPvResult({
    required this.energy,
    required this.pv,
    required this.battery,
    required this.tensionBus,
    required this.performanceRatio,
    required this.margeCroissance,
    required this.facteurSimultaneite,
    required this.autonomieJours,
    required this.technologieBatterie,
  });
}

class GlobalCalculator {
  static NuruPvResult dimensionner({
    required List<LoadItem> charges,
    required SiteData site,
    required String technologieBatterie,
    required CalcConstants constantes, // <--- LA VIRGULE EST AJOUTÉE ICI
    // Module PV (paramètres du catalogue)
    required double puissanceModuleWc,
    required double vocModule,
    required double vmpModule,
    required double coefTempVoc,
    required double coefTempVmp,
    required double iscModule,
    // Autres paramètres
    double? tensionBusForcee,
    double margeCroissance = 0.0,
    double facteurSimultaneite = 1.0,
    double autonomieJours = 1.0,
    double performanceRatio = 0.65,
    double vMpptMax = 150.0,
    // Batterie (paramètres du catalogue)
    double tensionUniteBatterie = 12.8,
    double capaciteUniteBatterie = 100.0,
  }) {
    // 1. Calcul des charges (bilan énergétique)
    final energyRes = EnergyCalculator.calculate(
      charges,
      margeCroissance: margeCroissance,
      facteurSimultaneite: facteurSimultaneite,
    );

    // 2. Détermination de la tension du bus
    double tensionBus;
    if (tensionBusForcee != null) {
      tensionBus = tensionBusForcee;
    } else {
      if (energyRes.totalInstalledPower < 1000) {
        tensionBus = 12.0;
      } else if (energyRes.totalInstalledPower < 3000) {
        tensionBus = 24.0;
      } else {
        tensionBus = 48.0;
      }
    }

    // 3. Calcul du champ PV
    final pvRes = PvCalculator.calculer(
      energieJournaliereWh: energyRes.totalEnergy,
      site: site,
      puissanceModuleWc: puissanceModuleWc,
      vocModule: vocModule,
      vmpModule: vmpModule,
      coefTempVoc: coefTempVoc,
      coefTempVmp: coefTempVmp,
      vBus: tensionBus,
      vMpptMax: vMpptMax,
      iscModule: iscModule,
      performanceRatio: performanceRatio,
    );

    // 4. Calcul de la batterie
    final batteryRes = BatteryCalculator.calculer(
      energieJournaliereWh: energyRes.totalEnergy,
      tensionBus: tensionBus,
      autonomieJours: autonomieJours,
      rendementOnduleur: 0.90,
      tensionUnite: tensionUniteBatterie,
      capaciteUniteAh: capaciteUniteBatterie,
      puissanceOnduleurW: energyRes.powerForInverter,
      consommationNuitWh: energyRes.totalEnergyNight,
      puissancePvWc: pvRes.puissancePvInstallee,
      technologie: technologieBatterie,
    );

    return NuruPvResult(
      energy: energyRes,
      pv: pvRes,
      battery: batteryRes,
      tensionBus: tensionBus,
      performanceRatio: performanceRatio,
      margeCroissance: margeCroissance,
      facteurSimultaneite: facteurSimultaneite,
      autonomieJours: autonomieJours,
      technologieBatterie: technologieBatterie,
    );
  }
}
