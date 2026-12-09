import 'dart:io';
import '../../main.dart'; // Ajustez le chemin selon l'emplacement de votre fichier NuruPvApp
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/services/license_service.dart';

class LicencePage extends StatefulWidget {
  const LicencePage({super.key});

  @override
  State<LicencePage> createState() => _LicencePageState();
}

class _LicencePageState extends State<LicencePage> {
  String _deviceId = 'Chargement...';

  @override
  void initState() {
    super.initState();
    _chargerDeviceId();
  }

  void _chargerDeviceId() async {
    final id = await LicenseService.getDeviceId();
    setState(() => _deviceId = id);
  }

  // ✅ Fonction pour contacter le support via WhatsApp
  void _contacterSupport() async {
    const String numeroWhatsApp = "243998344301"; // Numéro sans le +
    final String message =
        "Bonjour MHD TECH, je souhaite activer ma licence NURU PV. Voici mon ID Machine : $_deviceId";

    final Uri url = Uri.parse(
        "https://wa.me/$numeroWhatsApp?text=${Uri.encodeComponent(message)}");

    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Impossible d\'ouvrir WhatsApp.'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  void _importerLicence() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
      );

      if (result != null && result.files.single.path != null) {
        File file = File(result.files.single.path!);
        await LicenseService.sauvegarderLicence(file);

        final valide = await LicenseService.verifierLicence();
        if (valide) {
          runApp(const NuruPvApp());
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('Licence invalide ou corrompue.'),
                  backgroundColor: Colors.red),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Erreur lors de l\'importation : $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ✅ 1. FOND DÉGRADÉ (Bleu foncé NURU PV vers un bleu plus clair)
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1E3A5F), // Bleu foncé
              Color(0xFF2C3E50), // Bleu gris
              Color(0xFF00C853), // Touche de vert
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
                // ✅ 2. OMBRE PORTÉE (Effet de profondeur)
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 30,
                    offset: const Offset(0, 15),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Icône
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00C853).withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.lock_outline,
                        size: 50, color: Color(0xFF1E3A5F)),
                  ),
                  const SizedBox(height: 20),

                  // Titre
                  const Text(
                    'Activation de NURU PV',
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E3A5F)),
                  ),
                  const SizedBox(height: 12),

                  // Texte explicatif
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

                  // ✅ 3. BLOC CONTACT (Design épuré)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00C853).withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: const Color(0xFF00C853).withOpacity(0.3),
                          width: 1.5),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.support_agent,
                                size: 20, color: Color(0xFF00C853)),
                            const SizedBox(width: 8),
                            const Text(
                              'Support Technique',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E3A5F),
                                  fontSize: 16),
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
                            backgroundColor:
                                const Color(0xFF25D366), // Vert WhatsApp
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

                  // ✅ 4. BOUTON D'IMPORTATION (Design mis en avant)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _importerLicence,
                      icon: const Icon(Icons.file_upload, size: 24),
                      label: const Text('Importer le fichier .lic',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E3A5F),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 2,
                      ),
                    ),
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
