import 'dart:convert';
import 'dart:io';
import 'package:desktop_updater/desktop_updater.dart';

class JsonFileUpdateRecoveryStore implements UpdateRecoveryStore {
  final File _file;

  JsonFileUpdateRecoveryStore(this._file);

  @override
  Future<UpdateInstallRecoveryMarker?> readPendingInstall(
      {required String channel}) async {
    if (!await _file.exists()) return null;
    try {
      final content = await _file.readAsString();
      if (content.isEmpty) return null;
      final json = jsonDecode(content) as Map<String, dynamic>;

      // Reconstruction manuelle du marqueur (la classe n'a pas de fromJson)
      return UpdateInstallRecoveryMarker(
        createdAt: DateTime.parse(json['createdAt'] as String),
        packageVersion: json['packageVersion'] as String,
        platform: json['platform'] as String,
        channel: json['channel'] as String,
        appVersion: json['appVersion'] as String?,
        updateVersion: json['updateVersion'] as String?,
        updateBuildNumber: json['updateBuildNumber'] as int?,
        expectedPackageId: json['expectedPackageId'] as String?,
        stagingPath: json['stagingPath'] as String?,
        stageProvenanceSha256: json['stageProvenanceSha256'] as String?,
        diagnosticsText: json['diagnosticsText'] as String?,
        transactionId: json['transactionId'] as String?,
      );
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> writePendingInstall(UpdateInstallRecoveryMarker marker) async {
    await _file.parent.create(recursive: true);
    // Sérialisation manuelle (la classe n'a pas de toJson)
    final json = {
      'createdAt': marker.createdAt.toIso8601String(),
      'packageVersion': marker.packageVersion,
      'platform': marker.platform,
      'channel': marker.channel,
      'appVersion': marker.appVersion,
      'updateVersion': marker.updateVersion,
      'updateBuildNumber': marker.updateBuildNumber,
      'expectedPackageId': marker.expectedPackageId,
      'stagingPath': marker.stagingPath,
      'stageProvenanceSha256': marker.stageProvenanceSha256,
      'diagnosticsText': marker.diagnosticsText,
      'transactionId': marker.transactionId,
    };
    await _file.writeAsString(jsonEncode(json));
  }

  @override
  Future<void> clearPendingInstall({required String channel}) async {
    if (await _file.exists()) {
      await _file.delete();
    }
  }
}
