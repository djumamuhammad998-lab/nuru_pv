import 'package:flutter/material.dart';

class ModeEmploiPage extends StatelessWidget {
  const ModeEmploiPage({super.key});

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
              'Dimensionnement PV hors-réseau et hybride — Kindu (RDC)',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E3A5F),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Logiciel de calcul associé au « Guide complet de dimensionnement de centrales solaires PV » (v1.0). Systèmes autonomes et hybrides (batterie).',
              style: TextStyle(
                fontSize: 14,
                color: Colors.black54,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 30),

            // --- SECTION 1 : COMMENT L'UTILISER ---
            _buildSectionTitle('COMMENT L\'UTILISER (4 étapes)'),
            _buildText(
              '1. Onglet « Saisie » : choisissez le site, le type de système, la technologie de batterie. Les champs textuels et listes déroulantes sont les seuls à remplir.\n'
              '2. Onglet « Charges » : listez les appareils du client (liste déroulante), la quantité et les heures de jour / de nuit. L\'exemple pré-rempli est la « petite maison » du guide.\n'
              '3. Onglet « Résultats » : lisez la synthèse (nomenclature), les contrôles (OK / ATTENTION / ALERTE) puis le détail de chaque calcul avec le numéro de formule du guide.\n'
              '4. Pour l\'aperçu rapide, l\'onglet « Saisie » affiche à droite le statut et la nomenclature.',
            ),
            const SizedBox(height: 20),

            // --- SECTION 2 : CODE COULEUR ---
            _buildSectionTitle('CODE COULEUR'),
            _buildText(
              'Champ de saisie (blanc) = valeur à saisir ou modifiable.   Zone grise = calcul automatique (ne pas écraser).\n\n'
              'Vert = OK   •   Orange = ATTENTION (à vérifier)   •   Rouge = ALERTE (à corriger avant de proposer la solution).',
            ),
            const SizedBox(height: 20),

            // --- SECTION 3 : KINDU FIGÉ ---
            _buildSectionTitle('KINDU FIGÉ, AUTRES VILLES POSSIBLES'),
            _buildText(
              'Les données de Kindu (onglet « Villes ») sont verrouillées et reprennent le guide. Pour une autre ville, choisissez-la dans la liste de « Saisie » ; 11 villes de RDC sont pré-remplies par ESTIMATION indicative, plus 6 lignes libres.\n\n'
              'Avant tout devis hors Kindu : relevez PSH et températures sur PVGIS, puis corrigez la ligne de la ville. Chaque paramètre du site peut aussi être remplacé ponctuellement dans « Saisie » (champ « Remplacement »).',
            ),
            const SizedBox(height: 20),

            // --- SECTION 4 : CATALOGUE ---
            _buildSectionTitle('CATALOGUE : AUTO OU CHOIX MANUEL'),
            _buildText(
              'Avec « Auto », le logiciel choisit le plus petit modèle du catalogue qui convient (batterie, onduleur, régulateur). Vous pouvez imposer un modèle dans la liste, ou ajouter le vôtre sur une ligne « personnalisée » du Catalogue (fiche technique en main).\n\n'
              'Les valeurs du catalogue sont des valeurs TYPIQUES génériques, sans marque : elles ne remplacent pas la fiche du produit réellement acheté.',
            ),
            const SizedBox(height: 20),

            // --- SECTION 5 : PROTECTION ---
            _buildSectionTitle('PROTECTION DES DONNÉES ET LISTES DÉROULANTES'),
            _buildText(
              'Les listes déroulantes se trouvent dans Saisie et Charges. La flèche apparaît quand on SÉLECTIONNE le champ. Si elle n\'apparaît pas, tapez la valeur exactement comme indiquée dans la colonne de remarque.\n\n'
              'Toutes les données calculées sont protégées pour éviter d\'écraser une formule : seuls les champs de saisie se modifient. Les données de Kindu (onglet « Villes ») sont figées ; les lignes libres de Villes, Catalogue, Constantes et Bibliothèque restent modifiables.',
            ),
            const SizedBox(height: 20),

            // --- SECTION 6 : CE QUE LE LOGICIEL FAIT ---
            _buildSectionTitle('CE QUE LE LOGICIEL FAIT — ET NE FAIT PAS'),
            _buildText(
              'Il applique les formules du guide (F1 à F38) : énergie, panneaux, batterie, bus, strings, MPPT, onduleur, câbles, protections, surface, groupe, budget.\n\n'
              'Il ne couvre pas l\'injection réseau ni le triphasé industriel. Il ne remplace ni une visite de site, ni une note de calcul de structure, ni un devis fournisseur.\n\n'
              'Le budget est une fourchette large (prix du guide) ; la ligne « régulateur MPPT » est une hypothèse du logiciel.',
            ),
            const SizedBox(height: 20),

            // --- SECTION 7 : POINTS DE VIGILANCE ---
            _buildSectionTitle(
                'POINTS DE VIGILANCE (DIFFÉRENCES AVEC LES EXEMPLES DU GUIDE)'),
            _buildText(
              '• Plomb : le logiciel applique l\'autonomie recommandée du guide §6.3 (2 j) en autonome, alors que l\'alternative plomb des exemples du guide était calculée avec 1 j.\n'
              '• Câble batterie : le logiciel exige un courant admissible ≥ calibre du fusible (règle I_n ≤ I_z). Pour l\'exemple B, il donne donc 50 à 70 mm² selon le calibre du fusible retenu (le guide indiquait 35 mm² avec un fusible de 150 A, ce qui dépasse son admissible).\n'
              '• Section des strings : calculée sur le courant de service (Imp) et la longueur saisie ; sur de longues distances à basse tension, elle dépasse les 4–6 mm² usuels du guide.\n'
              '• Onduleur « Auto » : plus petit modèle suffisant (exemple A : 1 000 W ; le guide proposait 1 000–1 500 W).\n'
              '• Marge de croissance : 0 % dans l\'exemple pour retrouver le guide ; 10–25 % recommandé en pratique.',
            ),
            const SizedBox(height: 20),

            // --- SECTION 8 : ALTITUDE ET GPS (COMPLÉTÉE) ---
            _buildSectionTitle(
                'COMMENT OBTENIR LA LATITUDE, LA LONGITUDE ET L\'ALTITUDE EXACTES ?'),
            _buildText(
              'L\'application utilise l\'API Open-Elevation pour estimer l\'altitude d\'une ville en fonction de ses coordonnées GPS. Cependant, si vous souhaitez connaître l\'altitude exacte de l\'endroit où vous vous trouvez physiquement (par exemple, votre maison ou votre bureau), voici deux méthodes :\n\n'
              'MÉTHODE 1 : Directement sur le terrain avec votre téléphone (Méthode recommandée)\n'
              '1. Activez la localisation (GPS) sur votre smartphone.\n'
              '2. Ouvrez Google Maps sur votre téléphone.\n'
              '3. Appuyez longuement sur l\'endroit exact sur la carte (votre maison).\n'
              '4. Un repère rouge apparaît avec les coordonnées GPS (Latitude, Longitude).\n'
              '5. Notez précieusement ces coordonnées (ex: -2.9437, 25.9224).\n\n'
              'MÉTHODE 2 : Sur ordinateur (Google Maps)\n'
              '1. Allez sur Google Maps sur votre PC.\n'
              '2. Faites un clic droit sur votre position exacte.\n'
              '3. Copiez les coordonnées affichées.\n\n'
              'Une fois les coordonnées obtenues :\n'
              '4. Dans l\'application, cliquez sur le bouton « + » dans la page Saisie.\n'
              '5. Saisissez un nom (ex: "Ma maison") et collez les coordonnées GPS exactes.\n'
              '6. Cliquez sur « Chercher & Ajouter ». L\'API ira chercher l\'altitude exacte pour ce point précis et remplira automatiquement le champ.\n\n'
              'À noter : Une différence d\'altitude de 20 à 30 mètres a un impact très minime sur le rendement des panneaux solaires. Ce qui compte le plus, c\'est la latitude (pour l\'inclinaison) et le PSH (l\'ensoleillement).',
            ),
            const SizedBox(height: 20),

            // --- SECTION 9 : SOURCES ---
            _buildSectionTitle('SOURCES'),
            _buildText(
              'Guide de dimensionnement PV Kindu v1.0 (formules, plages, constantes). Données Kindu : guide §3.1. Autres villes : estimations à vérifier (PVGIS, NASA POWER, Global Solar Atlas).',
            ),
            const SizedBox(height: 20),

            // --- SECTION 10 : LICENCE ---
            _buildSectionTitle('LICENCE ET DROITS D\'AUTEUR'),
            _buildText(
              '© 2026 Prince Kanyata — Tous droits réservés. Développé par Muvuma Djuma (Électricien & Développeur d\'applications).\n\n'
              'Licence d\'utilisation personnelle ou professionnelle pour l\'acheteur uniquement. La revente, le partage, la redistribution ou la publication de ce logiciel, en tout ou en partie (code, formules, catalogue, textes), sont interdits sans autorisation écrite.\n\n'
              'Ce logiciel est une aide au dimensionnement : il ne remplace ni une visite de site, ni un devis fournisseur, ni l\'avis d\'un installateur qualifié.',
            ),
            const SizedBox(height: 40),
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
        borderRadius: BorderRadius.all(Radius.circular(6)),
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
