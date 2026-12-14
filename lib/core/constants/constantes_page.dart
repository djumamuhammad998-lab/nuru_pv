import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

class ConstantesPage extends StatefulWidget {
  const ConstantesPage({super.key});

  @override
  State<ConstantesPage> createState() => _ConstantesPageState();
}

class _ConstantesPageState extends State<ConstantesPage> {
  late Box _box;
  List<dynamic> _constantes = [];

  @override
  void initState() {
    super.initState();
    _box = Hive.box('nuru_db_v2');
    _chargerConstantes();
  }

  void _chargerConstantes() {
    final data = _box.get('constantes', defaultValue: []);
    if (data.isEmpty) {
      _initialiserConstantes();
    } else {
      setState(() => _constantes = data);
    }
  }

  void _initialiserConstantes() {
    final demoData = [
      // --- A. FACTEURS GÉNÉRAUX ---
      // lib/features/constantes/constantes_page.dart (Extrait de la méthode _initialiserConstantes)

    
      // ... (A. Facteurs généraux) ...

      // --- B. TECHNOLOGIES BATTERIE ---
      // ... (LiFePO4, AGM/Gel, OPzS/OPzV existants) ...

      // ✅ NOUVELLES TECHNOLOGIES
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'NMC — DoD',
        'valeur': 0.80,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'NMC — η',
        'valeur': 0.95,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'NMC — k_T',
        'valeur': 1.00,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'NMC — C-rate charge',
        'valeur': 0.50,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'NMC — V charge max',
        'valeur': 16.8,
        'unite': 'V',
        'source': '4.2V/cellule'
      },

      {
        'categorie': 'B. Technologies batterie',
        'nom': 'NCA — DoD',
        'valeur': 0.80,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'NCA — η',
        'valeur': 0.95,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'NCA — k_T',
        'valeur': 1.00,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'NCA — C-rate charge',
        'valeur': 0.50,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'NCA — V charge max',
        'valeur': 16.8,
        'unite': 'V',
        'source': '4.2V/cellule'
      },

      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LTO — DoD',
        'valeur': 0.90,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LTO — η',
        'valeur': 0.98,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LTO — k_T',
        'valeur': 1.00,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LTO — C-rate charge',
        'valeur': 1.00,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LTO — V charge max',
        'valeur': 11.6,
        'unite': 'V',
        'source': '2.9V/cellule'
      },

      {
        'categorie': 'B. Technologies batterie',
        'nom': 'NiCd — DoD',
        'valeur': 0.80,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'NiCd — η',
        'valeur': 0.80,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'NiCd — k_T',
        'valeur': 0.90,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'NiCd — C-rate charge',
        'valeur': 0.20,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'NiCd — V charge max',
        'valeur': 14.5,
        'unite': 'V',
        'source': 'Guide §6'
      },

      // ... (le reste de vos constantes : C. Jours d'autonomie, D. Sections de câbles) ...
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Résistivité du cuivre',
        'valeur': 0.021,
        'unite': 'Ω·mm²/m',
        'source': 'Cuivre à 70 °C'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'cosφ des charges (S onduleur)',
        'valeur': 0.80,
        'unite': '-',
        'source': 'Guide §8.2'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'cosφ pour courant AC',
        'valeur': 0.90,
        'unite': '-',
        'source': 'Guide, exemple B'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Tension AC monophasée',
        'valeur': 230.0,
        'unite': 'V',
        'source': 'Réseau 230 V / 50 Hz'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Facteur minimal de froid sur Voc',
        'valeur': 1.05,
        'unite': '-',
        'source': 'Guide §7.2'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Irradiance de référence',
        'valeur': 1000.0,
        'unite': 'W/m²',
        'source': 'Guide §7.2'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Hauteur du soleil critique',
        'valeur': 28.0,
        'unite': '°',
        'source': 'Guide §10.2'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Marge sur puissance onduleur',
        'valeur': 1.25,
        'unite': '-',
        'source': 'Guide §8.2'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Marge fusible / disjoncteur',
        'valeur': 1.25,
        'unite': '-',
        'source': 'Guide §6.6'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Marge courant sortie MPPT',
        'valeur': 1.10,
        'unite': '-',
        'source': 'Guide §7.2'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Marge sur Isc (string)',
        'valeur': 1.25,
        'unite': '-',
        'source': 'IEC 62548'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'V batterie mini / V nominale',
        'valeur': 0.875,
        'unite': '-',
        'source': 'Guide §8.2'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Marge V batterie max / V MPPT',
        'valeur': 10.0,
        'unite': 'V',
        'source': 'Guide §7.2'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Chute de tension max string PV',
        'valeur': 1.5,
        'unite': '%',
        'source': 'Guide §9.1'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Chute de tension max batterie',
        'valeur': 1.5,
        'unite': '%',
        'source': 'Guide §9.1'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Chute de tension max AC',
        'valeur': 2.0,
        'unite': '%',
        'source': 'Guide §9.1'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Section minimale strings PV',
        'valeur': 4.0,
        'unite': 'mm²',
        'source': 'Guide §9.1'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Coef. surface toiture / modules',
        'valeur': 1.20,
        'unite': '-',
        'source': 'Guide §5.1'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Marge groupe électrogène',
        'valeur': 1.25,
        'unite': '-',
        'source': 'Guide §11.1'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Diviseur démarrage moteur',
        'valeur': 2.50,
        'unite': '-',
        'source': 'P_gen ≥ P_surge / 2,5'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Charge minimale conseillée groupe',
        'valeur': 30.0,
        'unite': '%',
        'source': 'Guide §11.1'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Tension bus : PV ≤ → 12 V',
        'valeur': 800.0,
        'unite': 'Wc',
        'source': 'Règle choix bus'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Tension bus : PV ≤ → 24 V',
        'valeur': 2000.0,
        'unite': 'Wc',
        'source': 'Règle choix bus'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Tension bus : onduleur ≤ → 12 V',
        'valeur': 1000.0,
        'unite': 'W',
        'source': 'Guide §6.2'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Tension bus : onduleur ≤ → 24 V',
        'valeur': 3000.0,
        'unite': 'W',
        'source': 'Guide §6.2'
      },
      {
        'categorie': 'A. Facteurs généraux',
        'nom': 'Seuil alerte haute tension',
        'valeur': 10000.0,
        'unite': 'W',
        'source': 'Guide §6.2'
      },

      // --- B. TECHNOLOGIES BATTERIE ---
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LiFePO4 — DoD',
        'valeur': 0.80,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LiFePO4 — η',
        'valeur': 0.95,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LiFePO4 — k_T',
        'valeur': 1.00,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LiFePO4 — Ratio C/I_chg',
        'valeur': 2.0,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LiFePO4 — C-rate charge',
        'valeur': 0.50,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LiFePO4 — C-rate décharge',
        'valeur': 1.00,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LiFePO4 — V charge max',
        'valeur': 14.6,
        'unite': 'V',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LiFePO4 — Cycles',
        'valeur': 4000.0,
        'unite': 'cycles',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LiFePO4 — Prix bas',
        'valeur': 250.0,
        'unite': '\$/kWh',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LiFePO4 — Prix haut',
        'valeur': 500.0,
        'unite': '\$/kWh',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LiFePO4 — Durée de vie',
        'valeur': 12.0,
        'unite': 'ans',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'LiFePO4 — PR par défaut',
        'valeur': 0.65,
        'unite': '-',
        'source': 'Guide §6'
      },

      {
        'categorie': 'B. Technologies batterie',
        'nom': 'AGM / Gel — DoD',
        'valeur': 0.50,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'AGM / Gel — η',
        'valeur': 0.85,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'AGM / Gel — k_T',
        'valeur': 0.95,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'AGM / Gel — Ratio C/I_chg',
        'valeur': 5.0,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'AGM / Gel — C-rate charge',
        'valeur': 0.20,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'AGM / Gel — C-rate décharge',
        'valeur': 0.20,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'AGM / Gel — V charge max',
        'valeur': 14.4,
        'unite': 'V',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'AGM / Gel — Cycles',
        'valeur': 600.0,
        'unite': 'cycles',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'AGM / Gel — Prix bas',
        'valeur': 150.0,
        'unite': '\$/kWh',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'AGM / Gel — Prix haut',
        'valeur': 250.0,
        'unite': '\$/kWh',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'AGM / Gel — Durée de vie',
        'valeur': 4.0,
        'unite': 'ans',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'AGM / Gel — PR par défaut',
        'valeur': 0.60,
        'unite': '-',
        'source': 'Guide §6'
      },

      {
        'categorie': 'B. Technologies batterie',
        'nom': 'OPzS / OPzV — DoD',
        'valeur': 0.50,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'OPzS / OPzV — η',
        'valeur': 0.85,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'OPzS / OPzV — k_T',
        'valeur': 0.95,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'OPzS / OPzV — Ratio C/I_chg',
        'valeur': 5.0,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'OPzS / OPzV — C-rate charge',
        'valeur': 0.20,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'OPzS / OPzV — C-rate décharge',
        'valeur': 0.20,
        'unite': '-',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'OPzS / OPzV — V charge max',
        'valeur': 15.0,
        'unite': 'V',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'OPzS / OPzV — Cycles',
        'valeur': 1500.0,
        'unite': 'cycles',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'OPzS / OPzV — Prix bas',
        'valeur': 200.0,
        'unite': '\$/kWh',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'OPzS / OPzV — Prix haut',
        'valeur': 350.0,
        'unite': '\$/kWh',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'OPzS / OPzV — Durée de vie',
        'valeur': 10.0,
        'unite': 'ans',
        'source': 'Guide §6'
      },
      {
        'categorie': 'B. Technologies batterie',
        'nom': 'OPzS / OPzV — PR par défaut',
        'valeur': 0.60,
        'unite': '-',
        'source': 'Guide §6'
      },

      // --- C. JOURS D'AUTONOMIE ---
      {
        'categorie': "C. Jours d'autonomie",
        'nom': 'LiFePO4 — Autonome',
        'valeur': 1.00,
        'unite': 'j',
        'source': 'Guide §6.3'
      },
      {
        'categorie': "C. Jours d'autonomie",
        'nom': 'LiFePO4 — Autonome critique',
        'valeur': 2.50,
        'unite': 'j',
        'source': 'Guide §6.3'
      },
      {
        'categorie': "C. Jours d'autonomie",
        'nom': 'LiFePO4 — Hybride',
        'valeur': 0.75,
        'unite': 'j',
        'source': 'Guide §6.3'
      },
      {
        'categorie': "C. Jours d'autonomie",
        'nom': 'LiFePO4 — Hybride critique',
        'valeur': 1.50,
        'unite': 'j',
        'source': 'Guide §6.3'
      },
      {
        'categorie': "C. Jours d'autonomie",
        'nom': 'AGM / Gel — Autonome',
        'valeur': 2.00,
        'unite': 'j',
        'source': 'Guide §6.3'
      },
      {
        'categorie': "C. Jours d'autonomie",
        'nom': 'AGM / Gel — Autonome critique',
        'valeur': 3.00,
        'unite': 'j',
        'source': 'Guide §6.3'
      },
      {
        'categorie': "C. Jours d'autonomie",
        'nom': 'AGM / Gel — Hybride',
        'valeur': 1.00,
        'unite': 'j',
        'source': 'Guide §6.3'
      },
      {
        'categorie': "C. Jours d'autonomie",
        'nom': 'AGM / Gel — Hybride critique',
        'valeur': 2.00,
        'unite': 'j',
        'source': 'Guide §6.3'
      },
      {
        'categorie': "C. Jours d'autonomie",
        'nom': 'OPzS / OPzV — Autonome',
        'valeur': 2.00,
        'unite': 'j',
        'source': 'Guide §6.3'
      },
      {
        'categorie': "C. Jours d'autonomie",
        'nom': 'OPzS / OPzV — Autonome critique',
        'valeur': 3.00,
        'unite': 'j',
        'source': 'Guide §6.3'
      },
      {
        'categorie': "C. Jours d'autonomie",
        'nom': 'OPzS / OPzV — Hybride',
        'valeur': 1.00,
        'unite': 'j',
        'source': 'Guide §6.3'
      },
      {
        'categorie': "C. Jours d'autonomie",
        'nom': 'OPzS / OPzV — Hybride critique',
        'valeur': 2.00,
        'unite': 'j',
        'source': 'Guide §6.3'
      },

      // --- D. SECTIONS DE CÂBLES ET CALIBRES ---
      {
        'categorie': 'D. Sections de câbles',
        'nom': 'Section 2.5 mm² — Courant admissible',
        'valeur': 20.0,
        'unite': 'A',
        'source': 'Guide §9.1'
      },
      {
        'categorie': 'D. Sections de câbles',
        'nom': 'Section 4 mm² — Courant admissible',
        'valeur': 30.0,
        'unite': 'A',
        'source': 'Guide §9.1'
      },
      {
        'categorie': 'D. Sections de câbles',
        'nom': 'Section 6 mm² — Courant admissible',
        'valeur': 40.0,
        'unite': 'A',
        'source': 'Guide §9.1'
      },
      {
        'categorie': 'D. Sections de câbles',
        'nom': 'Section 10 mm² — Courant admissible',
        'valeur': 55.0,
        'unite': 'A',
        'source': 'Guide §9.1'
      },
      {
        'categorie': 'D. Sections de câbles',
        'nom': 'Section 16 mm² — Courant admissible',
        'valeur': 75.0,
        'unite': 'A',
        'source': 'Guide §9.1'
      },
      {
        'categorie': 'D. Sections de câbles',
        'nom': 'Section 25 mm² — Courant admissible',
        'valeur': 100.0,
        'unite': 'A',
        'source': 'Guide §9.1'
      },
      {
        'categorie': 'D. Sections de câbles',
        'nom': 'Section 35 mm² — Courant admissible',
        'valeur': 125.0,
        'unite': 'A',
        'source': 'Guide §9.1'
      },
      {
        'categorie': 'D. Sections de câbles',
        'nom': 'Section 50 mm² — Courant admissible',
        'valeur': 150.0,
        'unite': 'A',
        'source': 'Guide §9.1'
      },
    ];
    _box.put('constantes', demoData);
    setState(() => _constantes = demoData);
  }

  // ==================== LISTE DES CATÉGORIES (pour le filtre) ====================

  List<String> get _categories {
    return _constantes.map((e) => e['categorie'] as String).toSet().toList();
  }

  // ==================== FILTRE ====================

  String _categorieFiltre = 'Toutes';

  List<dynamic> get _constantesFiltrees {
    if (_categorieFiltre == 'Toutes') return _constantes;
    return _constantes
        .where((e) => e['categorie'] == _categorieFiltre)
        .toList();
  }

  // ==================== MODIFICATION ====================

  void _ouvrirDialogueModification(int originalIndex) {
    final item = _constantes[originalIndex];
    final valController =
        TextEditingController(text: item['valeur'].toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Modifier "${item['nom']}"'),
          content: TextField(
            controller: valController,
            keyboardType: const TextInputType.numberWithOptions(
                decimal: true, signed: true),
            decoration: InputDecoration(
              labelText: 'Nouvelle valeur',
              suffixText: item['unite'],
              border: const OutlineInputBorder(),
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
                final newVal = double.tryParse(valController.text);
                if (newVal == null) return;

                setState(() {
                  final newList = List<Map<String, dynamic>>.from(
                      _constantes.map((e) => Map<String, dynamic>.from(e)));
                  newList[originalIndex]['valeur'] = newVal;
                  _constantes = newList;
                  _box.put('constantes', newList);
                });

                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Constante modifiée et sauvegardée !'),
                      backgroundColor: Color(0xFF00C853)),
                );
              },
              child: const Text('Enregistrer'),
            ),
          ],
        );
      },
    );
  }

  // ==================== UI ====================

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0), // ✅ Réduit pour mobile
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ✅ En-tête adaptatif
          Row(
            children: const [
              Icon(Icons.tune, size: 32, color: Color(0xFF1E3A5F)),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Constantes et Coefficients',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E3A5F))),
                    Text('Valeurs de référence — modifiables et sauvegardées',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                            fontStyle: FontStyle.italic)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ✅ Filtre par catégorie adaptatif
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.black12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _categorieFiltre,
                isExpanded: true,
                items: ['Toutes', ..._categories]
                    .map(
                        (cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                    .toList(),
                onChanged: (val) =>
                    setState(() => _categorieFiltre = val ?? 'Toutes'),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ✅ Tableau avec défilement horizontal
          Expanded(
            child: Card(
              elevation: 4,
              shadowColor: Colors.black12,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _constantesFiltrees.isEmpty
                    ? const Center(child: Text('Aucune constante.'))
                    : SingleChildScrollView(
                        scrollDirection: Axis.vertical,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            horizontalMargin: 10,
                            columnSpacing: 20,
                            headingRowColor: WidgetStateProperty.all(
                                const Color(0xFF2C3E50)),
                            headingTextStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13),
                            columns: const [
                              DataColumn(label: Text('Catégorie')),
                              DataColumn(label: Text('Paramètre')),
                              DataColumn(label: Text('Valeur')),
                              DataColumn(label: Text('Unité')),
                              DataColumn(label: Text('Source')),
                              DataColumn(label: Text('Action')),
                            ],
                            rows: List<DataRow>.generate(
                              _constantesFiltrees.length,
                              (index) {
                                final item = _constantesFiltrees[index];
                                final originalIndex = _constantes.indexOf(item);
                                return DataRow(
                                  color:
                                      WidgetStateProperty.resolveWith<Color?>(
                                          (states) => index % 2 == 0
                                              ? Colors.white
                                              : const Color(0xFFF8F9FA)),
                                  cells: [
                                    DataCell(Text(item['categorie'],
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.black54))),
                                    DataCell(Text(item['nom'],
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w500))),
                                    DataCell(Text(item['valeur'].toString(),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1E3A5F)))),
                                    DataCell(Text(item['unite'])),
                                    DataCell(SizedBox(
                                        width: 200,
                                        child: Text(item['source'] ?? '',
                                            style: const TextStyle(
                                                fontSize: 11,
                                                fontStyle: FontStyle.italic,
                                                color: Colors.black54)))),
                                    DataCell(IconButton(
                                      icon: const Icon(Icons.edit,
                                          color: Colors.blue),
                                      onPressed: () =>
                                          _ouvrirDialogueModification(
                                              originalIndex),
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
