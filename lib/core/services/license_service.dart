import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart'; // Pour kIsWeb et debugPrint
import 'package:licensify/licensify.dart';
import 'package:unique_device_identifier/unique_device_identifier.dart'; // Windows
import 'package:device_info_plus/device_info_plus.dart'; // Android (ancien ID)
import 'package:android_id/android_id.dart'; // Android (nouvel ID stable)
import 'package:path_provider/path_provider.dart';

class LicenseService {
  static const String _publicKeyPem = '''
-----BEGIN PUBLIC KEY-----
MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEGWw72ykmF76N7UbPVwX2QfhH3FAn
RLixqNUOWfmfVF0XExGhV6jVh0c9zPqU+qjPtRJz8lwmeqyawFZ+lTeCHQ==
-----END PUBLIC KEY-----
''';

  /// Dernière raison de refus (affichée à l'utilisateur)
  static String derniereRaison = '';

  /// Identifiant de la machine selon la plateforme.
  /// C'est cet ID que l'utilisateur envoie au support et que le
  /// générateur de licences doit mettre dans "deviceHash".
  static Future<String> getDeviceId() async {
    try {
      if (kIsWeb) return 'web-id';

      if (Platform.isWindows) {
        final id = await UniqueDeviceIdentifier.getUniqueIdentifier();
        return id ?? 'ID inconnu Windows';
      } else if (Platform.isAndroid) {
        final id = await const AndroidId().getId();
        return id ?? 'ID inconnu Android';
      }
      return 'ID inconnu';
    } catch (e) {
      debugPrint('Erreur lecture ID machine : $e');
      return 'ID inconnu';
    }
  }

  /// Ancien ID Android (utilisé avant la v1.0.8). Sert uniquement à
  /// garder valides les licences déjà émises. À retirer plus tard.
  static Future<String?> _ancienIdAndroid() async {
    try {
      if (kIsWeb || !Platform.isAndroid) return null;
      final info = await DeviceInfoPlugin().androidInfo;
      return info.id;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> verifierLicence() async {
    try {
      final dir = await getApplicationSupportDirectory();
      final licenseFile = File('${dir.path}/license.lic');

      if (!await licenseFile.exists()) {
        derniereRaison = 'fichier de licence introuvable';
        return false;
      }

      final bytes = await licenseFile.readAsBytes();
      if (bytes.isEmpty || !LicenseEncoder.isValidLicense(bytes)) {
        derniereRaison = 'format de licence invalide';
        return false;
      }

      final license = LicenseEncoder.decode(bytes);

      final publicKey =
          LicensifyKeyImporter.importPublicKeyFromString(_publicKeyPem);
      final validator = publicKey.licenseValidator;

      final signatureResult = validator.validateSignature(license);
      final expirationResult = validator.validateExpiration(license);

      if (!signatureResult.isValid) {
        derniereRaison = 'signature invalide';
        return false;
      }
      if (!expirationResult.isValid || license.isExpired) {
        derniereRaison = 'licence expirée';
        return false;
      }

      final deviceId = await getDeviceId();
      final ancienId = await _ancienIdAndroid();
      final licenseDeviceId = license.metadata?['deviceHash']?.toString();

      final idValide = licenseDeviceId != null &&
          (licenseDeviceId == deviceId || licenseDeviceId == ancienId);

      if (!idValide) {
        derniereRaison =
            'ID machine différent (licence : $licenseDeviceId, cet appareil : $deviceId)';
        return false;
      }

      derniereRaison = '';
      return true;
    } catch (e) {
      derniereRaison = 'erreur : $e';
      return false;
    }
  }

  /// Copie un fichier .lic dans le dossier de l'application
  static Future<void> sauvegarderLicence(File fichierSource) async {
    final dir = await getApplicationSupportDirectory();
    final destination = File('${dir.path}/license.lic');
    await fichierSource.copy(destination.path);
  }

  /// Enregistre le contenu d'un fichier .lic (lu avec readAsBytes)
  static Future<void> sauvegarderLicenceBytes(Uint8List bytes) async {
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    final destination = File('${dir.path}/license.lic');
    await destination.writeAsBytes(bytes, flush: true);
  }
}