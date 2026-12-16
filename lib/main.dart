import 'dart:io'; // ✅ Nécessaire pour Platform.isWindows
import 'dart:convert'; // ✅ Pour décoder le JSON (Android)
import 'package:flutter/foundation.dart'; // ✅ Pour kDebugMode
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:desktop_updater/desktop_updater.dart';
import 'package:http/http.dart' as http; // ✅ Pour lire le fichier version.json
import 'package:package_info_plus/package_info_plus.dart'; // ✅ Pour lire la version (Android + Windows)
import 'dart:async'; // pour runZonedGuarded
// ✅ Pour installer l'APK
import 'json_file_update_recovery_store.dart';

// ✅ Import du catalogue par défaut
import 'core/constants/catalogue_defaut.dart';

// ✅ Imports pour la licence et le démarrage
import 'features/splash_page.dart';

import 'features/dashboard/dashboard_page.dart';
import 'features/mode_emploi_page.dart';
import 'features/villes/villes_page.dart';
import 'features/charges/charges_page.dart';
import 'features/catalogue/catalogue_page.dart';
import 'features/resultats/resultats_page.dart';
import 'features/saisie/saisie_page.dart';
import 'features/bibliotheque/bibliotheque_page.dart';
import 'core/constants/constantes_page.dart';
import 'package:url_launcher/url_launcher.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// ✅ Contrôleur de mise à jour Windows : un seul exemplaire, gardé vivant
// pendant toute la session (créé dans main(), utilisé dans NuruPvApp).
DesktopUpdaterController? updaterController;

// ============================================================
// POINT D'ENTRÉE DE L'APPLICATION
// ============================================================
// ============================================================
// POINT D'ENTRÉE DE L'APPLICATION
// ============================================================
Future<void> main() async {
  // runZonedGuarded : toute erreur non gérée est attrapée au lieu de
  // faire planter ou figer l'application.
  runZonedGuarded<Future<void>>(() async {
    WidgetsFlutterBinding.ensureInitialized();

    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      debugPrint('Erreur Flutter : ${details.exceptionAsString()}');
    };

    // ✅ Correction pour l'erreur "Connection closed" de l'API Gemini
    HttpOverrides.global = MyHttpOverrides();

    // ✅ Base de données locale (Hive) + données par défaut
    try {
      await _initialiserBaseDeDonnees();
    } catch (e, st) {
      debugPrint('Erreur initialisation base de données : $e\n$st');
      runApp(ErreurDemarrageApp(message: e.toString()));
      return;
    }

    // ✅ Contrôleur de mise à jour Windows (une panne ici ne doit jamais
    // empêcher l'application de démarrer)
    if (Platform.isWindows) {
      try {
        await _creerControleurMiseAJourWindows();
      } catch (e) {
        debugPrint('Erreur contrôleur de mise à jour : $e');
        updaterController = null;
      }
    }

    // ✅ UN SEUL MaterialApp (un seul Navigator) pour toute l'application.
    runApp(MaterialApp(
      navigatorKey: navigatorKey,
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
      home: const SplashPage(),
    ));

    // Les mises à jour (Windows et Android) sont lancées dans
    // MainLayout.initState, c'est-à-dire seulement APRÈS la licence.
  }, (error, stack) {
    debugPrint('Erreur non gérée : $error\n$stack');
  });
}

// ============================================================
// INITIALISATION DE HIVE ET DES DONNÉES PAR DÉFAUT
// ============================================================
Future<void> _initialiserBaseDeDonnees() async {
  await Hive.initFlutter();
  final box = await Hive.openBox('nuru_db_v2');

  // 1. Bibliothèque de charges
  try {
    if (!box.containsKey('bibliotheque')) {
      await box.put('bibliotheque', _bibliothequeParDefaut);
    }
  } catch (e) {
    debugPrint('Erreur bibliothèque par défaut : $e');
  }

  // 2. Catalogue par défaut
  try {
    final catalogueExistant = box.get('catalogue', defaultValue: []);
    if (catalogueExistant is List && catalogueExistant.isEmpty) {
      await box.put('catalogue', CatalogueDefaut.composants);
      debugPrint(
          '✅ Catalogue par défaut injecté : ${CatalogueDefaut.composants.length} composants.');
    }
  } catch (e) {
    debugPrint('Erreur catalogue par défaut : $e');
  }
}

const _bibliothequeParDefaut = [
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
];

// ============================================================
// ÉCRAN AFFICHÉ SI LA BASE DE DONNÉES NE S'OUVRE PAS
// (au lieu d'une fenêtre blanche ou d'un plantage)
// ============================================================
class ErreurDemarrageApp extends StatelessWidget {
  final String message;
  const ErreurDemarrageApp({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 56, color: Colors.red),
                const SizedBox(height: 16),
                const Text(
                  'NURU PV ne peut pas démarrer',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Fermez puis relancez l\'application. Si le problème continue, envoyez ce message au support :',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                SelectableText(message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red, fontSize: 13)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// LOGIQUE DE MISE À JOUR AUTOMATIQUE (Windows uniquement)
// Flux hébergé sur GitHub Pages (dossier docs/updates du dépôt)
// ============================================================
Future<void> _creerControleurMiseAJourWindows() async {
  try {
    final directory = await getApplicationSupportDirectory();
    final recoveryFile = File('${directory.path}/update_recovery.json');
    final recoveryStore = JsonFileUpdateRecoveryStore(recoveryFile);

    updaterController = DesktopUpdaterController(
      appArchiveUrl: Uri.parse(
          "https://djumamuhammad998-lab.github.io/nuru_pv/updates/app-archive.json"),
      expectedPackageId: "nuru_pv",
      recoveryStore: recoveryStore,
      trustedReleasePublicKeys: const {
        "release-ee8a837c25a662a3f0dcf258":
            "eymKwSqef1zdx5UXkXZWvhI3fxECneao2nJcR4hB6Ag=",
      },
      // La vérification est lancée par MainLayout (après la licence)
      skipInitialVersionCheck: true,
      // Textes de la fenêtre de mise à jour en français
      localization: const DesktopUpdateLocalization(
        updateAvailableText: "Mise à jour disponible",
        newVersionAvailableText: "{} {} est disponible",
        newVersionLongText: "Taille du téléchargement : {} Mo.",
        restartText: "Installer la mise à jour",
        warningTitleText: "Installer la mise à jour ?",
        restartWarningText:
            "L'application va se fermer puis redémarrer pour terminer l'installation.",
        warningCancelText: "Plus tard",
        warningConfirmText: "Installer",
        upToDateTitleText: "Application à jour",
        upToDateText: "{} est la dernière version.",
        updateCheckFailedTitleText: "Vérification impossible",
        updateCheckFailedText: "Vérifiez votre connexion internet.",
      ),
    );
  } catch (e) {
    debugPrint("Erreur création du contrôleur de mise à jour : $e");
  }
}

// ============================================================
// LOGIQUE DE MISE À JOUR POUR ANDROID (Via version.json)
// ============================================================
Future<void> verifierMiseAJourAndroid() async {
  try {
    // Laisse le temps à l'app de s'afficher
    await Future.delayed(const Duration(seconds: 3));

    final packageInfo = await PackageInfo.fromPlatform();
    final int versionActuelle = int.parse(packageInfo.buildNumber);

    final url = Uri.parse(
        'https://github.com/djumamuhammad998-lab/nuru_pv/releases/latest/download/version.json');
    final response = await http.get(url);
    if (response.statusCode != 200) return;

    final data = jsonDecode(response.body);
    final int versionNouvelle = data['versionCode'];
    final bool obligatoire = data['obligatoire'] == true;

    if (versionNouvelle <= versionActuelle) return;

    // ✅ Avec un seul MaterialApp, navigatorKey.currentContext fonctionne
    final context = navigatorKey.currentContext;
    if (context == null) return;

    await showDialog(
      context: context,
      barrierDismissible: !obligatoire,
      builder: (ctx) => PopScope(
        canPop: !obligatoire,
        child: AlertDialog(
          title: Text('Mise à jour ${data['versionName']} disponible'),
          content:
              Text(data['notes'] ?? 'Une nouvelle version est disponible.'),
          actions: [
            if (!obligatoire)
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Plus tard'),
              ),
            ElevatedButton(
              onPressed: () async {
                await launchUrl(
                  Uri.parse(data['apkUrl']),
                  mode: LaunchMode.externalApplication,
                );
              },
              child: const Text('Télécharger'),
            ),
          ],
        ),
      ),
    );
  } catch (e) {
    debugPrint("Erreur MAJ Android : $e");
  }
}

// ============================================================
// APPLICATION PRINCIPALE (sans MaterialApp : le Navigator est
// celui défini dans main())
// ============================================================
class NuruPvApp extends StatelessWidget {
  const NuruPvApp({super.key});

  @override
  Widget build(BuildContext context) {
    // ✅ Sur Windows, UpdateDialogListener écoute le contrôleur et affiche
    // la fenêtre "Mise à jour disponible" quand une nouvelle version existe.
    // ✅ MiseAJourObligatoireGate bloque l'application si la version
    // installée est inférieure au "minBuild" de min_version.json.
    return Stack(
      children: [
        const MiseAJourObligatoireGate(child: MainLayout()),
        if (updaterController != null)
          UpdateDialogListener(controller: updaterController!),
      ],
    );
  }
}

// ============================================================
// ✅ VERROU : bloque l'application si la version est trop ancienne
// Lit min_version.json sur GitHub Pages :
// { "minBuild": 16, "message": "...", "apkUrl": "..." }
// ============================================================
class MiseAJourObligatoireGate extends StatefulWidget {
  final Widget child;
  const MiseAJourObligatoireGate({super.key, required this.child});

  @override
  State<MiseAJourObligatoireGate> createState() =>
      _MiseAJourObligatoireGateState();
}

class _MiseAJourObligatoireGateState extends State<MiseAJourObligatoireGate> {
  static const String _urlMin =
      'https://djumamuhammad998-lab.github.io/nuru_pv/updates/min_version.json';

  bool _bloque = false;
  String _message = '';
  String _apkUrl = '';

  @override
  void initState() {
    super.initState();
    _verifier();
  }

  Future<void> _verifier() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final actuel = int.tryParse(info.buildNumber) ?? 0;

      // Paramètre aléatoire : évite le cache de GitHub Pages
      final r = await http
          .get(Uri.parse('$_urlMin?t=${DateTime.now().millisecondsSinceEpoch}'))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return;

      final data = jsonDecode(utf8.decode(r.bodyBytes));
      final minBuild = (data['minBuild'] as num?)?.toInt() ?? 0;

      if (actuel < minBuild && mounted) {
        setState(() {
          _bloque = true;
          _message = (data['message'] as String?) ??
              'Une mise à jour obligatoire est disponible.';
          _apkUrl = (data['apkUrl'] as String?) ?? '';
        });
        // Windows : ouvre directement la fenêtre de mise à jour
        if (Platform.isWindows) {
          Future.sync(() => updaterController?.checkVersion())
              .catchError((e) => debugPrint('Erreur MAJ Windows : $e'));
        }
      }
    } catch (e) {
      // Hors ligne ou erreur : on laisse passer, on ne bloque pas l'utilisateur
      debugPrint('Vérification version minimale impossible : $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_bloque) return widget.child;

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.system_update,
                      size: 64, color: Color(0xFF00C853)),
                  const SizedBox(height: 20),
                  const Text('Mise à jour obligatoire',
                      style:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Text(_message, textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.download),
                    label: Text(Platform.isAndroid
                        ? 'Télécharger la mise à jour'
                        : 'Rechercher la mise à jour'),
                    onPressed: () async {
                      if (Platform.isAndroid && _apkUrl.isNotEmpty) {
                        await launchUrl(Uri.parse(_apkUrl),
                            mode: LaunchMode.externalApplication);
                      } else {
                        await Future.sync(
                            () => updaterController?.checkVersion());
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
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

  // ✅ Version réelle de l'application (affichée dans la barre latérale)
  String _version = '';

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
  void initState() {
    super.initState();

    // Lit la vraie version (pubspec.yaml) pour l'afficher
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _version = info.version);
    }).catchError((e) {
      debugPrint("Erreur lecture version : $e");
    });

    // Lance la vérification des mises à jour (Windows) une fois l'écran affiché
    if (Platform.isWindows) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        updaterController?.checkVersion();
      });
    }

    // Lance la vérification des mises à jour (Android) après la licence
    if (Platform.isAndroid) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        verifierMiseAJourAndroid();
      });
    }
  }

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
                            ? const Color(0xFF00C853).withValues(alpha: 0.15)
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
                        // ✅ Vraie version lue depuis pubspec.yaml
                        _version.isEmpty ? '' : 'Version $_version',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.4),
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
                ? const Color(0xFF00C853).withValues(alpha: 0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF00C853).withValues(alpha: 0.5)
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
