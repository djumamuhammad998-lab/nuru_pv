import 'dart:io';
import 'package:flutter/foundation.dart'; // Pour kIsWeb
import 'package:licensify/licensify.dart';
import 'package:unique_device_identifier/unique_device_identifier.dart'; // Pour Windows
import 'package:device_info_plus/device_info_plus.dart'; // ✅ Pour Android
import 'package:path_provider/path_provider.dart';

class LicenseService {
  static const String _publicKeyPem = '''
-----BEGIN PUBLIC KEY-----
MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEGWw72ykmF76N7UbPVwX2QfhH3FAn
RLixqNUOWfmfVF0XExGhV6jVh0c9zPqU+qjPtRJz8lwmeqyawFZ+lTeCHQ==
-----END PUBLIC KEY-----
''';

  // ✅ NOUVEAU : Fonction pour récupérer l'ID selon la plateforme
  static Future<String> getDeviceId() async {
    if (kIsWeb) return 'web-id';

    if (Platform.isWindows) {
      // Sur Windows, on utilise votre package d'origine
      final id = await UniqueDeviceIdentifier.getUniqueIdentifier();
      return id ?? 'ID inconnu Windows';
    } else if (Platform.isAndroid) {
      // Sur Android, on utilise device_info_plus
      final deviceInfo = DeviceInfoPlugin();
      final androidInfo = await deviceInfo.androidInfo;
      return androidInfo.id; // ID unique du téléphone
    }

    return 'ID inconnu';
  }

  static Future<bool> verifierLicence() async {
    try {
      final dir = await getApplicationSupportDirectory();
      final licenseFile = File('${dir.path}/license.lic');

      if (!await licenseFile.exists()) {
        return false;
      }

      final bytes = await licenseFile.readAsBytes();
      if (bytes.isEmpty || !LicenseEncoder.isValidLicense(bytes)) {
        return false;
      }

      final license = LicenseEncoder.decode(bytes);

      final publicKey =
          LicensifyKeyImporter.importPublicKeyFromString(_publicKeyPem);
      final validator = publicKey.licenseValidator;

      final signatureResult = validator.validateSignature(license);
      final expirationResult = validator.validateExpiration(license);

      if (!signatureResult.isValid ||
          !expirationResult.isValid ||
          license.isExpired) {
        return false;
      }

      // ✅ MODIFICATION : On utilise la nouvelle fonction getDeviceId()
      final deviceId = await getDeviceId();
      final licenseDeviceId = license.metadata?['deviceHash'];

      if (deviceId == null || deviceId != licenseDeviceId) {
        return false;
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> sauvegarderLicence(File fichierSource) async {
    final dir = await getApplicationSupportDirectory();
    final destination = File('${dir.path}/license.lic');
    await fichierSource.copy(destination.path);
  }
}
