import '../models/load_item.dart';

class EnergyResult {
  final double totalEnergyDay; // Σ E jour (Wh/j)
  final double totalEnergyNight; // Σ E nuit (Wh/j)
  final double totalEnergyBase; // Σ E totale AVANT marge (Wh/j)
  final double
      totalEnergy; // Σ E totale APRÈS marge (Wh/j) - Utilisé pour les panneaux/batteries
  final double totalInstalledPower; // Σ P installée (W)
  final double maxStartSurge; // Surcharge de démarrage maximale (W)
  final double powerForInverter; // Puissance requise pour l'onduleur (W)

  // NOUVEAU : Part de la consommation de nuit (%) = totalEnergyNight / totalEnergyBase * 100
  final double partConsommationNuit;

  EnergyResult({
    required this.totalEnergyDay,
    required this.totalEnergyNight,
    required this.totalEnergyBase,
    required this.totalEnergy,
    required this.totalInstalledPower,
    required this.maxStartSurge,
    required this.powerForInverter,
    required this.partConsommationNuit, // Ajouté
  });
}

class EnergyCalculator {
  /// Calcule le bilan de charge global à partir d'une liste d'appareils.
  /// [margeCroissance] : en pourcentage (ex: 15 pour 15%)
  /// [facteurSimultaneite] : entre 0.5 et 1.0
  static EnergyResult calculate(
    List<LoadItem> loads, {
    double margeCroissance = 0.0,
    double facteurSimultaneite = 1.0,
  }) {
    double sumDay = 0;
    double sumNight = 0;
    double sumPower = 0;
    double maxSurge = 0;

    for (var item in loads) {
      sumDay += item.energyDay;
      sumNight += item.energyNight;
      sumPower += item.installedPower;

      // On garde la surcharge la plus élevée (le démarrage le plus violent)
      if (item.startSurge > maxSurge) {
        maxSurge = item.startSurge;
      }
    }

    // 1. Calcul de l'énergie de base (avant marge)
    double energieBase = sumDay + sumNight;

    // 2. Application de la marge de croissance (ex: +15%)
    double energieAvecMarge = energieBase * (1 + (margeCroissance / 100));

    // 3. Calcul de la puissance pour l'onduleur
    // On prend la puissance installée, on applique le facteur de simultanéité.
    double puissanceSimultanee = sumPower * facteurSimultaneite;

    // RÈGLE D'INGÉNIERIE : Le pire scénario pour l'onduleur est que tous les appareils
    // (avec simultanéité) tournent, ET que l'appareil le plus gourmand démarre.
    // On ajoute donc la surcharge supplémentaire du plus gros appareil à la puissance simultanée.
    double puissanceOnduleur = puissanceSimultanee + maxSurge;

    // NOUVEAU : Calcul de la part de consommation de nuit (%)
    double partNuit = energieBase > 0 ? (sumNight / energieBase) * 100 : 0.0;

    return EnergyResult(
      totalEnergyDay: sumDay,
      totalEnergyNight: sumNight,
      totalEnergyBase: energieBase,
      totalEnergy:
          energieAvecMarge, // C'est cette valeur qui ira dans le calcul des panneaux
      totalInstalledPower: sumPower,
      maxStartSurge: maxSurge,
      powerForInverter: puissanceOnduleur,
      partConsommationNuit: partNuit, // Ajouté
    );
  }
}
