import 'dart:async';
import 'package:flutter/material.dart';
import '../core/services/license_service.dart';
import 'licence_page.dart';
import '../main.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _initialiserApplication();
  }

  Future<void> _initialiserApplication() async {
    // Durée minimale d'affichage de l'écran de démarrage
    final delai = Future.delayed(const Duration(seconds: 3));

    // Vérification de la licence, protégée contre toute erreur
    bool estLicenceValide = false;
    try {
      estLicenceValide = await LicenseService.verifierLicence()
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      debugPrint('Erreur vérification licence : $e');
      estLicenceValide = false;
    }

    await delai;
    if (!mounted) return;

    // Rediriger vers la bonne page (et vider la pile de navigation)
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) =>
            estLicenceValide ? const NuruPvApp() : const LicencePage(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // L'image de fond
          Image.asset(
            'assets/images/fond.PNG',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stack) =>
                Container(color: const Color(0xFF1E3A5F)),
          ),

          // Filtre sombre pour la lisibilité
          Container(color: Colors.black.withValues(alpha: 0.4)),

          // Le contenu
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'NURU PV',
                  style: TextStyle(
                    fontSize: 50,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 3.0,
                    shadows: [
                      Shadow(
                        blurRadius: 10.0,
                        color: Colors.black87,
                        offset: Offset(2.0, 2.0),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Dimensionnement Solaire',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                    fontStyle: FontStyle.italic,
                    shadows: [
                      Shadow(
                        blurRadius: 8.0,
                        color: Colors.black87,
                        offset: Offset(1.0, 1.0),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 60),
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00C853)),
                  strokeWidth: 4,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}