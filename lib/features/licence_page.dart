import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../main.dart'; // NuruPvApp
import '../core/services/license_service.dart';

class LicencePage extends StatefulWidget {
  const LicencePage({super.key});

  @override
  State<LicencePage> createState() => _LicencePageState();
}

class _LicencePageState extends State<LicencePage> {
  String _deviceId = 'Chargement...';
  bool _enCours = false; // Évite les clics multiples pendant l'import
  String _derniereErreur = ''; // Reste affichée sur la page

  @override
  void initState() {
    super.initState();
    _chargerDeviceId();
  }

  Future<void> _chargerDeviceId() async {
    try {
      final id = await LicenseService.getDeviceId();
      if (!mounted) return;
      setState(() => _deviceId = id);
    } catch (e) {
      if (mounted) setState(() => _deviceId = 'Erreur ID : $e');
    }
  }

  void _afficher(String message) {
    if (!mounted) return;
    setState(() => _derniereErreur = message);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 10),
      ),
    );
  }

  // Contacter le support via WhatsApp
  Future<void> _contacterSupport() async {
    const String numeroWhatsApp = "243998344301"; // Numéro sans le +
    final String message =
        "Bonjour MHD TECH, je souhaite activer ma licence NURU PV. Voici mon ID Machine : $_deviceId";

    final Uri url = Uri.parse(
        "https://wa.me/$numeroWhatsApp?text=${Uri.encodeComponent(message)}");

    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        _afficher('Impossible d\'ouvrir WhatsApp.');
      }
    } catch (e) {
      _afficher('Impossible d\'ouvrir WhatsApp : $e');
    }
  }

  // Supprime le fichier de licence refusé
  Future<void> _supprimerLicenceInvalide() async {
    try {
      final dir = await getApplicationSupportDirectory();
      final f = File('${dir.path}/license.lic');
      if (await f.exists()) await f.delete();
    } catch (_) {
      // Pas bloquant
    }
  }

  Future<void> _importerLicence() async {
    if (_enCours) return;
    setState(() {
      _enCours = true;
      _derniereErreur = '';
    });

    try {
      final PlatformFile? fichier = await FilePicker.pickFile();
      if (fichier == null) {
        // L'utilisateur a annulé la sélection
        return;
      }

      final bytes = await fichier.readAsBytes();
      if (bytes.isEmpty) {
        _afficher('Le fichier est vide.');
        return;
      }

      await LicenseService.sauvegarderLicenceBytes(bytes);
      final valide = await LicenseService.verifierLicence();

      if (!mounted) return;
      if (valide) {
        // Vide la pile et ouvre l'application
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const NuruPvApp()),
          (route) => false,
        );
      } else {
        final raison = LicenseService.derniereRaison;
        await _supprimerLicenceInvalide();
        _afficher('Licence refusée : $raison');
      }
    } catch (e) {
      _afficher('Erreur lors de l\'importation : $e');
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1E3A5F),
              Color(0xFF2C3E50),
              Color(0xFF00C853),
            ],
            stops: [0.0, 0.7, 1.0],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Container(
              width: 500,
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 30,
                    offset: const Offset(0, 15),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00C853).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.lock_outline,
                        size: 50, color: Color(0xFF1E3A5F)),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Activation de NURU PV',
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E3A5F)),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Une licence valide est requise pour utiliser ce logiciel. Veuillez contacter le support avec votre ID Machine ci-dessous pour obtenir votre fichier de licence.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.black54, fontSize: 14, height: 1.4),
                  ),
                  const SizedBox(height: 25),

                  // ID Machine
                  Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 16, horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        const Text('VOTRE ID MACHINE',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: Colors.black54,
                                letterSpacing: 1.2)),
                        const SizedBox(height: 8),
                        SelectableText(
                          _deviceId,
                          style: const TextStyle(
                              fontSize: 18,
                              color: Colors.blueAccent,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),

                  // Bloc contact
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00C853).withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: const Color(0xFF00C853).withValues(alpha: 0.3),
                          width: 1.5),
                    ),
                    child: Column(
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.support_agent,
                                size: 20, color: Color(0xFF00C853)),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Support Technique activation la licence',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E3A5F),
                                    fontSize: 16),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text('MHD TECH',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: Colors.black87)),
                        const Text('+243 998 344 301',
                            style:
                                TextStyle(fontSize: 14, color: Colors.black54)),
                        const SizedBox(height: 15),
                        ElevatedButton.icon(
                          onPressed: _contacterSupport,
                          icon: const Icon(Icons.chat,
                              color: Colors.white, size: 20),
                          label: const Text('Contacter via WhatsApp',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF25D366),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                            elevation: 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Bouton d'importation
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _enCours ? null : _importerLicence,
                      icon: _enCours
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.file_upload, size: 24),
                      label: Text(
                          _enCours
                              ? 'Vérification...'
                              : 'Importer le fichier .lic',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E3A5F),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            const Color(0xFF1E3A5F).withValues(alpha: 0.7),
                        disabledForegroundColor: Colors.white70,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 2,
                      ),
                    ),
                  ),

                  // Message d'erreur qui reste visible (copiable)
                  if (_derniereErreur.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    SelectableText(
                      _derniereErreur,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red, fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
