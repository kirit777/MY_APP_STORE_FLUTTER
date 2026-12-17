import 'dart:async';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import '../models/vault_app.dart';
import 'storage_config.dart';

typedef DynMap = Map<dynamic, dynamic>;

class FirebaseVaultRepository {
  FirebaseVaultRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<JsonMap> get _appsCollection =>
      _firestore.collection('vault_apps');

  Stream<List<VaultApp>> watchApps() {
    return _appsCollection
        .orderBy('updatedAtMs', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => VaultApp.fromFirestore(doc))
              .toList(),
        );
  }

  Map<String, String> _supabaseHeaders(String key, {String? contentType}) {
    final headers = <String, String>{'apikey': key};
    if (key.startsWith('eyJ')) {
      headers['Authorization'] = 'Bearer $key';
    }
    if (contentType != null) {
      headers['Content-Type'] = contentType;
      headers['x-upsert'] = 'true';
    }
    return headers;
  }

  Future<String> _uploadBytesToSupabase({
    required String objectPath,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final baseUrl = StorageConfig.supabaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final anonKey = StorageConfig.supabaseAnonKey.trim();
    final bucket = StorageConfig.bucketName;

    final uploadUri = Uri.parse('$baseUrl/storage/v1/object/$bucket/$objectPath');
    final response = await http.post(
      uploadUri,
      headers: _supabaseHeaders(anonKey, contentType: contentType),
      body: bytes,
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Storage upload failed (${response.statusCode}): ${response.body}',
      );
    }

    return '$baseUrl/storage/v1/object/public/$bucket/$objectPath';
  }

  Future<VaultApp> uploadAndPublishBuild({
    required String name,
    required String packageId,
    required String version,
    required int versionCode,
    required double sizeMb,
    required String minSdk,
    required String targetSdk,
    required String sha256Short,
    required List<String> permissions,
    required String changelog,
    required Uint8List apkBytes,
    required String apkFileName,
    required bool archiveOldBuilds,
    Uint8List? iconBytes,
    void Function(double progress)? onProgress,
  }) async {
    if (!StorageConfig.isConfigured) {
      throw Exception(
        'Supabase Storage is not configured yet. Run the configuration command with your Project URL and Anon Key.',
      );
    }

    final cleanPkg = packageId.trim();
    final docId = cleanPkg.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final safeFileName =
        apkFileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

    var fakeProgress = 0.12;
    onProgress?.call(fakeProgress);
    final ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (fakeProgress < 0.85) {
        fakeProgress += 0.06;
        onProgress?.call(fakeProgress);
      }
    });

    final String downloadUrl;
    final apkPath = '$docId/${version}_${nowMs}_$safeFileName';
    try {
      downloadUrl = await _uploadBytesToSupabase(
        objectPath: apkPath,
        bytes: apkBytes,
        contentType: 'application/vnd.android.package-archive',
      );
    } finally {
      ticker.cancel();
    }

    onProgress?.call(0.9);

    final docRef = _appsCollection.doc(docId);
    final existingSnap = await docRef.get();
    final existingData = existingSnap.data();

    String? iconUrl = existingData?['iconUrl'] as String?;
    if (iconBytes != null && iconBytes.isNotEmpty) {
      iconUrl = await _uploadBytesToSupabase(
        objectPath: '$docId/icons/icon_$nowMs.png',
        bytes: iconBytes,
        contentType: 'image/png',
      );
    }

    onProgress?.call(0.96);

    final prevBuildNumber = (existingData?['buildNumber'] as num?)?.toInt() ?? 0;
    final nextBuild =
        versionCode > prevBuildNumber ? versionCode : prevBuildNumber + 1;
    final installedVersion = existingData?['installedVersion'] as String?;

    final newBuildMap = JsonMap.from({
      'version': version,
      'buildNumber': nextBuild,
      'sizeMb': sizeMb,
      'releasedAtMs': nowMs,
      'notes': changelog,
      'fileName': apkFileName,
      'downloadUrl': downloadUrl,
      'storagePath': apkPath,
    });

    final previousBuilds = (existingData?['builds'] as List<dynamic>? ?? [])
        .whereType<DynMap>()
        .map(JsonMap.from)
        .toList();

    final updatedBuilds =
        archiveOldBuilds ? [newBuildMap, ...previousBuilds] : [newBuildMap];

    final payload = JsonMap.from({
      'id': docId,
      'name': name.trim(),
      'packageId': cleanPkg,
      'latestVersion': version,
      'installedVersion': installedVersion,
      'buildNumber': nextBuild,
      'sizeMb': sizeMb,
      'changelog': changelog,
      'updatedAtMs': nowMs,
      'minSdk': minSdk,
      'targetSdk': targetSdk,
      'sha256Short': sha256Short,
      'permissions': permissions,
      'downloadUrl': downloadUrl,
      'apkFileName': apkFileName,
      'storagePath': apkPath,
      'iconUrl': iconUrl,
      'builds': updatedBuilds,
    });

    await docRef.set(payload, SetOptions(merge: true));
    onProgress?.call(1.0);

    final savedSnap = await docRef.get();
    return VaultApp.fromFirestore(savedSnap);
  }

  Future<void> markInstalled(String appId, String version) async {
    await _appsCollection.doc(appId).update({
      'installedVersion': version,
    });
  }

  Future<void> updateAllPending(List<VaultApp> pendingApps) async {
    if (pendingApps.isEmpty) return;
    final batch = _firestore.batch();
    for (final app in pendingApps) {
      batch.update(_appsCollection.doc(app.id), {
        'installedVersion': app.latestVersion,
      });
    }
    await batch.commit();
  }

  Future<void> updateShareUrl(String appId, String? url) async {
    final trimmed = url?.trim() ?? '';
    await _appsCollection.doc(appId).update({
      'downloadUrl': trimmed.isEmpty ? null : trimmed,
    });
  }

  Future<void> deleteApp(VaultApp app) async {
    if (StorageConfig.isConfigured) {
      final baseUrl =
          StorageConfig.supabaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
      final anonKey = StorageConfig.supabaseAnonKey.trim();
      final bucket = StorageConfig.bucketName;

      for (final build in app.builds) {
        final path = build.storagePath;
        if (path != null && path.isNotEmpty) {
          try {
            await http.delete(
              Uri.parse('$baseUrl/storage/v1/object/$bucket/$path'),
              headers: _supabaseHeaders(anonKey),
            );
          } catch (_) {}
        }
      }
    }
    await _appsCollection.doc(app.id).delete();
  }
}
