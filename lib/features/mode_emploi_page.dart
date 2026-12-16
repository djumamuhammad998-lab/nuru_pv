import 'package:flutter/material.dart';

class ModeEmploiPage extends StatelessWidget {
  const ModeEmploiPage({super.key});

  // Contenu du mode d'emploi : titre de section -> texte
  static const List<(String, String)> _sections = [
    (
      'DÉMARRAGE RAPIDE',
      '1. « Saisie » : décrivez le projet (lieu, type de système, batterie).\n'
          '2. « Charges » : ajoutez les appareils du client.\n'
          '3. « Saisie » : appuyez sur « Enregistrer & Calculer ».\n'
          '4. « Résultats » : vérifiez les contrôles, puis exportez le PDF.'
    ),
    (
      'SAISIE : DÉCRIRE LE PROJET',
      '• Lieu : choisissez une ville, ou ajoutez-en une avec « Ajouter un nouveau lieu » (recherche ou « Utiliser ma position GPS »).\n'
          '• Météo : « Actualiser les données météo (API) » met à jour les données du site. Internet est nécessaire.\n'
          '• Système : choisissez le type de système, la famille et la technologie de batterie.\n'
          '• Réglages : marge de croissance, simultanéité des charges, Performance Ratio, jours d\'autonomie.\n'
          '• Matériel : choisissez le module PV, la batterie, l\'onduleur-chargeur et le régulateur MPPT. Après un ajout au catalogue, utilisez « Rafraîchir le catalogue ».\n'
          '• Si un contrôle de cohérence s\'affiche, lisez la suggestion avant de continuer.'
    ),
    (
      'CHARGES : LISTER LES APPAREILS',
      'Ajoutez chaque appareil avec sa quantité et ses heures de jour et de nuit (24 h au total au maximum). Les colonnes « perso » permettent d\'indiquer votre propre puissance ou taux.\n\n'
          'L\'énergie de jour, de nuit et totale, la puissance installée et le pic de démarrage se calculent automatiquement.'
    ),
    (
      'BIBLIOTHÈQUE : VOS APPAREILS',
      'Ajoutez, modifiez, supprimez ou recherchez les appareils proposés dans « Charges ». Pour chacun : nom, puissance, démarrage (×), taux de cycle et catégorie.'
    ),
    (
      'RÉSULTATS : LIRE ET EXPORTER',
      '• Commencez par le « Statut global des contrôles » et corrigez les alertes.\n'
          '• La synthèse donne la puissance PV, l\'énergie des batteries, la puissance de l\'onduleur et la surface à prévoir.\n'
          '• Le détail présente les calculs, les câbles, les protections, le groupe électrogène (si prévu) et le budget indicatif.\n'
          '• « Exporter en PDF » crée le rapport.\n'
          '• « Générer l\'explication avec l\'IA » rédige une explication. Internet est nécessaire.\n'
          '• S\'il manque un composant, ajoutez-le puis appuyez sur « J\'ai ajouté le composant, recalculer ».'
    ),
    (
      'VILLES, CATALOGUE ET CONSTANTES',
      '• « Villes » : consultez, recherchez, ajoutez ou modifiez les données des sites.\n'
          '• « Catalogue » : gérez vos équipements et leurs prix. Recopiez les valeurs de la fiche technique du produit.\n'
          '• « Constantes » : modifiez les coefficients de calcul, seulement si vous savez pourquoi.\n\n'
          'Attention : les boutons « Réinitialiser » peuvent effacer vos modifications.'
    ),
    (
      'EN CAS DE PROBLÈME',
      '• Résultats vides : vérifiez le lieu et les appareils, puis relancez « Enregistrer & Calculer ».\n'
          '• Équipement absent d\'une liste : « Rafraîchir le catalogue ».\n'
          '• Erreur réseau : vérifiez votre connexion internet.'
    ),
    (
      'LICENCE ET DROITS D\'AUTEUR',
      '© 2026 Prince Kanyata — Tous droits réservés. Développé par Muvuma Djuma (Électricien & Développeur d\'applications).\n\n'
          'Licence d\'utilisation personnelle ou professionnelle pour l\'acheteur uniquement. La revente, le partage, la redistribution ou la publication de ce logiciel, en tout ou en partie (code, formules, catalogue, textes), sont interdits sans autorisation écrite.\n\n'
          'Ce logiciel est une aide au dimensionnement : il ne remplace ni une visite de site, ni un devis fournisseur, ni l\'avis d\'un installateur qualifié.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F6F8),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- EN-TÊTE ---
            const Text(
              'Mode d\'emploi de NURU PV',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E3A5F),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Comment utiliser l\'application, écran par écran.',
              style: TextStyle(
                fontSize: 14,
                color: Colors.black54,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 30),

            // --- SECTIONS ---
            for (final (titre, texte) in _sections) ...[
              _buildSectionTitle(titre),
              _buildText(texte),
              const SizedBox(height: 20),
            ],
          ],
        ),
      ),
    );
  }

  // Widget personnalisé pour les titres de section (bandeau bleu clair)
  Widget _buildSectionTitle(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: const BoxDecoration(
        color: Color(0xFFE3F2FD), // Bleu très clair
        // Pas de borderRadius : Flutter le refuse avec une bordure d'un seul côté
        border: Border(
          left: BorderSide(
              color: Color(0xFF1E3A5F),
              width: 5), // Barre bleue foncée à gauche
        ),
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1E3A5F),
        ),
      ),
    );
  }

  // Widget personnalisé pour le texte
  Widget _buildText(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        height: 1.6, // Espacement des lignes pour la lisibilité
        color: Colors.black87,
      ),
    );
  }
}
