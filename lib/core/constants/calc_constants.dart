// lib/core/constants/calc_constants.dart

import 'package:hive_flutter/hive_flutter.dart';

class CalcConstants {
  final double margeOnduleur;
  final double margeFusible;
  final double chuteMaxDc;
  final double chuteMaxAc;
  final double resistiviteCuivre;
  final double tensionMiniBancRatio; // ex: 0.875

  // Ajoutez ici toutes les autres constantes modifiables via l'UI

  CalcConstants({
    required this.margeOnduleur,
    required this.margeFusible,
    required this.chuteMaxDc,
    required this.chuteMaxAc,
    required this.resistiviteCuivre,
    required this.tensionMiniBancRatio,
  });

  // Constructeur par défaut (si Hive est vide ou non initialisé)
  factory CalcConstants.defaut() {
    return CalcConstants(
      margeOnduleur: 1.25,
      margeFusible: 1.25,
      chuteMaxDc: 1.5,
      chuteMaxAc: 2.0,
      resistiviteCuivre: 0.021,
      tensionMiniBancRatio: 0.875,
    );
  }

  // Méthode magique pour extraire les valeurs depuis la base Hive
  factory CalcConstants.fromHive(Box box) {
    // On récupère la liste sauvegardée par votre ConstantesPage
    final List<dynamic> data = box.get('constantes', defaultValue: []);

    if (data.isEmpty) return CalcConstants.defaut();

    // Fonction interne pour chercher une valeur par son nom exact
    double getVal(String nom, double defaut) {
      try {
        // On cherche l'élément dans la liste dont le 'nom' correspond
        final item = data.firstWhere((e) => e['nom'] == nom);
        return (item['valeur'] as num).toDouble();
      } catch (e) {
        return defaut; // Si non trouvé, on renvoie la valeur par défaut
      }
    }

    return CalcConstants(
      // ⚠️ Ces noms doivent être EXACTEMENT les mêmes que dans votre ConstantesPage
      margeOnduleur: getVal('Marge sur puissance onduleur', 1.25),
      margeFusible: getVal('Marge fusible / disjoncteur', 1.25),
      chuteMaxDc: getVal('Chute de tension max string PV', 1.5),
      chuteMaxAc: getVal('Chute de tension max AC', 2.0),
      resistiviteCuivre: getVal('Résistivité du cuivre', 0.021),
      tensionMiniBancRatio: getVal('V batterie mini / V nominale', 0.875),
    );
  }
}
