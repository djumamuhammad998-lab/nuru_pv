import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/constants/catalogue_defaut.dart';

class CataloguePage extends StatefulWidget {
  const CataloguePage({super.key});

  @override
  State<CataloguePage> createState() => _CataloguePageState();
}

class _CataloguePageState extends State<CataloguePage> {
  late Box _box;
  List<dynamic> _catalogue = [];

  String _recherche = '';
  String _categorieFiltre = 'Toutes';

  // Structure hiérarchisée pour le formulaire
  final Map<String, List<String>> famillesBatteries = {
    'Plomb-Acide': ['AGM', 'Gel', 'OPzS', 'OPzV', 'Plomb ouvert'],
    'Lithium-Ion': ['LiFePO4', 'NMC', 'NCA', 'LTO'],
    'Nickel-Cadmium': ['NiCd'],
    'Sodium-Ion': ['Sodium-Ion'],
  };

  // Dictionnaire des accessoires par type (C'est ce qui manquait)
  final Map<String, List<String>> accessoiresParType = {
    'Matériel de protection': [
      'Fusibles DC',
      'Disjoncteurs AC',
      'Parafoudres',
      'Interrupteurs-sectionneurs DC'
    ],
    'Câblage et connectique': [
      'Câbles solaires DC (6mm², 10mm², 25mm²...)',
      'Connecteurs MC4',
      'Cosses de batterie',
      'Barres de distribution (Busbars)'
    ],
    'Montage mécanique': [
      'Rails de fixation',
      'Boulonnerie / Vis / Chevilles',
      'Boîtes de jonction'
    ],
    'Confort de l\'utilisateur': [
      'Compteurs d\'énergie (Smart Meter)',
      'Systèmes de monitoring (Wi-Fi Dongle)',
      'Écrans d\'affichage LCD'
    ],
    'Spécifique Batteries': [
      'Égaliseurs de charge (Battery Balancer)',
      'Coffrets de batteries ventilés'
    ],
    'Autre (Saisie libre)': [],
  };

  @override
  void initState() {
    super.initState();
    _box = Hive.box('nuru_db_v2');
    _chargerCatalogue();
  }

  void _chargerCatalogue() {
    final data = _box.get('catalogue', defaultValue: null);
    if (data == null || (data is List && data.isEmpty)) {
      if (!_box.containsKey('catalogue')) {
        _reinitialiserCatalogueBase();
      } else {
        setState(() => _catalogue = List.from(data ?? []));
      }
    } else {
      setState(() => _catalogue = List.from(data));
    }
  }

  void _reinitialiserCatalogueBase() {
    // On utilise la liste définie dans catalogue_defaut.dart
    final demoData = CatalogueDefaut.composants;
    _box.put('catalogue', demoData);
    setState(() => _catalogue = List.from(demoData));
  }

  List<String> get _categories {
    final cats =
        _catalogue.map((e) => e['categorie'] as String).toSet().toList();
    return ['Toutes', ...cats];
  }

  List<dynamic> get _catalogueFiltre {
    return _catalogue.where((item) {
      final matchCategorie =
          _categorieFiltre == 'Toutes' || item['categorie'] == _categorieFiltre;
      final matchRecherche = _recherche.isEmpty ||
          (item['nom'] as String)
              .toLowerCase()
              .contains(_recherche.toLowerCase()) ||
          (item['marque'] as String)
              .toLowerCase()
              .contains(_recherche.toLowerCase());
      return matchCategorie && matchRecherche;
    }).toList();
  }

  // ==================== AJOUT DYNAMIQUE ====================
  // ==================== AJOUT DYNAMIQUE ====================
  // ==================== AJOUT DYNAMIQUE ====================
  void _ouvrirDialogueAjout() {
    String categorie = 'Panneaux solaires';

    // Contrôleurs communs
    final nomController = TextEditingController();
    final marqueController = TextEditingController();
    final prixController = TextEditingController(text: '0');

    // Contrôleurs Batteries
    String familleBatterie = 'Lithium-Ion';
    String technoBatterie = 'LiFePO4';
    final tensionBatController = TextEditingController();
    final capaciteBatController = TextEditingController();

    // Contrôleurs Panneaux
    final puissanceController = TextEditingController();
    final vocController = TextEditingController();
    final vmpController = TextEditingController();
    final iscController = TextEditingController();
    final impController = TextEditingController();
    final surfaceController = TextEditingController();
    final coefVocController = TextEditingController(text: '-0.28');
    final coefVmpController = TextEditingController(text: '-0.37');
    final coefPmaxController = TextEditingController(text: '-0.35');

    // Contrôleurs Onduleurs / Régulateurs
    String tensionBusLiee = 'Auto';
    final tensionOndController = TextEditingController();
    final puissanceOndController = TextEditingController();
    final rendementController = TextEditingController(text: '0.88');
    final vMpptMaxController = TextEditingController();
    final courantMpptController = TextEditingController();

    // Contrôleurs Accessoires
    String sousCategorieAccessoire = accessoiresParType.keys.first;
    String nomAccessoireSelectionne =
        accessoiresParType[sousCategorieAccessoire]!.isNotEmpty
            ? accessoiresParType[sousCategorieAccessoire]!.first
            : 'Autre (Saisie libre)';

    final nomAccessoirePersonnaliseController = TextEditingController();
    final descriptionAccessoireController = TextEditingController();
    final quantiteAccessoireController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Ajouter un équipement personnalisé'),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: MediaQuery.of(context).size.width < 520
                      ? double.maxFinite
                      : 450,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: categorie,
                        decoration: const InputDecoration(
                            labelText: 'Catégorie',
                            border: OutlineInputBorder()),
                        items: [
                          'Panneaux solaires',
                          'Batteries',
                          'Onduleurs',
                          'Régulateurs',
                          'Accessoires'
                        ]
                            .map((c) =>
                                DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (val) =>
                            setStateDialog(() => categorie = val!),
                      ),
                      const SizedBox(height: 10),

                      // Si ce n'est pas un accessoire, on affiche un simple champ texte
                      if (categorie != 'Accessoires')
                        TextField(
                            controller: nomController,
                            decoration: const InputDecoration(
                                labelText: 'Nom de l\'équipement',
                                border: OutlineInputBorder())),

                      const SizedBox(height: 10),
                      TextField(
                          controller: marqueController,
                          decoration: const InputDecoration(
                              labelText: 'Marque',
                              border: OutlineInputBorder())),
                      const SizedBox(height: 10),

                      // ================= BATTERIES =================
                      if (categorie == 'Batteries') ...[
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: familleBatterie,
                          decoration: const InputDecoration(
                              labelText: 'Famille',
                              border: OutlineInputBorder()),
                          items: famillesBatteries.keys
                              .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (val) {
                            setStateDialog(() {
                              familleBatterie = val!;
                              technoBatterie =
                                  famillesBatteries[familleBatterie]!.first;
                            });
                          },
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: technoBatterie,
                          decoration: const InputDecoration(
                              labelText: 'Technologie',
                              border: OutlineInputBorder()),
                          items: famillesBatteries[familleBatterie]!
                              .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (val) =>
                              setStateDialog(() => technoBatterie = val!),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                            controller: tensionBatController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Tension nominale (V)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        TextField(
                            controller: capaciteBatController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Capacité (Ah)',
                                border: OutlineInputBorder())),
                      ],

                      // ================= PANNEAUX =================
                      if (categorie == 'Panneaux solaires') ...[
                        TextField(
                            controller: puissanceController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Puissance (Wc)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                                child: TextField(
                                    controller: vocController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                        labelText: 'Voc (V)',
                                        border: OutlineInputBorder()))),
                            const SizedBox(width: 8),
                            Expanded(
                                child: TextField(
                                    controller: vmpController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                        labelText: 'Vmp (V)',
                                        border: OutlineInputBorder()))),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                                child: TextField(
                                    controller: iscController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                        labelText: 'Isc (A)',
                                        border: OutlineInputBorder()))),
                            const SizedBox(width: 8),
                            Expanded(
                                child: TextField(
                                    controller: impController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                        labelText: 'Imp (A)',
                                        border: OutlineInputBorder()))),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextField(
                            controller: surfaceController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Surface (m²)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                                child: TextField(
                                    controller: coefVocController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                        labelText: 'Coef Voc (%/°C)',
                                        border: OutlineInputBorder()))),
                            const SizedBox(width: 8),
                            Expanded(
                                child: TextField(
                                    controller: coefVmpController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                        labelText: 'Coef Vmp (%/°C)',
                                        border: OutlineInputBorder()))),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextField(
                            controller: coefPmaxController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Coef Pmax (%/°C)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: tensionBusLiee,
                          decoration: const InputDecoration(
                              labelText: 'Tension de bus ciblée',
                              border: OutlineInputBorder()),
                          items: ['Auto', '12', '24', '48']
                              .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (val) =>
                              setStateDialog(() => tensionBusLiee = val!),
                        ),
                      ],

                      // ================= ONDULEURS =================
                      if (categorie == 'Onduleurs') ...[
                        TextField(
                            controller: tensionOndController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Tension DC (V)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        TextField(
                            controller: puissanceOndController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Puissance continue (W)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        TextField(
                            controller: rendementController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Rendement (ex: 0.88)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: tensionBusLiee,
                          decoration: const InputDecoration(
                              labelText: 'Compatible avec bus (V)',
                              border: OutlineInputBorder()),
                          items: ['Auto', '12', '24', '48']
                              .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (val) =>
                              setStateDialog(() => tensionBusLiee = val!),
                        ),
                      ],

                      // ================= RÉGULATEURS =================
                      if (categorie == 'Régulateurs') ...[
                        TextField(
                            controller: vMpptMaxController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Tension PV max (V)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        TextField(
                            controller: courantMpptController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Courant sortie (A)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: tensionBusLiee,
                          decoration: const InputDecoration(
                              labelText: 'Compatible avec bus (V)',
                              border: OutlineInputBorder()),
                          items: ['Auto', '12', '24', '48']
                              .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (val) =>
                              setStateDialog(() => tensionBusLiee = val!),
                        ),
                      ],

                      // ================= ACCESSOIRES =================
                      if (categorie == 'Accessoires') ...[
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: sousCategorieAccessoire,
                          decoration: const InputDecoration(
                              labelText: 'Type d\'accessoire',
                              border: OutlineInputBorder()),
                          items: accessoiresParType.keys
                              .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (val) {
                            setStateDialog(() {
                              sousCategorieAccessoire = val!;
                              final noms =
                                  accessoiresParType[sousCategorieAccessoire] ??
                                      [];
                              nomAccessoireSelectionne =
                                  noms.isNotEmpty ? noms.first : '';
                            });
                          },
                        ),
                        const SizedBox(height: 10),

                        // Condition pour afficher soit la liste déroulante, soit le champ texte libre
                        if (sousCategorieAccessoire == 'Autre (Saisie libre)')
                          TextField(
                              controller: nomAccessoirePersonnaliseController,
                              decoration: const InputDecoration(
                                  labelText:
                                      'Nom de l\'équipement (Saisie libre)',
                                  border: OutlineInputBorder()))
                        else
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: nomAccessoireSelectionne,
                            decoration: const InputDecoration(
                                labelText: 'Nom de l\'équipement',
                                border: OutlineInputBorder()),
                            items: accessoiresParType[sousCategorieAccessoire]!
                                .map((e) =>
                                    DropdownMenuItem(value: e, child: Text(e)))
                                .toList(),
                            onChanged: (val) => setStateDialog(
                                () => nomAccessoireSelectionne = val!),
                          ),

                        const SizedBox(height: 10),
                        TextField(
                            controller: descriptionAccessoireController,
                            decoration: const InputDecoration(
                                labelText:
                                    'Détails techniques (ex: 15A, 6mm²...)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        TextField(
                            controller: quantiteAccessoireController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText:
                                    'Quantité / Longueur (ex: 10 mètres, 5 unités)',
                                border: OutlineInputBorder())),
                      ],
                      // =========================================================

                      const SizedBox(height: 10),
                      TextField(
                          controller: prixController,
                          decoration: const InputDecoration(
                              labelText: 'Prix (optionnel)',
                              border: OutlineInputBorder())),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00C853)),
                  onPressed: () {
                    // Récupération du nom final
                    String nomFinal = categorie == 'Accessoires'
                        ? (sousCategorieAccessoire == 'Autre (Saisie libre)'
                            ? nomAccessoirePersonnaliseController.text
                            : nomAccessoireSelectionne)
                        : nomController.text;

                    if (nomFinal.isEmpty) return;

                    Map<String, dynamic> nouvelEquipement = {
                      'categorie': categorie,
                      'nom': nomFinal,
                      'marque': marqueController.text.isEmpty
                          ? '—'
                          : marqueController.text,
                      'prix': prixController.text,
                    };

                    if (categorie == 'Panneaux solaires') {
                      nouvelEquipement.addAll({
                        'puissance':
                            double.tryParse(puissanceController.text) ?? 0.0,
                        'voc': double.tryParse(vocController.text) ?? 0.0,
                        'vmp': double.tryParse(vmpController.text) ?? 0.0,
                        'isc': double.tryParse(iscController.text) ?? 0.0,
                        'imp': double.tryParse(impController.text) ?? 0.0,
                        'surface':
                            double.tryParse(surfaceController.text) ?? 1.95,
                        'longueur': 1.956,
                        'noct': 45.0,
                        'coefTempPmax':
                            double.tryParse(coefPmaxController.text) ?? -0.35,
                        'coefTempVoc':
                            double.tryParse(coefVocController.text) ?? -0.28,
                        'coefTempVmp':
                            double.tryParse(coefVmpController.text) ?? -0.37,
                        'tensionBusLiee': tensionBusLiee,
                        'specs':
                            '${puissanceController.text} Wc • Voc ${vocController.text} V • Vmp ${vmpController.text} V',
                      });
                    } else if (categorie == 'Batteries') {
                      nouvelEquipement.addAll({
                        'famille': familleBatterie,
                        'technologie': technoBatterie,
                        'tension':
                            double.tryParse(tensionBatController.text) ?? 12.0,
                        'capacite':
                            double.tryParse(capaciteBatController.text) ??
                                100.0,
                        'specs':
                            '$technoBatterie • ${tensionBatController.text} V • ${capaciteBatController.text} Ah',
                      });
                    } else if (categorie == 'Onduleurs') {
                      nouvelEquipement.addAll({
                        'tension':
                            double.tryParse(tensionOndController.text) ?? 48.0,
                        'puissance':
                            double.tryParse(puissanceOndController.text) ??
                                3000.0,
                        'rendement':
                            double.tryParse(rendementController.text) ?? 0.88,
                        'courantChargeur': 30.0,
                        'tensionBusLiee': tensionBusLiee,
                        'specs':
                            '${tensionOndController.text} V • ${puissanceOndController.text} W',
                      });
                    } else if (categorie == 'Régulateurs') {
                      nouvelEquipement.addAll({
                        'vMpptMax':
                            double.tryParse(vMpptMaxController.text) ?? 150.0,
                        'courant':
                            double.tryParse(courantMpptController.text) ?? 60.0,
                        'tensionMin': 15.0,
                        'stringsMax': 4,
                        'tensionBusLiee': tensionBusLiee,
                        'specs':
                            'Entrée max ${vMpptMaxController.text} V • Sortie ${courantMpptController.text} A',
                      });
                    } else if (categorie == 'Accessoires') {
                      nouvelEquipement.addAll({
                        'sousCategorie': sousCategorieAccessoire,
                        'description': descriptionAccessoireController.text,
                        'quantite': quantiteAccessoireController.text,
                        'specs':
                            '${quantiteAccessoireController.text} • ${descriptionAccessoireController.text}',
                      });
                    }

                    final currentCatalogue =
                        List.from(_box.get('catalogue', defaultValue: []));
                    currentCatalogue.add(nouvelEquipement);
                    _box.put('catalogue', currentCatalogue);

                    _chargerCatalogue();
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Équipement ajouté au catalogue !')));
                  },
                  child: const Text('Ajouter'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ==================== MODIFICATION DYNAMIQUE ====================
  void _ouvrirDialogueModification(Map<String, dynamic> equipement) {
    String categorie = equipement['categorie'] ?? 'Panneaux solaires';

    final nomController =
        TextEditingController(text: equipement['nom']?.toString() ?? '');
    final marqueController =
        TextEditingController(text: equipement['marque']?.toString() ?? '');
    final prixController =
        TextEditingController(text: equipement['prix']?.toString() ?? '0');

    // Batteries
    String familleBatterie = equipement['famille'] ?? 'Lithium-Ion';
    String technoBatterie = equipement['technologie'] ?? 'LiFePO4';
    if (!famillesBatteries.containsKey(familleBatterie))
      familleBatterie = 'Lithium-Ion';
    if (!famillesBatteries[familleBatterie]!.contains(technoBatterie))
      technoBatterie = famillesBatteries[familleBatterie]!.first;

    final tensionBatController =
        TextEditingController(text: (equipement['tension'] ?? '').toString());
    final capaciteBatController =
        TextEditingController(text: (equipement['capacite'] ?? '').toString());

    // Panneaux
    final puissanceController =
        TextEditingController(text: (equipement['puissance'] ?? '').toString());
    final vocController =
        TextEditingController(text: (equipement['voc'] ?? '').toString());
    final vmpController =
        TextEditingController(text: (equipement['vmp'] ?? '').toString());
    final iscController =
        TextEditingController(text: (equipement['isc'] ?? '').toString());
    final impController =
        TextEditingController(text: (equipement['imp'] ?? '').toString());
    final surfaceController =
        TextEditingController(text: (equipement['surface'] ?? '').toString());
    final coefVocController = TextEditingController(
        text: (equipement['coefTempVoc'] ?? '-0.28').toString());
    final coefVmpController = TextEditingController(
        text: (equipement['coefTempVmp'] ?? '-0.37').toString());
    final coefPmaxController = TextEditingController(
        text: (equipement['coefTempPmax'] ?? '-0.35').toString());

    // Onduleurs / Régulateurs
    String tensionBusLiee = equipement['tensionBusLiee'] ?? 'Auto';
    final tensionOndController =
        TextEditingController(text: (equipement['tension'] ?? '').toString());
    final puissanceOndController =
        TextEditingController(text: (equipement['puissance'] ?? '').toString());
    final rendementController = TextEditingController(
        text: (equipement['rendement'] ?? '0.88').toString());
    final vMpptMaxController =
        TextEditingController(text: (equipement['vMpptMax'] ?? '').toString());
    final courantMpptController =
        TextEditingController(text: (equipement['courant'] ?? '').toString());

    // Accessoires
    String sousCategorieAccessoire =
        (equipement['sousCategorie'] ?? accessoiresParType.keys.first)
            .toString();
    // Anciennes données : 'Autre' devient 'Autre (Saisie libre)'
    if (sousCategorieAccessoire == 'Autre') {
      sousCategorieAccessoire = 'Autre (Saisie libre)';
    }
    if (!accessoiresParType.containsKey(sousCategorieAccessoire)) {
      sousCategorieAccessoire = 'Autre (Saisie libre)';
    }
    final nomAccessoirePersonnaliseController = TextEditingController(
        text: sousCategorieAccessoire == 'Autre (Saisie libre)'
            ? (equipement['nom']?.toString() ?? '')
            : '');
    final nomsPossibles = accessoiresParType[sousCategorieAccessoire] ?? [];
    String nomAccessoireSelectionne = (equipement['nom'] ?? '').toString();
    if (nomsPossibles.isNotEmpty &&
        !nomsPossibles.contains(nomAccessoireSelectionne)) {
      nomAccessoireSelectionne = nomsPossibles.first;
    }
    final descriptionAccessoireController = TextEditingController(
        text: equipement['description']?.toString() ?? '');
    final quantiteAccessoireController =
        TextEditingController(text: equipement['quantite']?.toString() ?? '');

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Modifier un équipement'),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: MediaQuery.of(context).size.width < 520
                      ? double.maxFinite
                      : 450,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                          controller: TextEditingController(text: categorie),
                          enabled: false,
                          decoration: const InputDecoration(
                              labelText: 'Catégorie',
                              border: OutlineInputBorder())),
                      const SizedBox(height: 10),

                      // Si ce n'est pas un accessoire, on affiche un simple champ texte
                      if (categorie != 'Accessoires')
                        TextField(
                            controller: nomController,
                            decoration: const InputDecoration(
                                labelText: 'Nom de l\'équipement',
                                border: OutlineInputBorder())),

                      const SizedBox(height: 10),
                      TextField(
                          controller: marqueController,
                          decoration: const InputDecoration(
                              labelText: 'Marque',
                              border: OutlineInputBorder())),
                      const SizedBox(height: 10),

                      // ================= BATTERIES =================
                      if (categorie == 'Batteries') ...[
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: familleBatterie,
                          decoration: const InputDecoration(
                              labelText: 'Famille',
                              border: OutlineInputBorder()),
                          items: famillesBatteries.keys
                              .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (val) {
                            setStateDialog(() {
                              familleBatterie = val!;
                              technoBatterie =
                                  famillesBatteries[familleBatterie]!.first;
                            });
                          },
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: technoBatterie,
                          decoration: const InputDecoration(
                              labelText: 'Technologie',
                              border: OutlineInputBorder()),
                          items: famillesBatteries[familleBatterie]!
                              .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (val) =>
                              setStateDialog(() => technoBatterie = val!),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                            controller: tensionBatController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Tension nominale (V)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        TextField(
                            controller: capaciteBatController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Capacité (Ah)',
                                border: OutlineInputBorder())),
                      ],

                      // ================= PANNEAUX =================
                      if (categorie == 'Panneaux solaires') ...[
                        TextField(
                            controller: puissanceController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Puissance (Wc)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                                child: TextField(
                                    controller: vocController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                        labelText: 'Voc (V)',
                                        border: OutlineInputBorder()))),
                            const SizedBox(width: 8),
                            Expanded(
                                child: TextField(
                                    controller: vmpController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                        labelText: 'Vmp (V)',
                                        border: OutlineInputBorder()))),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                                child: TextField(
                                    controller: iscController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                        labelText: 'Isc (A)',
                                        border: OutlineInputBorder()))),
                            const SizedBox(width: 8),
                            Expanded(
                                child: TextField(
                                    controller: impController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                        labelText: 'Imp (A)',
                                        border: OutlineInputBorder()))),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextField(
                            controller: surfaceController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Surface (m²)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                                child: TextField(
                                    controller: coefVocController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                        labelText: 'Coef Voc (%/°C)',
                                        border: OutlineInputBorder()))),
                            const SizedBox(width: 8),
                            Expanded(
                                child: TextField(
                                    controller: coefVmpController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                        labelText: 'Coef Vmp (%/°C)',
                                        border: OutlineInputBorder()))),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextField(
                            controller: coefPmaxController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Coef Pmax (%/°C)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: tensionBusLiee,
                          decoration: const InputDecoration(
                              labelText: 'Tension de bus ciblée',
                              border: OutlineInputBorder()),
                          items: ['Auto', '12', '24', '48']
                              .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (val) =>
                              setStateDialog(() => tensionBusLiee = val!),
                        ),
                      ],

                      // ================= ONDULEURS =================
                      if (categorie == 'Onduleurs') ...[
                        TextField(
                            controller: tensionOndController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Tension DC (V)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        TextField(
                            controller: puissanceOndController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Puissance continue (W)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        TextField(
                            controller: rendementController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Rendement (ex: 0.88)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: tensionBusLiee,
                          decoration: const InputDecoration(
                              labelText: 'Compatible avec bus (V)',
                              border: OutlineInputBorder()),
                          items: ['Auto', '12', '24', '48']
                              .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (val) =>
                              setStateDialog(() => tensionBusLiee = val!),
                        ),
                      ],

                      // ================= RÉGULATEURS =================
                      if (categorie == 'Régulateurs') ...[
                        TextField(
                            controller: vMpptMaxController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Tension PV max (V)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        TextField(
                            controller: courantMpptController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Courant sortie (A)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: tensionBusLiee,
                          decoration: const InputDecoration(
                              labelText: 'Compatible avec bus (V)',
                              border: OutlineInputBorder()),
                          items: ['Auto', '12', '24', '48']
                              .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (val) =>
                              setStateDialog(() => tensionBusLiee = val!),
                        ),
                      ],

                      // ================= ACCESSOIRES =================
                      if (categorie == 'Accessoires') ...[
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: sousCategorieAccessoire,
                          decoration: const InputDecoration(
                              labelText: 'Type d\'accessoire',
                              border: OutlineInputBorder()),
                          items: accessoiresParType.keys
                              .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (val) {
                            setStateDialog(() {
                              sousCategorieAccessoire = val!;
                              final noms =
                                  accessoiresParType[sousCategorieAccessoire] ??
                                      [];
                              nomAccessoireSelectionne =
                                  noms.isNotEmpty ? noms.first : '';
                            });
                          },
                        ),
                        const SizedBox(height: 10),
                        if (sousCategorieAccessoire == 'Autre (Saisie libre)')
                          TextField(
                              controller: nomAccessoirePersonnaliseController,
                              decoration: const InputDecoration(
                                  labelText:
                                      'Nom de l\'équipement (Saisie libre)',
                                  border: OutlineInputBorder()))
                        else
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: nomAccessoireSelectionne,
                            decoration: const InputDecoration(
                                labelText: 'Nom de l\'équipement',
                                border: OutlineInputBorder()),
                            items:
                                (accessoiresParType[sousCategorieAccessoire] ??
                                        [])
                                    .map((e) => DropdownMenuItem(
                                        value: e, child: Text(e)))
                                    .toList(),
                            onChanged: (val) => setStateDialog(
                                () => nomAccessoireSelectionne = val!),
                          ),
                        const SizedBox(height: 10),
                        TextField(
                            controller: descriptionAccessoireController,
                            decoration: const InputDecoration(
                                labelText:
                                    'Détails techniques (ex: 15A, 6mm²...)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 10),
                        TextField(
                            controller: quantiteAccessoireController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText:
                                    'Quantité / Longueur (ex: 10 mètres, 5 unités)',
                                border: OutlineInputBorder())),
                      ],

                      const SizedBox(height: 10),
                      TextField(
                          controller: prixController,
                          decoration: const InputDecoration(
                              labelText: 'Prix (optionnel)',
                              border: OutlineInputBorder())),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00C853)),
                  onPressed: () {
                    String nomFinal = categorie == 'Accessoires'
                        ? (sousCategorieAccessoire == 'Autre (Saisie libre)'
                            ? nomAccessoirePersonnaliseController.text
                            : nomAccessoireSelectionne)
                        : nomController.text;
                    if (nomFinal.isEmpty) return;

                    Map<String, dynamic> equipementModifie = {
                      'categorie': categorie,
                      'nom': nomFinal,
                      'marque': marqueController.text.isEmpty
                          ? '—'
                          : marqueController.text,
                      'prix': prixController.text,
                    };

                    if (categorie == 'Panneaux solaires') {
                      equipementModifie.addAll({
                        'puissance':
                            double.tryParse(puissanceController.text) ?? 0.0,
                        'voc': double.tryParse(vocController.text) ?? 0.0,
                        'vmp': double.tryParse(vmpController.text) ?? 0.0,
                        'isc': double.tryParse(iscController.text) ?? 0.0,
                        'imp': double.tryParse(impController.text) ?? 0.0,
                        'surface':
                            double.tryParse(surfaceController.text) ?? 1.95,
                        'longueur': equipement['longueur'] ?? 1.956,
                        'noct': equipement['noct'] ?? 45.0,
                        'coefTempPmax':
                            double.tryParse(coefPmaxController.text) ?? -0.35,
                        'coefTempVoc':
                            double.tryParse(coefVocController.text) ?? -0.28,
                        'coefTempVmp':
                            double.tryParse(coefVmpController.text) ?? -0.37,
                        'tensionBusLiee': tensionBusLiee,
                        'specs':
                            '${puissanceController.text} Wc • Voc ${vocController.text} V • Vmp ${vmpController.text} V',
                      });
                    } else if (categorie == 'Batteries') {
                      equipementModifie.addAll({
                        'famille': familleBatterie,
                        'technologie': technoBatterie,
                        'tension':
                            double.tryParse(tensionBatController.text) ?? 12.0,
                        'capacite':
                            double.tryParse(capaciteBatController.text) ??
                                100.0,
                        'specs':
                            '$technoBatterie • ${tensionBatController.text} V • ${capaciteBatController.text} Ah',
                      });
                    } else if (categorie == 'Onduleurs') {
                      equipementModifie.addAll({
                        'tension':
                            double.tryParse(tensionOndController.text) ?? 48.0,
                        'puissance':
                            double.tryParse(puissanceOndController.text) ??
                                3000.0,
                        'rendement':
                            double.tryParse(rendementController.text) ?? 0.88,
                        'courantChargeur':
                            equipement['courantChargeur'] ?? 30.0,
                        'tensionBusLiee': tensionBusLiee,
                        'specs':
                            '${tensionOndController.text} V • ${puissanceOndController.text} W',
                      });
                    } else if (categorie == 'Régulateurs') {
                      equipementModifie.addAll({
                        'vMpptMax':
                            double.tryParse(vMpptMaxController.text) ?? 150.0,
                        'courant':
                            double.tryParse(courantMpptController.text) ?? 60.0,
                        'tensionMin': equipement['tensionMin'] ?? 15.0,
                        'stringsMax': equipement['stringsMax'] ?? 4,
                        'tensionBusLiee': tensionBusLiee,
                        'specs':
                            'Entrée max ${vMpptMaxController.text} V • Sortie ${courantMpptController.text} A',
                      });
                    } else if (categorie == 'Accessoires') {
                      equipementModifie.addAll({
                        'sousCategorie': sousCategorieAccessoire,
                        'description': descriptionAccessoireController.text,
                        'quantite': quantiteAccessoireController.text,
                        'specs':
                            '${quantiteAccessoireController.text} • ${descriptionAccessoireController.text}',
                      });
                    }

                    final currentCatalogue =
                        List.from(_box.get('catalogue', defaultValue: []));
                    final index = currentCatalogue.indexWhere((e) =>
                        e['nom'] == equipement['nom'] &&
                        e['categorie'] == equipement['categorie']);
                    if (index != -1) {
                      currentCatalogue[index] = equipementModifie;
                      _box.put('catalogue', currentCatalogue);
                      _chargerCatalogue();
                    }

                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Équipement modifié avec succès !'),
                        backgroundColor: Color(0xFF00C853)));
                  },
                  child: const Text('Enregistrer les modifications'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ==================== ADAPTATION ANDROID / WINDOWS ====================
  /// Téléphone : largeur < 700 px (cartes empilées, boutons en colonne).
  /// Windows / tablette : tableau complet.
  bool _estMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < 700;

  void _confirmerReinitialisation() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Réinitialiser le catalogue ?'),
        content: const Text(
            'Cela supprimera vos ajouts manuels et remettra tous les composants de base.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              _reinitialiserCatalogueBase();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Catalogue réinitialisé !')));
            },
            child: const Text('Réinitialiser',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _supprimerEquipement(dynamic item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer cet équipement ?'),
        content: Text('« ${item['nom']} » sera retiré du catalogue.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              final idx = _catalogue.indexOf(item);
              if (idx != -1) {
                setState(() {
                  _catalogue.removeAt(idx);
                  _box.put('catalogue', _catalogue);
                });
              }
              Navigator.pop(ctx);
            },
            child:
                const Text('Supprimer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String _texteSecurise(dynamic v, [String defaut = '—']) {
    final t = v?.toString() ?? '';
    return t.isEmpty ? defaut : t;
  }

  // ---------- En-tête ----------
  Widget _buildEntete(bool mobile) {
    return Row(
      children: [
        Icon(Icons.shopping_cart,
            size: mobile ? 30 : 40, color: const Color(0xFF1E3A5F)),
        SizedBox(width: mobile ? 10 : 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Catalogue des équipements',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: mobile ? 20 : 28,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E3A5F))),
              Text('Consultez, modifiez et ajoutez vos équipements.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: mobile ? 12 : 14,
                      color: Colors.black54,
                      fontStyle: FontStyle.italic)),
            ],
          ),
        ),
      ],
    );
  }

  // ---------- Boutons ----------
  Widget _buildBoutons(bool mobile) {
    final reinit = OutlinedButton.icon(
      onPressed: _confirmerReinitialisation,
      icon: const Icon(Icons.refresh, color: Colors.red),
      label: const Text('Réinitialiser', style: TextStyle(color: Colors.red)),
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: Colors.red),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
    final ajout = ElevatedButton.icon(
      onPressed: _ouvrirDialogueAjout,
      icon: const Icon(Icons.add),
      label: Text(mobile ? 'Ajouter' : 'Ajouter un équipement'),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF00C853),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );

    if (mobile) {
      return Row(
        children: [
          Expanded(child: reinit),
          const SizedBox(width: 10),
          Expanded(child: ajout),
        ],
      );
    }
    // Windows : boutons compacts alignés à droite
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [reinit, const SizedBox(width: 12), ajout],
    );
  }

  // ---------- Recherche + filtre ----------
  Widget _buildFiltres(bool mobile) {
    final decoration = InputDecoration(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
    );

    final recherche = TextField(
      onChanged: (val) => setState(() => _recherche = val),
      decoration: decoration.copyWith(
        hintText: mobile
            ? 'Rechercher...'
            : 'Rechercher un équipement ou une marque...',
        prefixIcon: const Icon(Icons.search),
      ),
    );

    final categories = _categories;
    final filtre = DropdownButtonFormField<String>(
      isExpanded: true,
      value:
          categories.contains(_categorieFiltre) ? _categorieFiltre : 'Toutes',
      decoration: decoration,
      items: categories
          .map((cat) => DropdownMenuItem(
              value: cat, child: Text(cat, overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: (val) => setState(() => _categorieFiltre = val ?? 'Toutes'),
    );

    if (mobile) {
      return Column(
        children: [recherche, const SizedBox(height: 10), filtre],
      );
    }
    return Row(
      children: [
        Expanded(flex: 3, child: recherche),
        const SizedBox(width: 12),
        Expanded(flex: 2, child: filtre),
      ],
    );
  }

  // ---------- Actions (modifier / supprimer) ----------
  Widget _buildActions(dynamic item) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.edit, color: Colors.blue),
          tooltip: 'Modifier',
          onPressed: () =>
              _ouvrirDialogueModification(Map<String, dynamic>.from(item)),
        ),
        IconButton(
          icon: const Icon(Icons.delete, color: Colors.red),
          tooltip: 'Supprimer',
          onPressed: () => _supprimerEquipement(item),
        ),
      ],
    );
  }

  Widget _buildBadgeCategorie(String categorie) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: const Color(0xFF00C853).withOpacity(0.1),
          borderRadius: BorderRadius.circular(4)),
      child: Text(categorie,
          style: const TextStyle(
              color: Color(0xFF00C853),
              fontSize: 12,
              fontWeight: FontWeight.w600)),
    );
  }

  // ---------- Affichage téléphone : liste de cartes ----------
  Widget _buildListeMobile() {
    final liste = _catalogueFiltre;
    return ListView.separated(
      padding: const EdgeInsets.all(8),
      itemCount: liste.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = liste[index];
        final specs = _texteSecurise(item['specs'], '');
        return Card(
          elevation: 1,
          margin: EdgeInsets.zero,
          color: index % 2 == 0 ? Colors.white : const Color(0xFFF8F9FA),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildBadgeCategorie(_texteSecurise(item['categorie'])),
                    const Spacer(),
                    _buildActions(item),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_texteSecurise(item['nom']),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text('Marque : ${_texteSecurise(item['marque'])}',
                          style: const TextStyle(
                              fontSize: 13, color: Colors.black54)),
                      if (specs.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(specs,
                            style: const TextStyle(
                                fontSize: 13, color: Colors.black87)),
                      ],
                      const SizedBox(height: 4),
                      Text('Prix : ${_texteSecurise(item['prix'])}',
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------- Affichage Windows / tablette : tableau ----------
  Widget _buildTableauDesktop(double largeurDispo) {
    final liste = _catalogueFiltre;
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          // Le tableau occupe toute la largeur disponible
          constraints: BoxConstraints(minWidth: largeurDispo),
          child: DataTable(
            horizontalMargin: 20,
            columnSpacing: 30,
            headingRowColor: WidgetStateProperty.all(const Color(0xFF2C3E50)),
            headingTextStyle: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
            columns: const [
              DataColumn(label: Text('Catégorie')),
              DataColumn(label: Text('Équipement')),
              DataColumn(label: Text('Marque')),
              DataColumn(label: Text('Caractéristiques')),
              DataColumn(label: Text('Prix')),
              DataColumn(label: Text('Action')),
            ],
            rows: List<DataRow>.generate(liste.length, (index) {
              final item = liste[index];
              return DataRow(
                color: WidgetStateProperty.resolveWith<Color?>((states) =>
                    index % 2 == 0 ? Colors.white : const Color(0xFFF8F9FA)),
                cells: [
                  DataCell(
                      _buildBadgeCategorie(_texteSecurise(item['categorie']))),
                  DataCell(Text(_texteSecurise(item['nom']),
                      style: const TextStyle(fontWeight: FontWeight.w500))),
                  DataCell(Text(_texteSecurise(item['marque']))),
                  DataCell(SizedBox(
                      width: 320,
                      child: Tooltip(
                        message: _texteSecurise(item['specs'], ''),
                        child: Text(_texteSecurise(item['specs'], ''),
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 13, color: Colors.black87)),
                      ))),
                  DataCell(Text(_texteSecurise(item['prix']))),
                  DataCell(_buildActions(item)),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  // ==================== UI PRINCIPALE ====================
  @override
  Widget build(BuildContext context) {
    final bool mobile = _estMobile(context);

    return Container(
      color: const Color(0xFFF5F6F8),
      padding: EdgeInsets.all(mobile ? 10.0 : 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildEntete(mobile),
          SizedBox(height: mobile ? 12 : 16),
          _buildBoutons(mobile),
          SizedBox(height: mobile ? 12 : 16),
          _buildFiltres(mobile),
          SizedBox(height: mobile ? 12 : 16),
          Expanded(
            child: Card(
              elevation: 4,
              shadowColor: Colors.black12,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _catalogueFiltre.isEmpty
                    ? const Center(
                        child: Text('Aucun équipement trouvé.',
                            style:
                                TextStyle(color: Colors.black54, fontSize: 16)))
                    : LayoutBuilder(
                        builder: (context, c) => mobile
                            ? _buildListeMobile()
                            : _buildTableauDesktop(c.maxWidth),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
