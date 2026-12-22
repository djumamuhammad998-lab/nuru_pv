import '../models/site_data.dart';

class PvResult {
  final double puissancePvNecessaire; // Puissance théorique calculée
  final double puissancePvInstallee; // Puissance réelle (Nb modules * P module)
  final int nombreModules; // Nombre total de modules APRÈS arrangement
  final int modulesEnSerie; // Ns
  final int stringsEnParallele; // Np
  final double tensionVocFroid; // Tension max d'un string (à froid)
  final double tensionVmpChaud; // Tension min d'un string (à chaud)
  final bool
      alerteTension; // Si le système ne peut pas fonctionner correctement

  // NOUVEAU : Pour afficher tous les détails de l'Excel (Section 4)
  final int
      nombreModulesAvantArrondi; // Nombre de modules théorique avant arrangement
  final int
      modulesSerieMax; // Ns max autorisé par le MPPT (vMpptMax / Voc froid)
  final int modulesSerieMin; // Ns min pour démarrer le bus (vBus / Vmp chaud)
  final double courantCourtCircuitChamp; // Isc total du champ (Np × Isc module)

  PvResult({
    required this.puissancePvNecessaire,
    required this.puissancePvInstallee,
    required this.nombreModules,
    required this.modulesEnSerie,
    required this.stringsEnParallele,
    required this.tensionVocFroid,
    required this.tensionVmpChaud,
    required this.alerteTension,
    required this.nombreModulesAvantArrondi,
    required this.modulesSerieMax,
    required this.modulesSerieMin,
    required this.courantCourtCircuitChamp,
  });
}

class PvCalculator {
  static PvResult calculer({
    required double
        energieJournaliereWh, // L'énergie AVEC marge (issue de EnergyCalculator)
    required SiteData site,
    required double puissanceModuleWc,
    required double vocModule,
    required double vmpModule,
    required double coefTempVoc,
    required double coefTempVmp,
    required double vBus,
    required double vMpptMax,
    required double iscModule, // NOUVEAU : Isc du module
    double performanceRatio = 0.65,
  }) {
    // 1. Puissance crête nécessaire
    double puissancePv =
        energieJournaliereWh / (site.pshDefavorable * performanceRatio);

    // 2. Nombre de modules total (avant arrangement)
    // ✅ CORRECTION : On s'assure d'avoir au moins 1 module
    int nbModulesAvantArrondi = (puissancePv / puissanceModuleWc).ceil();
    if (nbModulesAvantArrondi < 1) nbModulesAvantArrondi = 1;

    // 3. Calcul des tensions extrêmes
    // ✅ On utilise .abs() pour que le coefficient négatif agisse correctement
    double facteurFroid = 1 + (coefTempVoc.abs() / 100) * (25 - site.tempMin);
    double vocFroid = vocModule * facteurFroid;

    double tempCelluleMax = 65.0;
    double facteurChaud = 1 - (coefTempVmp.abs() / 100) * (tempCelluleMax - 25);
    double vmpChaud = vmpModule * facteurChaud;

    // 4. Calcul de Ns (Modules en série)
    int nsMax = (vMpptMax / vocFroid).floor();

    // ✅ CORRECTION CLÉ POUR LES PETITS PANNEAUX :
    // Exemple : Si bus = 24V et Vmp chaud = 18V (panneau de 30W) => 24/18 = 1.33 => ceil = 2 panneaux en série
    int nsMin = (vBus / vmpChaud).ceil();

    bool alerte = false;
    int ns;

    if (nsMin > nsMax) {
      // Le régulateur ne supporte pas la tension (Voc froid * Ns > Vmppt max)
      alerte = true;
      ns = nsMax;
    } else {
      // Ns est choisi dans la plage permise [nsMin ; nsMax] :
      //  - le moins de modules en trop (strings entières),
      //  - à égalité, le plus de modules en série (moins de courant,
      //    moins de strings, moins de régulateurs et câbles plus fins).
      ns = nsMax;
      // Le plus de modules en série, avec au plus 5 % de modules en trop
      int ecart(int k) =>
          k * (nbModulesAvantArrondi / k).ceil() - nbModulesAvantArrondi;
      final int tolerance = (nbModulesAvantArrondi * 0.05).floor();
      ns = nsMax;
      for (int k = nsMax; k >= nsMin && k >= 1; k--) {
        if (ecart(k) <= tolerance) {
          ns = k;
          break;
        }
        if (ecart(k) < ecart(ns)) ns = k;
      }
    }
    if (ns < 1) ns = 1;

    // 5. Calcul de Np (Strings en parallèle)
    // On divise le nombre total de modules nécessaires par le nombre de modules en série
    int np = (nbModulesAvantArrondi / ns).ceil();
    if (np < 1) np = 1;

    // Nombre total réel de modules après arrangement
    int totalModules = ns * np;

    // Puissance réellement installée
    double puissanceInstallee = totalModules * puissanceModuleWc;

    // NOUVEAU : Courant de court-circuit du champ (Np × Isc)
    double courantCourtCircuit = np * iscModule;

    return PvResult(
      puissancePvNecessaire: puissancePv,
      puissancePvInstallee: puissanceInstallee,
      nombreModules: totalModules,
      modulesEnSerie: ns,
      stringsEnParallele: np,
      tensionVocFroid: vocFroid,
      tensionVmpChaud: vmpChaud,
      alerteTension: alerte,
      nombreModulesAvantArrondi: nbModulesAvantArrondi,
      modulesSerieMax: nsMax,
      modulesSerieMin: nsMin,
      courantCourtCircuitChamp: courantCourtCircuit,
    );
  }
}
