// lib/core/calculs/groupe_calculator.dart

class GroupeResult {
  final bool applicable; // true si hybride avec groupe
  final double courantChargeBatterie; // A
  final double puissanceChargeBatterie; // kW
  final double puissanceGenMini1; // kW (P_gen >= 1.25 × (P_charges + P_charge))
  final double puissanceGenMini2; // kW (P_gen >= P_surge / 2.5)
  final double puissanceMinimaleGen; // kW (max des deux)
  final double chargeMinimaleConseillee; // % (30%)
  final double puissanceConseilleeGen; // kW (puissance minimale / 0.3)

  GroupeResult({
    required this.applicable,
    required this.courantChargeBatterie,
    required this.puissanceChargeBatterie,
    required this.puissanceGenMini1,
    required this.puissanceGenMini2,
    required this.puissanceMinimaleGen,
    required this.chargeMinimaleConseillee,
    required this.puissanceConseilleeGen,
  });
}

class GroupeCalculator {
  /// Calcule le dimensionnement du groupe électrogène
  static GroupeResult calculer({
    required String typeSysteme, // 'Autonome' ou 'Hybride'
    required String secours, // 'Réseau', 'Groupe', 'Réseau + groupe', 'Aucun'
    required double puissanceSimultaneeW, // Puissance des charges (W)
    required double surchargeDemarrageW, // Pic de démarrage (W)
    required double tensionBus, // Tension du bus batterie (V)
    required double capaciteBatterieAh, // Capacité installée (Ah)
    required String technoBatterie, // ✅ AJOUTÉ : 'LiFePO4', 'AGM', etc.
    double margeGroupe = 1.25, // Coefficient de sécurité (1.25)
    double diviseurDemarrage = 2.5, // Diviseur pour le démarrage
    double chargeMinimaleConseillee = 30.0, // Charge minimale en %
  }) {
    // 1. Le groupe est applicable uniquement si :
    //    - Système hybride
    //    - Secours = 'Groupe' ou 'Réseau + groupe'
    final applicable = typeSysteme == 'Hybride' &&
        (secours == 'Groupe' || secours == 'Réseau + groupe');

    if (!applicable) {
      return GroupeResult(
        applicable: false,
        courantChargeBatterie: 0.0,
        puissanceChargeBatterie: 0.0,
        puissanceGenMini1: 0.0,
        puissanceGenMini2: 0.0,
        puissanceMinimaleGen: 0.0,
        chargeMinimaleConseillee: chargeMinimaleConseillee.toDouble(),
        puissanceConseilleeGen: 0.0,
      );
    }

    // 2. Courant de charge de la batterie par le groupe (COMPLÉTÉ)
    //    On adapte le coefficient C selon la technologie :
    //    - 0.5C pour le Lithium (LiFePO4)
    //    - 0.2C pour le Plomb (AGM, Gel, OPzS, OPzV)
    final isLithium = technoBatterie.contains('LiFePO4') ||
        technoBatterie.contains('Lithium');
    final coefficientC = isLithium ? 0.5 : 0.2;

    // CORRECTION : Forcer capaciteBatterieAh en double
    final courantCharge =
        (coefficientC * capaciteBatterieAh.toDouble()).toDouble();

    // 3. Puissance de charge de la batterie (kW)
    //    P_charge = V_bus × I_chg / 1000
    // CORRECTION : Forcer tensionBus en double
    final puissanceCharge = (tensionBus.toDouble() * courantCharge) / 1000.0;

    // 4. Règle 1 : P_gen ≥ marge × (P_charges + P_charge batterie)
    //    P_charges = puissanceSimultaneeW / 1000 (kW)
    final pCharges = puissanceSimultaneeW.toDouble() / 1000.0;
    final puissanceGenMini1 =
        (margeGroupe * (pCharges + puissanceCharge)).toDouble();

    // 5. Règle 2 : P_gen ≥ P_surge / diviseurDemarrage
    //    P_surge = surchargeDemarrageW / 1000 (kW)
    final pSurge = surchargeDemarrageW.toDouble() / 1000.0;
    final puissanceGenMini2 = (pSurge / diviseurDemarrage).toDouble();

    // 6. Puissance minimale du groupe (max des deux règles)
    final puissanceMinimale = puissanceGenMini1 > puissanceGenMini2
        ? puissanceGenMini1
        : puissanceGenMini2;

    // 7. Puissance conseillée (pour respecter la charge minimale)
    final puissanceConseillee =
        (puissanceMinimale / (chargeMinimaleConseillee / 100.0)).toDouble();

    return GroupeResult(
      applicable: true,
      courantChargeBatterie: courantCharge.toDouble(),
      puissanceChargeBatterie: puissanceCharge.toDouble(),
      puissanceGenMini1: puissanceGenMini1.toDouble(),
      puissanceGenMini2: puissanceGenMini2.toDouble(),
      puissanceMinimaleGen: puissanceMinimale.toDouble(),
      chargeMinimaleConseillee: chargeMinimaleConseillee.toDouble(),
      puissanceConseilleeGen: puissanceConseillee.toDouble(),
    );
  }
}
