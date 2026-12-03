import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'features/dashboard/dashboard_page.dart';
import 'features/mode_emploi_page.dart';
import 'features/villes/villes_page.dart';
import 'features/charges/charges_page.dart';
import 'features/catalogue/catalogue_page.dart';
import 'features/resultats/resultats_page.dart';
import 'features/saisie/saisie_page.dart';
import 'features/bibliotheque/bibliotheque_page.dart';
import 'core/constants/constantes_page.dart';

// ============================================================
// POINT D'ENTRÉE DE L'APPLICATION
// ============================================================
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisation de Hive pour toutes les plateformes (Web/Desktop/Mobile)
  await Hive.initFlutter();

  final box = await Hive.openBox('nuru_db_v2');

  // Initialisation de la bibliothèque par défaut si la base est vide
  if (box.isEmpty) {
    await box.put('bibliotheque', [
      {
        'nom': 'Ampoule LED 9 W',
        'puissance': 9,
        'demarrage': 1.0,
        'cycle': 1.0,
        'categorie': 'Éclairage'
      },
      {
        'nom': 'Tube LED 18 W',
        'puissance': 18,
        'demarrage': 1.0,
        'cycle': 1.0,
        'categorie': 'Éclairage'
      },
      {
        'nom': 'Téléviseur LED 32 po (55 W)',
        'puissance': 55,
        'demarrage': 1.0,
        'cycle': 1.0,
        'categorie': 'Audiovisuel'
      },
      {
        'nom': 'Téléviseur LED 55 po (100 W)',
        'puissance': 100,
        'demarrage': 1.0,
        'cycle': 1.0,
        'categorie': 'Audiovisuel'
      },
      {
        'nom': 'Décodeur / récepteur TV',
        'puissance': 15,
        'demarrage': 1.0,
        'cycle': 1.0,
        'categorie': 'Audiovisuel'
      },
      {
        'nom': 'Box internet / routeur',
        'puissance': 10,
        'demarrage': 1.0,
        'cycle': 1.0,
        'categorie': 'Communication'
      },
      {
        'nom': 'Charge téléphone',
        'puissance': 10,
        'demarrage': 1.0,
        'cycle': 1.0,
        'categorie': 'Communication'
      },
      {
        'nom': 'Ordinateur portable',
        'puissance': 60,
        'demarrage': 1.0,
        'cycle': 1.0,
        'categorie': 'Bureautique'
      },
      {
        'nom': 'Ordinateur fixe',
        'puissance': 200,
        'demarrage': 1.0,
        'cycle': 1.0,
        'categorie': 'Bureautique'
      },
      {
        'nom': 'Imprimante',
        'puissance': 50,
        'demarrage': 1.5,
        'cycle': 1.0,
        'categorie': 'Bureautique'
      },
      {
        'nom': 'Ventilateur',
        'puissance': 50,
        'demarrage': 1.5,
        'cycle': 1.0,
        'categorie': 'Confort'
      },
      {
        'nom': 'Réfrigérateur 150–250 L',
        'puissance': 100,
        'demarrage': 5.0,
        'cycle': 0.40,
        'categorie': 'Froid'
      },
      {
        'nom': 'Congélateur coffre 200–300 L',
        'puissance': 150,
        'demarrage': 5.0,
        'cycle': 0.35,
        'categorie': 'Froid'
      },
      {
        'nom': 'Frigo vaccins solaire',
        'puissance': 75,
        'demarrage': 3.5,
        'cycle': 0.50,
        'categorie': 'Froid'
      },
      {
        'nom': 'Climatiseur split 1 CV (non-inverter)',
        'puissance': 900,
        'demarrage': 5.0,
        'cycle': 0.60,
        'categorie': 'Confort'
      },
      {
        'nom': 'Climatiseur split 1 CV (inverter)',
        'puissance': 700,
        'demarrage': 1.75,
        'cycle': 0.60,
        'categorie': 'Confort'
      },
    ]);
  }

  runApp(const NuruPvApp());
}

// ============================================================
// APPLICATION PRINCIPALE
// ============================================================
class NuruPvApp extends StatelessWidget {
  const NuruPvApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NURU PV',
      debugShowCheckedModeBanner: false,

      // Comportement de défilement optimisé pour Web/Desktop
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        scrollbars: true,
        overscroll: false,
      ),

      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: const Color(0xFF00C853),
        scaffoldBackgroundColor: const Color(0xFFF5F6F8),
        useMaterial3: true,

        // ✅ CORRIGÉ : WidgetStatePropertyAll n'existe que sur Flutter ≥ 3.22
        //    Utilise MaterialStatePropertyAll pour compatibilité Flutter < 3.22
        //    Si tu es sur Flutter ≥ 3.22, tu peux remplacer par WidgetStatePropertyAll
        scrollbarTheme: const ScrollbarThemeData(
          thumbVisibility: MaterialStatePropertyAll(true),
          trackVisibility: MaterialStatePropertyAll(true),
          thickness: MaterialStatePropertyAll(8.0),
          radius: Radius.circular(4),
        ),
      ),

      home: const MainLayout(),
    );
  }
}

// ============================================================
// LAYOUT PRINCIPAL : SIDEBAR + CONTENU
// ============================================================
class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _selectedIndex = 0;

  // Liste des pages (créées une seule fois)
  final List<Widget> _pages = const [
    DashboardPage(),
    ModeEmploiPage(),
    SaisiePage(),
    ChargesPage(),
    BibliothequePage(),
    ResultatsPage(),
    VillesPage(),
    CataloguePage(),
    ConstantesPage(),
  ];

  // PageStorage : conserve l'état de scroll de chaque page
  final PageStorageBucket _bucket = PageStorageBucket();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // ==========================================
          // SIDEBAR (MENU LATÉRAL)
          // ==========================================
          Container(
            width: 260,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1E3A5F), Color(0xFF2C3E50)],
              ),
            ),
            child: Column(
              children: [
                // Logo / Titre
                const Padding(
                  padding: EdgeInsets.symmetric(
                      vertical: 30.0, horizontal: 20),
                  child: Row(
                    children: [
                      Icon(Icons.solar_power,
                          color: Color(0xFF00C853), size: 36),
                      SizedBox(width: 12),
                      Text(
                        'NURU PV',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.white24, thickness: 1),

                // Items du menu
                Expanded(
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        children: [
                          _buildSidebarItem(
                              0, 'Tableau de bord', Icons.dashboard),
                          _buildSidebarItem(
                              1, 'Mode d\'emploi', Icons.menu_book),
                          _buildSidebarItem(
                              2, 'Saisie', Icons.edit_document),
                          _buildSidebarItem(
                              3, 'Charges', Icons.list_alt),
                          _buildSidebarItem(
                              4, 'Bibliothèque', Icons.library_books),
                          _buildSidebarItem(
                              5, 'Résultats', Icons.analytics),
                          _buildSidebarItem(
                              6, 'Villes', Icons.location_city),
                          _buildSidebarItem(
                              7, 'Catalogue', Icons.shopping_cart),
                          _buildSidebarItem(
                              8, 'Constantes', Icons.tune),
                        ],
                      ),
                    ),
                  ),
                ),

                // Version
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(
                    'Version 1.0.0',
                    style: TextStyle(
                      // ✅ CORRIGÉ : withValues → withOpacity (compatibilité)
                      color: Colors.white.withOpacity(0.4),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ==========================================
          // CONTENU DE LA PAGE
          // ==========================================
          Expanded(
            child: Container(
              color: const Color(0xFFF5F6F8),
              child: PageStorage(
                bucket: _bucket,
                child: _pages[_selectedIndex],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // WIDGET : Item du menu latéral
  // ==========================================
  Widget _buildSidebarItem(int index, String title, IconData icon) {
    final isSelected = _selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          setState(() {
            _selectedIndex = index;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isSelected
                // ✅ CORRIGÉ : withValues → withOpacity
                ? const Color(0xFF00C853).withOpacity(0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  // ✅ CORRIGÉ : withValues → withOpacity
                  ? const Color(0xFF00C853).withOpacity(0.5)
                  : Colors.transparent,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: isSelected ? const Color(0xFF00C853) : Colors.white60,
                size: 22,
              ),
              const SizedBox(width: 16),
              Text(
                title,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.white60,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}