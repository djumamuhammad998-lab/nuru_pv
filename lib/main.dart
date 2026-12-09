import 'dart:io'; // ✅ Nécessaire pour Platform.isWindows
import 'package:flutter/foundation.dart'; // ✅ Pour kDebugMode
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:desktop_updater/desktop_updater.dart';
import 'json_file_update_recovery_store.dart';

// ✅ Imports pour la licence et le démarrage
import 'features/splash_page.dart';
import 'core/services/license_service.dart';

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

  // ✅ Correction pour l'erreur "Connection closed" de l'API Gemini
  HttpOverrides.global = MyHttpOverrides();

  // Initialisation de Hive
  await Hive.initFlutter();
  final box = await Hive.openBox('nuru_db_v2');

  // Initialisation de la bibliothèque par défaut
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

  // ============================================================
  // ✅ LANCEMENT DE L'APPLICATION AVEC LA PAGE DE DÉMARRAGE
  // ============================================================
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: SplashPage(),
  ));

  // ✅ MISE À JOUR UNIQUEMENT SUR WINDOWS
  if (Platform.isWindows) {
    _verifierMiseAJour();
  }
}

// ============================================================
// LOGIQUE DE MISE À JOUR AUTOMATIQUE (Windows uniquement)
// ============================================================
void _verifierMiseAJour() async {
  try {
    final directory = await getApplicationSupportDirectory();
    final recoveryFile = File('${directory.path}/update_recovery.json');
    final recoveryStore = JsonFileUpdateRecoveryStore(recoveryFile);

    final controller = DesktopUpdaterController(
      appArchiveUrl: Uri.parse(
          "https://github.com/djumamuhammad998-lab/nuru_pv/releases/latest/download/app-archive.json"),
      expectedPackageId: "nuru_pv",
      recoveryStore: recoveryStore,
      trustedReleasePublicKeys: const {
        "release-178a27647b4803c953be568a":
            "CV2b60UlyMXsOPihp83INX/BqIypM6e417zxE3UnwCA=",
      },
    );

    controller.checkForUpdates();
  } catch (e) {
    debugPrint("Erreur lors de la vérification des mises à jour : $e");
  }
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
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        scrollbars: true,
        overscroll: false,
      ),
      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: const Color(0xFF00C853),
        scaffoldBackgroundColor: const Color(0xFFF5F6F8),
        useMaterial3: true,
        scrollbarTheme: const ScrollbarThemeData(
          thumbVisibility: WidgetStatePropertyAll(true),
          trackVisibility: WidgetStatePropertyAll(true),
          thickness: WidgetStatePropertyAll(8.0),
          radius: Radius.circular(4),
        ),
      ),
      home: const MainLayout(),
    );
  }
}

// ============================================================
// LAYOUT PRINCIPAL : SIDEBAR (PC) / DRAWER (MOBILE) + CONTENU
// ============================================================
class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _selectedIndex = 0;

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

  final List<String> _menuTitles = const [
    'Tableau de bord',
    'Mode d\'emploi',
    'Saisie',
    'Charges',
    'Bibliothèque',
    'Résultats',
    'Villes',
    'Catalogue',
    'Constantes',
  ];

  final List<IconData> _menuIcons = const [
    Icons.dashboard,
    Icons.menu_book,
    Icons.edit_document,
    Icons.list_alt,
    Icons.library_books,
    Icons.analytics,
    Icons.location_city,
    Icons.shopping_cart,
    Icons.tune,
  ];

  final PageStorageBucket _bucket = PageStorageBucket();

  @override
  Widget build(BuildContext context) {
    // ✅ LayoutBuilder permet d'adapter l'affichage à la taille de l'écran
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 800;

        // ==========================================
        // AFFICHAGE MOBILE (Android)
        // ==========================================
        if (isMobile) {
          return Scaffold(
            appBar: AppBar(
              backgroundColor: const Color(0xFF1E3A5F),
              title: Text(_menuTitles[_selectedIndex]),
              foregroundColor: Colors.white,
            ),
            drawer: Drawer(
              child: Container(
                color: const Color(0xFF1E3A5F), // Fond bleu foncé pour le menu
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    const DrawerHeader(
                      decoration: BoxDecoration(color: Color(0xFF2C3E50)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Icon(Icons.solar_power,
                              color: Color(0xFF00C853), size: 40),
                          SizedBox(height: 10),
                          Text(
                            'NURU PV',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    ...List.generate(_pages.length, (index) {
                      final isSelected = _selectedIndex == index;
                      return ListTile(
                        leading: Icon(_menuIcons[index],
                            color: isSelected
                                ? const Color(0xFF00C853)
                                : Colors.white60),
                        title: Text(
                          _menuTitles[index],
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.white60,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        tileColor: isSelected
                            ? const Color(0xFF00C853).withOpacity(0.15)
                            : Colors.transparent,
                        onTap: () {
                          setState(() {
                            _selectedIndex = index;
                          });
                          Navigator.pop(context); // Ferme le menu
                        },
                      );
                    }),
                  ],
                ),
              ),
            ),
            // ✅ SafeArea évite que le contenu passe sous la barre d'état ou de navigation
            body: SafeArea(
              child: PageStorage(
                bucket: _bucket,
                child: _pages[_selectedIndex],
              ),
            ),
          );
        }

        // ==========================================
        // AFFICHAGE DESKTOP (Windows)
        // ==========================================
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
                    const Padding(
                      padding:
                          EdgeInsets.symmetric(vertical: 30.0, horizontal: 20),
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
                    Expanded(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Column(
                            children: List.generate(_pages.length, (index) {
                              return _buildSidebarItem(
                                  index, _menuTitles[index], _menuIcons[index]);
                            }),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Text(
                        'Version 1.0.0',
                        style: TextStyle(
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
      },
    );
  }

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
                ? const Color(0xFF00C853).withOpacity(0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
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

// ============================================================
// ✅ CLASSE POUR LA CORRECTION DE CONNEXION HTTPS (GEMINI)
// ============================================================
class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    (context ??= SecurityContext.defaultContext)
        .allowLegacyUnsafeRenegotiation = true;
    return super.createHttpClient(context);
  }
}
