class LoadItem {
  final String name;
  final int quantity; // Quantité (C)
  final double power; // Puissance en W (J)
  final double cycleRate; // Taux de cycle (K) - 1.0 par défaut
  final double hoursDay; // Heures jour (H)
  final double hoursNight; // Heures nuit (I)
  final double startFactor; // Facteur de démarrage (L) - ex: 3 pour un moteur

  LoadItem({
    required this.name,
    required this.quantity,
    required this.power,
    this.cycleRate = 1.0,
    required this.hoursDay,
    required this.hoursNight,
    this.startFactor = 1.0,
  });

  // --- ÉNERGIE ---
  // Calcule l'énergie consommée le jour pour cet appareil (Wh/jour)
  double get energyDay => quantity * power * cycleRate * hoursDay;

  // Calcule l'énergie consommée la nuit pour cet appareil (Wh/jour)
  double get energyNight => quantity * power * cycleRate * hoursNight;

  // Énergie totale pour cet appareil
  double get energyTotal => energyDay + energyNight;

  // --- PUISSANCE ---
  // Calcule la puissance installée pour cet appareil (W)
  double get installedPower => quantity * power;

  // --- SURCHARGE DE DÉMARRAGE (PIC) ---
  // Puissance EN PLUS au démarrage (W) : nulle si le facteur vaut 1
  // Formule : Puissance * Quantité * (Facteur - 1)
  double get startSurge =>
      startFactor > 1 ? installedPower * (startFactor - 1) : 0.0;
}
