import 'package:google_generative_ai/google_generative_ai.dart';

class AiService {
  // ⚠️ Remplacez par votre clé API
  static const String _apiKey = 'AIzaSyCtyeD4mIbbjw9oXV8Xutil6G_DX1fEE8M';

  static Future<String> expliquerResultats({
    // Paramètres de base
    required double puissancePv,
    required double capaciteBatterie, // En Wh
    required double autonomie,
    required String ville,
    required int nombrePanneaux,
    required String typePanneau,
    required String typeBatterie,
    required String typeOnduleur,
    required double tensionBus,
    // Nouveaux paramètres pour le contexte
    required String typeSysteme,
    required String secours,
    required bool groupeApplicable,
    required double puissanceGroupe,
    required bool reseauApplicable,
  }) async {
    // ✅ Modèle actuel et fonctionnel
    final model = GenerativeModel(
      model: 'gemini-3.5-flash-lite',
      apiKey: _apiKey,
    );

    // ✅ PROMPT ENRICHI : Intégration des limites techniques et des réalités du marché
    final prompt = '''
Tu es un ingénieur expert en énergie solaire en Afrique. Ton rôle est d'expliquer à un client (qui n'y connaît rien) pourquoi le logiciel a choisi ces composants précis pour son installation. Le client doit être rassuré, comprendre que ce n'est pas un hasard, et être guidé sur la faisabilité technique et la disponibilité sur le marché.

Voici les données techniques de son installation :
- Ville/Site : $ville
- Tension du système : ${tensionBus.toStringAsFixed(0)} V
- Type de système : $typeSysteme
- Source de secours : $secours
- Panneaux solaires : $nombrePanneaux panneaux de type $typePanneau (Puissance totale : ${puissancePv.toStringAsFixed(0)} Wc)
- Batteries : $typeBatterie (Capacité totale : ${(capaciteBatterie / 1000).toStringAsFixed(1)} kWh)
- Onduleur : $typeOnduleur
- Autonomie estimée sans soleil : ${autonomie.toStringAsFixed(1)} jour(s)
- Groupe électrogène applicable : ${groupeApplicable ? 'Oui (Puissance conseillée : ${puissanceGroupe.toStringAsFixed(1)} kW)' : 'Non'}
- Raccordement réseau applicable : ${reseauApplicable ? 'Oui' : 'Non'}

Ta mission est de rédiger une explication structurée en 4 parties. Utilise un langage simple et évite les formules mathématiques compliquées.

**1. Résumé du système**
Commence par "Votre installation a été dimensionnée pour..." et explique en une phrase si le système est autonome, hybride avec groupe, ou hybride avec réseau.

**2. Détail des composants (Panneaux, Batteries, Onduleur, Régulateur)**
Pour chaque composant, explique son rôle et justifie son choix en précisant les limites du marché :
- **Panneaux :** Pourquoi ${puissancePv.toStringAsFixed(0)} Wc ? (ex: pour couvrir les besoins même en saison des pluies). Précise que les panneaux de 600 Wc sont standard sur le marché.
- **Batteries :** Explique la technologie $typeBatterie. Précise que les batteries OPzS (si c'est ce type) ou LiFePO4 sont des standards et se trouvent facilement chez les revendeurs.
- **Onduleur :** Explique le rôle de l'onduleur $typeOnduleur. Précise qu'il est dimensionné pour supporter le pic de démarrage de ses appareils.
- **Régulateur / Limite technique :** Mentionne que pour une puissance de ${puissancePv.toStringAsFixed(0)} Wc en ${tensionBus.toStringAsFixed(0)}V, le courant est énorme. Dis-lui que le logiciel a dû utiliser plusieurs régulateurs en parallèle ou recommande de passer à une tension supérieure (96V ou 120V) ou un onduleur Grid-Tie si le nombre de régulateurs est trop élevé.

**3. Gestion du secours (si applicable)**
- Si groupe : Explique à quoi sert le groupe électrogène (recharger les batteries en cas de mauvais temps prolongé ou prendre le relais si la batterie est vide).
- Si réseau : Explique que le réseau sert de secours automatique quand le soleil manque.
- Si autonome : Explique que le système est 100% indépendant.

**4. Conseil d'expert**
Donne un conseil pratique pour économiser l'énergie ou prolonger la durée de vie de l'installation (ex: éviter les appareils trop énergivores, nettoyer les panneaux, etc.).

Contraintes : Sois rassurant, donne envie au client de profiter de son énergie propre, et limite ta réponse à 350 mots maximum.
''';

    try {
      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ?? 'Impossible de générer l\'explication.';
    } catch (e) {
      return 'Erreur de connexion à l\'IA : $e';
    }
  }
}
