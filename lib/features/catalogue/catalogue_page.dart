import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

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

  @override
  void initState() {
    super.initState();
    _box = Hive.box('nuru_db_v2');
    _chargerCatalogue();
  }

  // ✅ CORRECTION : On ne réinitialise que si la liste est VRAIMENT vide
  // ET que le catalogue n'a jamais été initialisé (clé absente).
  void _chargerCatalogue() {
    final data = _box.get('catalogue', defaultValue: null);
    if (data == null || (data is List && data.isEmpty)) {
      // Seulement si la clé n'existe pas du tout ou si elle est vide pour la première fois
      if (!_box.containsKey('catalogue')) {
        _reinitialiserCatalogueBase();
      } else {
        setState(() => _catalogue = List.from(data ?? []));
      }
    } else {
      setState(() => _catalogue = List.from(data));
    }
  }

  // --- FONCTION POUR RÉINITIALISER LA BASE DU CATALOGUE ---
  void _reinitialiserCatalogueBase() {
    final demoData = [
      // ==========================================
      // A. MODULES PV
      // ==========================================
      {
        'categorie': 'Panneaux solaires',
        'nom': '30 Wc – 12 V (Petit kit)',
        'marque': 'Générique',
        'puissance': 30.0,
        'voc': 21.5,
        'vmp': 17.5,
        'isc': 1.85,
        'imp': 1.70,
        'longueur': 0.45,
        'surface': 0.28,
        'noct': 45.0,
        'coefTempPmax': -0.35,
        'coefTempVoc': -0.28,
        'coefTempVmp': -0.37,
        'specs': '30 Wc • Voc 21.5 V • Vmp 17.5 V',
        'prix': '—'
      },
      {
        'categorie': 'Panneaux solaires',
        'nom': '70 Wc – 12 V (Polycristallin)',
        'marque': 'Générique',
        'puissance': 70.0,
        'voc': 21.8,
        'vmp': 17.6,
        'isc': 4.20,
        'imp': 3.90,
        'longueur': 0.75,
        'surface': 0.48,
        'noct': 45.0,
        'coefTempPmax': -0.35,
        'coefTempVoc': -0.28,
        'coefTempVmp': -0.37,
        'specs': '70 Wc • Voc 21.8 V • Vmp 17.6 V',
        'prix': '—'
      },
      {
        'categorie': 'Panneaux solaires',
        'nom': '80 Wc – 12 V (Monocristallin)',
        'marque': 'Générique',
        'puissance': 80.0,
        'voc': 22.0,
        'vmp': 18.0,
        'isc': 4.80,
        'imp': 4.40,
        'longueur': 0.82,
        'surface': 0.52,
        'noct': 45.0,
        'coefTempPmax': -0.35,
        'coefTempVoc': -0.28,
        'coefTempVmp': -0.37,
        'specs': '80 Wc • Voc 22.0 V • Vmp 18.0 V',
        'prix': '—'
      },
      {
        'categorie': 'Panneaux solaires',
        'nom': '100 Wc – 12 V (36 cellules)',
        'marque': 'Générique',
        'puissance': 100.0,
        'voc': 22.5,
        'vmp': 18.5,
        'isc': 6.1,
        'imp': 5.4,
        'longueur': 1.0,
        'surface': 0.67,
        'noct': 45.0,
        'coefTempPmax': -0.35,
        'coefTempVoc': -0.28,
        'coefTempVmp': -0.37,
        'specs': '100 Wc • Voc 22.5 V • Vmp 18.5 V',
        'prix': '—'
      },
      {
        'categorie': 'Panneaux solaires',
        'nom': '330 Wc – Monocristallin',
        'marque': 'Générique',
        'puissance': 330.0,
        'voc': 40.5,
        'vmp': 33.5,
        'isc': 9.8,
        'imp': 9.5,
        'longueur': 1.95,
        'surface': 1.94,
        'noct': 45.0,
        'coefTempPmax': -0.35,
        'coefTempVoc': -0.29,
        'coefTempVmp': -0.35,
        'specs': '330 Wc • Voc 40.5 V • Vmp 33.5 V',
        'prix': '—'
      },
      {
        'categorie': 'Panneaux solaires',
        'nom': '400 Wc – PERC',
        'marque': 'Générique',
        'puissance': 400.0,
        'voc': 37.4,
        'vmp': 31.0,
        'isc': 13.7,
        'imp': 12.9,
        'longueur': 1.72,
        'surface': 1.95,
        'noct': 45.0,
        'coefTempPmax': -0.35,
        'coefTempVoc': -0.28,
        'coefTempVmp': -0.37,
        'specs': '400 Wc • Voc 37.4 V • Vmp 31.0 V',
        'prix': '—'
      },
      {
        'categorie': 'Panneaux solaires',
        'nom': '450 Wc – PERC',
        'marque': 'Générique',
        'puissance': 450.0,
        'voc': 41.4,
        'vmp': 34.3,
        'isc': 13.8,
        'imp': 13.1,
        'longueur': 1.87,
        'surface': 2.1,
        'noct': 45.0,
        'coefTempPmax': -0.35,
        'coefTempVoc': -0.28,
        'coefTempVmp': -0.37,
        'specs': '450 Wc • Voc 41.4 V • Vmp 34.3 V',
        'prix': '—'
      },
      {
        'categorie': 'Panneaux solaires',
        'nom': '500 Wc – Monocristallin',
        'marque': 'Générique',
        'puissance': 500.0,
        'voc': 45.5,
        'vmp': 38.0,
        'isc': 13.9,
        'imp': 13.2,
        'longueur': 2.09,
        'surface': 2.21,
        'noct': 44.0,
        'coefTempPmax': -0.34,
        'coefTempVoc': -0.28,
        'coefTempVmp': -0.35,
        'specs': '500 Wc • Voc 45.5 V • Vmp 38.0 V',
        'prix': '—'
      },
      {
        'categorie': 'Panneaux solaires',
        'nom': '550 Wc – TOPCon',
        'marque': 'Générique',
        'puissance': 550.0,
        'voc': 49.5,
        'vmp': 41.5,
        'isc': 14.0,
        'imp': 13.25,
        'longueur': 2.27,
        'surface': 2.58,
        'noct': 45.0,
        'coefTempPmax': -0.34,
        'coefTempVoc': -0.27,
        'coefTempVmp': -0.33,
        'specs': '550 Wc • Voc 49.5 V • Vmp 41.5 V',
        'prix': '—'
      },
      {
        'categorie': 'Panneaux solaires',
        'nom': '600 Wc – TOPCon',
        'marque': 'Générique',
        'puissance': 600.0,
        'voc': 52.3,
        'vmp': 43.5,
        'isc': 14.5,
        'imp': 13.8,
        'longueur': 2.38,
        'surface': 2.7,
        'noct': 45.0,
        'coefTempPmax': -0.34,
        'coefTempVoc': -0.27,
        'coefTempVmp': -0.33,
        'specs': '600 Wc • Voc 52.3 V • Vmp 43.5 V',
        'prix': '—'
      },

      // ==========================================
      // B. BATTERIES
      // ==========================================
      {
        'categorie': 'Batteries',
        'nom': 'LiFePO4 12.8 V – 50 Ah',
        'marque': 'Générique',
        'technologie': 'LiFePO4',
        'tension': 12.8,
        'capacite': 50.0,
        'specs': '12.8 V • 50 Ah • LiFePO4',
        'prix': '—'
      },
      {
        'categorie': 'Batteries',
        'nom': 'LiFePO4 12.8 V – 100 Ah',
        'marque': 'Générique',
        'technologie': 'LiFePO4',
        'tension': 12.8,
        'capacite': 100.0,
        'specs': '12.8 V • 100 Ah • LiFePO4',
        'prix': '—'
      },
      {
        'categorie': 'Batteries',
        'nom': 'LiFePO4 12.8 V – 200 Ah',
        'marque': 'Générique',
        'technologie': 'LiFePO4',
        'tension': 12.8,
        'capacite': 200.0,
        'specs': '12.8 V • 200 Ah • LiFePO4',
        'prix': '—'
      },
      {
        'categorie': 'Batteries',
        'nom': 'LiFePO4 25.6 V – 100 Ah',
        'marque': 'Générique',
        'technologie': 'LiFePO4',
        'tension': 25.6,
        'capacite': 100.0,
        'specs': '25.6 V • 100 Ah • LiFePO4',
        'prix': '—'
      },
      {
        'categorie': 'Batteries',
        'nom': 'LiFePO4 51.2 V – 100 Ah',
        'marque': 'Générique',
        'technologie': 'LiFePO4',
        'tension': 51.2,
        'capacite': 100.0,
        'specs': '51.2 V • 100 Ah • LiFePO4',
        'prix': '—'
      },
      {
        'categorie': 'Batteries',
        'nom': 'LiFePO4 51.2 V – 200 Ah',
        'marque': 'Générique',
        'technologie': 'LiFePO4',
        'tension': 51.2,
        'capacite': 200.0,
        'specs': '51.2 V • 200 Ah • LiFePO4',
        'prix': '—'
      },
      {
        'categorie': 'Batteries',
        'nom': 'AGM / Gel 12 V – 50 Ah',
        'marque': 'Générique',
        'technologie': 'AGM',
        'tension': 12.0,
        'capacite': 50.0,
        'specs': '12 V • 50 Ah • AGM/Gel',
        'prix': '—'
      },
      {
        'categorie': 'Batteries',
        'nom': 'AGM / Gel 12 V – 70 Ah',
        'marque': 'Générique',
        'technologie': 'AGM',
        'tension': 12.0,
        'capacite': 70.0,
        'specs': '12 V • 70 Ah • AGM/Gel',
        'prix': '—'
      },
      {
        'categorie': 'Batteries',
        'nom': 'AGM / Gel 12 V – 100 Ah',
        'marque': 'Générique',
        'technologie': 'AGM',
        'tension': 12.0,
        'capacite': 100.0,
        'specs': '12 V • 100 Ah • AGM/Gel',
        'prix': '—'
      },
      {
        'categorie': 'Batteries',
        'nom': 'AGM / Gel 12 V – 200 Ah',
        'marque': 'Générique',
        'technologie': 'AGM',
        'tension': 12.0,
        'capacite': 200.0,
        'specs': '12 V • 200 Ah • AGM/Gel',
        'prix': '—'
      },
      {
        'categorie': 'Batteries',
        'nom': 'OPzS 2 V – 800 Ah',
        'marque': 'Générique',
        'technologie': 'OPzS',
        'tension': 2.0,
        'capacite': 800.0,
        'specs': '2 V • 800 Ah • OPzS',
        'prix': '—'
      },
      {
        'categorie': 'Batteries',
        'nom': 'OPzS 2 V – 1500 Ah',
        'marque': 'Générique',
        'technologie': 'OPzS',
        'tension': 2.0,
        'capacite': 1500.0,
        'specs': '2 V • 1500 Ah • OPzS',
        'prix': '—'
      },
      {
        'categorie': 'Batteries',
        'nom': 'OPzS 2 V – 3000 Ah',
        'marque': 'HK MBOURDA',
        'technologie': 'OPzS',
        'tension': 2.0,
        'capacite': 3000.0,
        'specs': '2 V • 3000 Ah • OPzS',
        'prix': '0'
      },
      {
        'categorie': 'Batteries',
        'nom': 'OPzV 2 V – 1000 Ah',
        'marque': 'Générique',
        'technologie': 'OPzV',
        'tension': 2.0,
        'capacite': 1000.0,
        'specs': '2 V • 1000 Ah • OPzV',
        'prix': '—'
      },
      {
        'categorie': 'Batteries',
        'nom': 'OPzV 2 V – 2000 Ah',
        'marque': 'Générique',
        'technologie': 'OPzV',
        'tension': 2.0,
        'capacite': 2000.0,
        'specs': '2 V • 2000 Ah • OPzV',
        'prix': '—'
      },
      {
        'categorie': 'Batteries',
        'nom': 'Plomb-Acide 12 V – 100 Ah',
        'marque': 'Générique',
        'technologie': 'Plomb-Acide',
        'tension': 12.0,
        'capacite': 100.0,
        'specs': '12 V • 100 Ah • Plomb ouvert',
        'prix': '—'
      },
      {
        'categorie': 'Batteries',
        'nom': 'Plomb-Calcium 12 V – 150 Ah',
        'marque': 'Générique',
        'technologie': 'Plomb-Calcium',
        'tension': 12.0,
        'capacite': 150.0,
        'specs': '12 V • 150 Ah • Plomb-Calcium',
        'prix': '—'
      },
      {
        'categorie': 'Batteries',
        'nom': 'Sodium-Ion 12 V – 100 Ah',
        'marque': 'Générique',
        'technologie': 'Sodium-Ion',
        'tension': 12.0,
        'capacite': 100.0,
        'specs': '12 V • 100 Ah • Sodium-Ion',
        'prix': '—'
      },

      // ==========================================
      // C. ONDULEURS
      // ==========================================
      {
        'categorie': 'Onduleurs',
        'nom': 'Onduleur 12 V – 300 W',
        'marque': 'Générique',
        'tension': 12.0,
        'puissance': 300.0,
        'rendement': 0.88,
        'courantChargeur': 20.0,
        'specs': '12 V • 300 W continu • 20 A chargeur',
        'prix': '—'
      },
      {
        'categorie': 'Onduleurs',
        'nom': 'Onduleur 12 V – 500 W',
        'marque': 'Générique',
        'tension': 12.0,
        'puissance': 500.0,
        'rendement': 0.88,
        'courantChargeur': 20.0,
        'specs': '12 V • 500 W continu • 20 A chargeur',
        'prix': '—'
      },
      {
        'categorie': 'Onduleurs',
        'nom': 'Onduleur 12 V – 1000 W',
        'marque': 'Générique',
        'tension': 12.0,
        'puissance': 1000.0,
        'rendement': 0.88,
        'courantChargeur': 30.0,
        'specs': '12 V • 1000 W continu • 30 A chargeur',
        'prix': '—'
      },
      {
        'categorie': 'Onduleurs',
        'nom': 'Onduleur 24 V – 1000 W',
        'marque': 'Générique',
        'tension': 24.0,
        'puissance': 1000.0,
        'rendement': 0.88,
        'courantChargeur': 30.0,
        'specs': '24 V • 1000 W continu • 30 A chargeur',
        'prix': '—'
      },
      {
        'categorie': 'Onduleurs',
        'nom': 'Onduleur 24 V – 3000 W',
        'marque': 'Générique',
        'tension': 24.0,
        'puissance': 3000.0,
        'rendement': 0.88,
        'courantChargeur': 60.0,
        'specs': '24 V • 3000 W continu • 60 A chargeur',
        'prix': '—'
      },
      {
        'categorie': 'Onduleurs',
        'nom': 'Onduleur 48 V – 3000 W',
        'marque': 'Générique',
        'tension': 48.0,
        'puissance': 3000.0,
        'rendement': 0.88,
        'courantChargeur': 60.0,
        'specs': '48 V • 3000 W continu • 60 A chargeur',
        'prix': '—'
      },
      {
        'categorie': 'Onduleurs',
        'nom': 'Onduleur 48 V – 5000 W',
        'marque': 'Générique',
        'tension': 48.0,
        'puissance': 5000.0,
        'rendement': 0.90,
        'courantChargeur': 80.0,
        'specs': '48 V • 5000 W continu • 80 A chargeur',
        'prix': '—'
      },
      {
        'categorie': 'Onduleurs',
        'nom': 'Onduleur hybride 3 kVA / 48 V',
        'marque': 'Générique',
        'tension': 48.0,
        'puissance': 3000.0,
        'rendement': 0.92,
        'courantChargeur': 60.0,
        'specs': '48 V • 3000 VA • MPPT 60A',
        'prix': '—'
      },
      {
        'categorie': 'Onduleurs',
        'nom': 'Onduleur hybride 5 kVA / 48 V',
        'marque': 'Growatt SPF 5000',
        'tension': 48.0,
        'puissance': 5000.0,
        'rendement': 0.92,
        'courantChargeur': 80.0,
        'specs': '48 V • 5000 VA • MPPT 80A',
        'prix': '—'
      },
      {
        'categorie': 'Onduleurs',
        'nom': 'Onduleur hybride 8 kVA / 48 V',
        'marque': 'Générique',
        'tension': 48.0,
        'puissance': 8000.0,
        'rendement': 0.93,
        'courantChargeur': 120.0,
        'specs': '48 V • 8000 VA • MPPT 120A',
        'prix': '—'
      },

      // ==========================================
      // D. RÉGULATEURS MPPT
      // ==========================================
      {
        'categorie': 'Régulateurs',
        'nom': 'MPPT 75/15',
        'marque': 'Générique',
        'vMpptMax': 75.0,
        'courant': 15.0,
        'tensionMin': 15.0,
        'stringsMax': 2,
        'specs': 'Entrée PV max 75 V • Sortie 15 A',
        'prix': '—'
      },
      {
        'categorie': 'Régulateurs',
        'nom': 'MPPT 100/20',
        'marque': 'Générique',
        'vMpptMax': 100.0,
        'courant': 20.0,
        'tensionMin': 15.0,
        'stringsMax': 3,
        'specs': 'Entrée PV max 100 V • Sortie 20 A',
        'prix': '—'
      },
      {
        'categorie': 'Régulateurs',
        'nom': 'MPPT 100/30',
        'marque': 'Générique',
        'vMpptMax': 100.0,
        'courant': 30.0,
        'tensionMin': 15.0,
        'stringsMax': 4,
        'specs': 'Entrée PV max 100 V • Sortie 30 A',
        'prix': '—'
      },
      {
        'categorie': 'Régulateurs',
        'nom': 'MPPT 100/50',
        'marque': 'Générique',
        'vMpptMax': 100.0,
        'courant': 50.0,
        'tensionMin': 15.0,
        'stringsMax': 4,
        'specs': 'Entrée PV max 100 V • Sortie 50 A',
        'prix': '—'
      },
      {
        'categorie': 'Régulateurs',
        'nom': 'MPPT 150/35',
        'marque': 'Générique',
        'vMpptMax': 150.0,
        'courant': 35.0,
        'tensionMin': 15.0,
        'stringsMax': 4,
        'specs': 'Entrée PV max 150 V • Sortie 35 A',
        'prix': '—'
      },
      {
        'categorie': 'Régulateurs',
        'nom': 'MPPT 150/60',
        'marque': 'Générique',
        'vMpptMax': 150.0,
        'courant': 60.0,
        'tensionMin': 15.0,
        'stringsMax': 6,
        'specs': 'Entrée PV max 150 V • Sortie 60 A',
        'prix': '—'
      },
      {
        'categorie': 'Régulateurs',
        'nom': 'MPPT 150/100',
        'marque': 'Générique',
        'vMpptMax': 150.0,
        'courant': 100.0,
        'tensionMin': 15.0,
        'stringsMax': 8,
        'specs': 'Entrée PV max 150 V • Sortie 100 A',
        'prix': '—'
      },
      {
        'categorie': 'Régulateurs',
        'nom': 'MPPT 250/60',
        'marque': 'Générique',
        'vMpptMax': 250.0,
        'courant': 60.0,
        'tensionMin': 15.0,
        'stringsMax': 6,
        'specs': 'Entrée PV max 250 V • Sortie 60 A',
        'prix': '—'
      },
      {
        'categorie': 'Régulateurs',
        'nom': 'MPPT 250/100',
        'marque': 'Générique',
        'vMpptMax': 250.0,
        'courant': 100.0,
        'tensionMin': 15.0,
        'stringsMax': 10,
        'specs': 'Entrée PV max 250 V • Sortie 100 A',
        'prix': '—'
      },
    ];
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

  // --- DIALOGUE POUR AJOUTER UN ÉQUIPEMENT PERSONNALISÉ ---
  void _ouvrirDialogueAjout() {
    String categorie = 'Panneaux solaires';
    final nomController = TextEditingController();
    final marqueController = TextEditingController();
    final param1Controller = TextEditingController();
    final param2Controller = TextEditingController();
    final param3Controller = TextEditingController();
    // ✅ NOUVEAUX CONTRÔLEURS POUR LE TFE
    final iscController = TextEditingController();
    final impController = TextEditingController();
    final surfaceController = TextEditingController();

    final coefVocController = TextEditingController(text: '-0.28');
    final coefVmpController = TextEditingController(text: '-0.37');
    final coefPmaxController = TextEditingController(text: '-0.35');
    final prixController = TextEditingController(text: '0');

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            String label1 = 'Voc (V)';
            String label2 = 'Vmp (V)';
            String label3 = 'Puissance (Wc)';

            if (categorie == 'Batteries') {
              label1 = 'Tension nominale (V)';
              label2 = 'Capacité (Ah)';
              label3 = 'Énergie (kWh) - optionnel';
            } else if (categorie == 'Onduleurs') {
              label1 = 'Tension DC (V)';
              label2 = 'Puissance continue (W)';
              label3 = 'Rendement (ex: 0.88)';
            } else if (categorie == 'Régulateurs') {
              label1 = 'Tension PV max (V)';
              label2 = 'Courant sortie (A)';
              label3 = 'Tension bus (V)';
            }

            return AlertDialog(
              title: const Text('Ajouter un équipement personnalisé'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: categorie,
                      decoration: const InputDecoration(
                          labelText: 'Catégorie', border: OutlineInputBorder()),
                      items: [
                        'Panneaux solaires',
                        'Batteries',
                        'Onduleurs',
                        'Régulateurs',
                        'Accessoires'
                      ]
                          .map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (val) =>
                          setStateDialog(() => categorie = val!),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                        controller: nomController,
                        decoration: const InputDecoration(
                            labelText: 'Nom de l\'équipement',
                            border: OutlineInputBorder())),
                    const SizedBox(height: 10),
                    TextField(
                        controller: marqueController,
                        decoration: const InputDecoration(
                            labelText: 'Marque', border: OutlineInputBorder())),
                    const SizedBox(height: 10),
                    TextField(
                        controller: param1Controller,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText: label1,
                            border: const OutlineInputBorder())),
                    const SizedBox(height: 10),
                    TextField(
                        controller: param2Controller,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText: label2,
                            border: const OutlineInputBorder())),
                    const SizedBox(height: 10),
                    TextField(
                        controller: param3Controller,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText: label3,
                            border: const OutlineInputBorder())),
                    if (categorie == 'Panneaux solaires') ...[
                      const SizedBox(height: 10),
                      TextField(
                          controller: iscController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Isc - Courant de court-circuit (A)',
                              border: OutlineInputBorder())),
                      const SizedBox(height: 10),
                      TextField(
                          controller: impController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Imp - Courant max (A)',
                              border: OutlineInputBorder())),
                      const SizedBox(height: 10),
                      TextField(
                          controller: surfaceController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Surface unitaire (m²)',
                              border: OutlineInputBorder())),
                      const SizedBox(height: 10),
                      TextField(
                          controller: coefPmaxController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Coeff. Temp Pmax (%/°C)',
                              border: OutlineInputBorder())),
                      const SizedBox(height: 10),
                      TextField(
                          controller: coefVocController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Coeff. Temp Voc (%/°C)',
                              border: OutlineInputBorder())),
                      const SizedBox(height: 10),
                      TextField(
                          controller: coefVmpController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Coeff. Temp Vmp (%/°C)',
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
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00C853)),
                  onPressed: () {
                    if (nomController.text.isEmpty) return;

                    Map<String, dynamic> nouvelEquipement = {
                      'categorie': categorie,
                      'nom': nomController.text,
                      'marque': marqueController.text.isEmpty
                          ? '—'
                          : marqueController.text,
                      'prix': prixController.text,
                    };

                    if (categorie == 'Panneaux solaires') {
                      nouvelEquipement['puissance'] =
                          double.tryParse(param3Controller.text) ?? 0.0;
                      nouvelEquipement['voc'] =
                          double.tryParse(param1Controller.text) ?? 0.0;
                      nouvelEquipement['vmp'] =
                          double.tryParse(param2Controller.text) ?? 0.0;

                      // ✅ ON PREND LES VRAIES VALEURS SAISIES
                      nouvelEquipement['isc'] =
                          double.tryParse(iscController.text) ?? 0.0;
                      nouvelEquipement['imp'] =
                          double.tryParse(impController.text) ?? 0.0;
                      nouvelEquipement['surface'] =
                          double.tryParse(surfaceController.text) ?? 1.95;

                      nouvelEquipement['longueur'] = 1.956;
                      nouvelEquipement['noct'] = 45.0;
                      nouvelEquipement['coefTempPmax'] =
                          double.tryParse(coefPmaxController.text) ?? -0.35;
                      nouvelEquipement['coefTempVoc'] =
                          double.tryParse(coefVocController.text) ?? -0.28;
                      nouvelEquipement['coefTempVmp'] =
                          double.tryParse(coefVmpController.text) ?? -0.37;
                      nouvelEquipement['specs'] =
                          'Voc ${nouvelEquipement['voc']} V • Vmp ${nouvelEquipement['vmp']} V • ${nouvelEquipement['puissance']} Wc';
                    } else if (categorie == 'Batteries') {
                      nouvelEquipement['tension'] =
                          double.tryParse(param1Controller.text) ?? 12.0;
                      nouvelEquipement['capacite'] =
                          double.tryParse(param2Controller.text) ?? 100.0;
                      nouvelEquipement['specs'] =
                          '${nouvelEquipement['tension']} V • ${nouvelEquipement['capacite']} Ah';
                    } else if (categorie == 'Onduleurs') {
                      nouvelEquipement['tension'] =
                          double.tryParse(param1Controller.text) ?? 48.0;
                      nouvelEquipement['puissance'] =
                          double.tryParse(param2Controller.text) ?? 3000.0;
                      nouvelEquipement['rendement'] =
                          double.tryParse(param3Controller.text) ?? 0.88;
                      nouvelEquipement['courantChargeur'] = 30.0;
                      nouvelEquipement['specs'] =
                          'Entrée ${nouvelEquipement['tension']} V • Sortie ${nouvelEquipement['puissance']} W';
                    } else if (categorie == 'Régulateurs') {
                      nouvelEquipement['vMpptMax'] =
                          double.tryParse(param1Controller.text) ?? 150.0;
                      nouvelEquipement['courant'] =
                          double.tryParse(param2Controller.text) ?? 60.0;
                      nouvelEquipement['tensionMin'] = 15.0;
                      nouvelEquipement['stringsMax'] = 4;
                      nouvelEquipement['specs'] =
                          'Entrée max ${nouvelEquipement['vMpptMax']} V • Sortie ${nouvelEquipement['courant']} A';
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

  // --- ✅ DIALOGUE POUR MODIFIER UN ÉQUIPEMENT EXISTANT ---
  void _ouvrirDialogueModification(Map<String, dynamic> equipement) {
    String categorie = equipement['categorie'] ?? 'Panneaux solaires';
    final nomController =
        TextEditingController(text: equipement['nom']?.toString() ?? '');
    final marqueController =
        TextEditingController(text: equipement['marque']?.toString() ?? '');
    final prixController =
        TextEditingController(text: equipement['prix']?.toString() ?? '0');

    String val1 = '', val2 = '', val3 = '';
    if (categorie == 'Panneaux solaires') {
      val1 = (equipement['voc'] ?? '').toString();
      val2 = (equipement['vmp'] ?? '').toString();
      val3 = (equipement['puissance'] ?? '').toString();
    } else if (categorie == 'Batteries') {
      val1 = (equipement['tension'] ?? '').toString();
      val2 = (equipement['capacite'] ?? '').toString();
      val3 = '';
    } else if (categorie == 'Onduleurs') {
      val1 = (equipement['tension'] ?? '').toString();
      val2 = (equipement['puissance'] ?? '').toString();
      val3 = (equipement['rendement'] ?? '').toString();
    } else if (categorie == 'Régulateurs') {
      val1 = (equipement['vMpptMax'] ?? '').toString();
      val2 = (equipement['courant'] ?? '').toString();
      val3 = '';
    }
    final param1Controller = TextEditingController(text: val1);
    final param2Controller = TextEditingController(text: val2);
    final param3Controller = TextEditingController(text: val3);

    // ✅ CONTRÔLEURS DE MODIFICATION POUR LES NOUVEAUX CHAMPS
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

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            String label1 = 'Voc (V)';
            String label2 = 'Vmp (V)';
            String label3 = 'Puissance (Wc)';

            if (categorie == 'Batteries') {
              label1 = 'Tension nominale (V)';
              label2 = 'Capacité (Ah)';
              label3 = 'Énergie (kWh) - optionnel';
            } else if (categorie == 'Onduleurs') {
              label1 = 'Tension DC (V)';
              label2 = 'Puissance continue (W)';
              label3 = 'Rendement (ex: 0.88)';
            } else if (categorie == 'Régulateurs') {
              label1 = 'Tension PV max (V)';
              label2 = 'Courant sortie (A)';
              label3 = 'Tension bus (V)';
            }

            return AlertDialog(
              title: const Text('Modifier un équipement'),
              content: SingleChildScrollView(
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
                    TextField(
                        controller: nomController,
                        decoration: const InputDecoration(
                            labelText: 'Nom de l\'équipement',
                            border: OutlineInputBorder())),
                    const SizedBox(height: 10),
                    TextField(
                        controller: marqueController,
                        decoration: const InputDecoration(
                            labelText: 'Marque', border: OutlineInputBorder())),
                    const SizedBox(height: 10),
                    TextField(
                        controller: param1Controller,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText: label1,
                            border: const OutlineInputBorder())),
                    const SizedBox(height: 10),
                    TextField(
                        controller: param2Controller,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText: label2,
                            border: const OutlineInputBorder())),
                    const SizedBox(height: 10),
                    TextField(
                        controller: param3Controller,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText: label3,
                            border: const OutlineInputBorder())),
                    if (categorie == 'Panneaux solaires') ...[
                      const SizedBox(height: 10),
                      TextField(
                          controller: iscController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Isc - Courant de court-circuit (A)',
                              border: OutlineInputBorder())),
                      const SizedBox(height: 10),
                      TextField(
                          controller: impController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Imp - Courant max (A)',
                              border: OutlineInputBorder())),
                      const SizedBox(height: 10),
                      TextField(
                          controller: surfaceController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Surface unitaire (m²)',
                              border: OutlineInputBorder())),
                      const SizedBox(height: 10),
                      TextField(
                          controller: coefPmaxController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Coeff. Temp Pmax (%/°C)',
                              border: OutlineInputBorder())),
                      const SizedBox(height: 10),
                      TextField(
                          controller: coefVocController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Coeff. Temp Voc (%/°C)',
                              border: OutlineInputBorder())),
                      const SizedBox(height: 10),
                      TextField(
                          controller: coefVmpController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Coeff. Temp Vmp (%/°C)',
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
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00C853)),
                  onPressed: () {
                    if (nomController.text.isEmpty) return;

                    Map<String, dynamic> equipementModifie = {
                      'categorie': categorie,
                      'nom': nomController.text,
                      'marque': marqueController.text.isEmpty
                          ? '—'
                          : marqueController.text,
                      'prix': prixController.text,
                    };

                    if (categorie == 'Panneaux solaires') {
                      equipementModifie['puissance'] =
                          double.tryParse(param3Controller.text) ?? 0.0;
                      equipementModifie['voc'] =
                          double.tryParse(param1Controller.text) ?? 0.0;
                      equipementModifie['vmp'] =
                          double.tryParse(param2Controller.text) ?? 0.0;

                      // ✅ VALEURS SAISIES
                      equipementModifie['isc'] =
                          double.tryParse(iscController.text) ?? 0.0;
                      equipementModifie['imp'] =
                          double.tryParse(impController.text) ?? 0.0;
                      equipementModifie['surface'] =
                          double.tryParse(surfaceController.text) ?? 1.95;

                      equipementModifie['longueur'] =
                          equipement['longueur'] ?? 1.72;
                      equipementModifie['noct'] = equipement['noct'] ?? 45.0;
                      equipementModifie['coefTempPmax'] =
                          double.tryParse(coefPmaxController.text) ?? -0.35;
                      equipementModifie['coefTempVoc'] =
                          double.tryParse(coefVocController.text) ?? -0.28;
                      equipementModifie['coefTempVmp'] =
                          double.tryParse(coefVmpController.text) ?? -0.37;
                      equipementModifie['specs'] =
                          'Voc ${equipementModifie['voc']} V • Vmp ${equipementModifie['vmp']} V • ${equipementModifie['puissance']} Wc';
                    } else if (categorie == 'Batteries') {
                      equipementModifie['tension'] =
                          double.tryParse(param1Controller.text) ?? 12.0;
                      equipementModifie['capacite'] =
                          double.tryParse(param2Controller.text) ?? 100.0;
                      equipementModifie['specs'] =
                          '${equipementModifie['tension']} V • ${equipementModifie['capacite']} Ah';
                    } else if (categorie == 'Onduleurs') {
                      equipementModifie['tension'] =
                          double.tryParse(param1Controller.text) ?? 48.0;
                      equipementModifie['puissance'] =
                          double.tryParse(param2Controller.text) ?? 3000.0;
                      equipementModifie['rendement'] =
                          double.tryParse(param3Controller.text) ?? 0.88;
                      equipementModifie['courantChargeur'] =
                          equipement['courantChargeur'] ?? 30.0;
                      equipementModifie['specs'] =
                          'Entrée ${equipementModifie['tension']} V • Sortie ${equipementModifie['puissance']} W';
                    } else if (categorie == 'Régulateurs') {
                      equipementModifie['vMpptMax'] =
                          double.tryParse(param1Controller.text) ?? 150.0;
                      equipementModifie['courant'] =
                          double.tryParse(param2Controller.text) ?? 60.0;
                      equipementModifie['tensionMin'] =
                          equipement['tensionMin'] ?? 15.0;
                      equipementModifie['stringsMax'] =
                          equipement['stringsMax'] ?? 4;
                      equipementModifie['specs'] =
                          'Entrée max ${equipementModifie['vMpptMax']} V • Sortie ${equipementModifie['courant']} A';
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

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F6F8),
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.shopping_cart, size: 40, color: Color(0xFF1E3A5F)),
                  SizedBox(width: 15),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Catalogue des équipements',
                          style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E3A5F))),
                      Text('Consultez, modifiez et ajoutez vos équipements.',
                          style: TextStyle(
                              fontSize: 14,
                              color: Colors.black54,
                              fontStyle: FontStyle.italic)),
                    ],
                  ),
                ],
              ),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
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
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red),
                              onPressed: () {
                                _reinitialiserCatalogueBase();
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content:
                                            Text('Catalogue réinitialisé !')));
                              },
                              child: const Text('Réinitialiser',
                                  style: TextStyle(color: Colors.white)),
                            ),
                          ],
                        ),
                      );
                    },
                    icon: const Icon(Icons.refresh, color: Colors.red),
                    label: const Text('Réinitialiser',
                        style: TextStyle(color: Colors.red)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 18),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(width: 15),
                  ElevatedButton.icon(
                    onPressed: _ouvrirDialogueAjout,
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter un équipement'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00C853),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 18),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 25),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  onChanged: (val) => setState(() => _recherche = val),
                  decoration: InputDecoration(
                    hintText: 'Rechercher un équipement ou une marque...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 1,
                child: DropdownButtonFormField<String>(
                  value: _categorieFiltre,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none),
                  ),
                  items: _categories
                      .map((cat) =>
                          DropdownMenuItem(value: cat, child: Text(cat)))
                      .toList(),
                  onChanged: (val) =>
                      setState(() => _categorieFiltre = val ?? 'Toutes'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),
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
                    : SingleChildScrollView(
                        scrollDirection: Axis.vertical,
                        child: SizedBox(
                          width: double.infinity,
                          child: DataTable(
                            horizontalMargin: 20,
                            columnSpacing: 30,
                            headingRowColor: WidgetStateProperty.all(
                                const Color(0xFF2C3E50)),
                            headingTextStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14),
                            columns: const [
                              DataColumn(label: Text('Catégorie')),
                              DataColumn(label: Text('Équipement')),
                              DataColumn(label: Text('Marque')),
                              DataColumn(label: Text('Caractéristiques')),
                              DataColumn(label: Text('Prix')),
                              DataColumn(label: Text('Action')),
                            ],
                            rows: List<DataRow>.generate(
                              _catalogueFiltre.length,
                              (index) {
                                final item = _catalogueFiltre[index];
                                final originalIndex = _catalogue.indexOf(item);
                                return DataRow(
                                  color:
                                      WidgetStateProperty.resolveWith<Color?>(
                                          (states) => index % 2 == 0
                                              ? Colors.white
                                              : const Color(0xFFF8F9FA)),
                                  cells: [
                                    DataCell(
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                            color: const Color(0xFF00C853)
                                                .withValues(alpha: 0.1),
                                            borderRadius:
                                                BorderRadius.circular(4)),
                                        child: Text(item['categorie'],
                                            style: const TextStyle(
                                                color: Color(0xFF00C853),
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600)),
                                      ),
                                    ),
                                    DataCell(Text(item['nom'],
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w500))),
                                    DataCell(Text(item['marque'])),
                                    DataCell(SizedBox(
                                        width: 320,
                                        child: Text(item['specs'],
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 13,
                                                color: Colors.black87)))),
                                    DataCell(Text(item['prix'])),
                                    DataCell(Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.edit,
                                              color: Colors.blue),
                                          tooltip: 'Modifier',
                                          onPressed: () =>
                                              _ouvrirDialogueModification(
                                                  Map<String, dynamic>.from(
                                                      item)),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete,
                                              color: Colors.red),
                                          tooltip: 'Supprimer',
                                          onPressed: () {
                                            setState(() {
                                              _catalogue
                                                  .removeAt(originalIndex);
                                              _box.put('catalogue', _catalogue);
                                            });
                                          },
                                        ),
                                      ],
                                    )),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
