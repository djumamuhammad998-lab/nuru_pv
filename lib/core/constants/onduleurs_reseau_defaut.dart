// lib/core/constants/onduleurs_reseau_defaut.dart
//
// Onduleurs réseau (couplage AC) ajoutés au catalogue.
// Valeurs relevées sur les fiches constructeurs (Fronius, Huawei).
// Pour les onduleurs à plusieurs MPPT, le courant retenu est celui de
// l'entrée la plus faible, et la plage de tension est celle de pleine
// puissance : le calcul reste ainsi prudent.
// À contrôler avec la fiche de votre version exacte (régions, révisions).

class OnduleursReseauDefaut {
  static const List<Map<String, dynamic>> liste = [
    {
      'categorie': 'Onduleurs réseau',
      'nom': 'Fronius Eco 25.0-3-S',
      'marque': 'Fronius',
      'prix': '0',
      'puissance': 25000.0,
      'puissanceAcW': 25000.0,
      'rendement': 0.98,
      'vMax': 1000.0,
      'vMpptMin': 580.0,
      'vMpptMax': 850.0,
      'courantMaxMppt': 44.2,
      'nbMppt': 1,
      'triphase': true,
      'specs': '25 kW • 1 MPPT 580-850 V • max 1000 V • 44,2 A',
    },
    {
      'categorie': 'Onduleurs réseau',
      'nom': 'Fronius Eco 27.0-3-S',
      'marque': 'Fronius',
      'prix': '0',
      'puissance': 27000.0,
      'puissanceAcW': 27000.0,
      'rendement': 0.98,
      'vMax': 1000.0,
      'vMpptMin': 580.0,
      'vMpptMax': 850.0,
      'courantMaxMppt': 47.7,
      'nbMppt': 1,
      'triphase': true,
      'specs': '27 kW • 1 MPPT 580-850 V • max 1000 V • 47,7 A',
    },
    {
      'categorie': 'Onduleurs réseau',
      'nom': 'Fronius Symo Advanced 20.0-3-M',
      'marque': 'Fronius',
      'prix': '0',
      'puissance': 20000.0,
      'puissanceAcW': 20000.0,
      'rendement': 0.979,
      'vMax': 1000.0,
      'vMpptMin': 420.0,
      'vMpptMax': 800.0,
      'courantMaxMppt': 27.0,
      'nbMppt': 2,
      'triphase': true,
      'specs': '20 kW • 2 MPPT 420-800 V • max 1000 V • 27 A (33 A sur MPPT 1)',
    },
    {
      'categorie': 'Onduleurs réseau',
      'nom': 'Huawei SUN2000-20KTL-M2',
      'marque': 'Huawei',
      'prix': '0',
      'puissance': 20000.0,
      'puissanceAcW': 20000.0,
      'rendement': 0.983,
      'vMax': 1080.0,
      'vMpptMin': 480.0,
      'vMpptMax': 800.0,
      'courantMaxMppt': 22.0,
      'nbMppt': 2,
      'triphase': true,
      'specs':
          '20 kW • 2 MPPT 480-800 V (pleine puissance) • max 1080 V • 22 A',
    },
  ];
}
