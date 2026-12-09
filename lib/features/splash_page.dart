import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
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
    // ✅ Délai de 5 secondes (5000 millisecondes)
    await Future.delayed(const Duration(milliseconds: 5000));

    // Vérifier la licence
    bool estLicenceValide = false;
    if (kDebugMode) {
      estLicenceValide = true;
    } else {
      // ✅ CORRECTION ICI : Enlever les parenthèses après LicenseService
      estLicenceValide = await LicenseService.verifierLicence();
    }

    if (!mounted) return;

    // Rediriger vers la bonne page
    if (estLicenceValide) {
      Navigator.of(context).pushReplacement(
        // ✅ On s'assure que NuruPvApp est bien orthographié
        MaterialPageRoute(builder: (context) => const NuruPvApp()),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const LicencePage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // L'image de fond
          Image.asset(
            'assets/images/fond.PNG', // Assurez-vous que le nom exact correspond
            fit: BoxFit.cover,
          ),

          // Filtre sombre pour la lisibilité
          Container(
            color: Colors.black.withOpacity(0.4),
          ),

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
