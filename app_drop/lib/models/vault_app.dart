import 'dart:async';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/firebase_vault_repository.dart';

typedef JsonMap = Map<String, dynamic>;

enum AppInstallStatus { update, installed, newApp }

class VaultBuildEntry {
  const VaultBuildEntry({
    required this.version,
    required this.buildNumber,
    required this.sizeMb,
    required this.releasedAgo,
    required this.notes,
    this.fileName,
    this.apkBytes,
    this.downloadUrl,
    this.storagePath,
  });

  final String version;
  final int buildNumber;
  final double sizeMb;
  final String releasedAgo;
  final String notes;
  final String? fileName;
  final Uint8List? apkBytes;
  final String? downloadUrl;
  final String? storagePath;

  factory VaultBuildEntry.fromMap(JsonMap map) {
    final releasedAtMs = (map['releasedAtMs'] as num?)?.toInt();
    return VaultBuildEntry(
      version: (map['version'] as String?) ?? 'v1.0.0',
      buildNumber: (map['buildNumber'] as num?)?.toInt() ?? 1,
      sizeMb: (map['sizeMb'] as num?)?.toDouble() ?? 0.0,
      releasedAgo: VaultApp.formatRelativeTime(releasedAtMs),
      notes: (map['notes'] as String?) ?? '',
      fileName: map['fileName'] as String?,
      downloadUrl: map['downloadUrl'] as String?,
      storagePath: map['storagePath'] as String?,
    );
  }
}

class VaultApp {
  const VaultApp({
    required this.id,
    required this.name,
    required this.packageId,
    required this.latestVersion,
    this.installedVersion,
    required this.buildNumber,
    required this.sizeMb,
    required this.status,
    required this.changelog,
    required this.updatedAgo,
    required this.accentColor,
    required this.icon,
    required this.minSdk,
    required this.targetSdk,
    required this.sha256Short,
    required this.permissions,
    required this.builds,
    this.iconUrl,
    this.iconBytes,
    this.apkBytes,
    this.apkFileName,
    this.downloadUrl,
  });

  final String id;
  final String name;
  final String packageId;
  final String latestVersion;
  final String? installedVersion;
  final int buildNumber;
  final double sizeMb;
  final AppInstallStatus status;
  final String changelog;
  final String updatedAgo;
  final Color accentColor;
  final IconData icon;
  final String minSdk;
  final String targetSdk;
  final String sha256Short;
  final List<String> permissions;
  final List<VaultBuildEntry> builds;
  final String? iconUrl;
  final Uint8List? iconBytes;
  final Uint8List? apkBytes;
  final String? apkFileName;
  final String? downloadUrl;

  String get shareTitle => '$name ($latestVersion)';

  String get shareSummary =>
      '$name $latestVersion · $packageId · ${sizeMb.toStringAsFixed(1)} MB';

  String get resolvedFileName =>
      apkFileName ?? '$packageId-$latestVersion.apk';

  static String formatRelativeTime(int? timestampMs) {
    if (timestampMs == null || timestampMs <= 0) return 'Just now';
    final diff = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(timestampMs),
    );
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 30) return '${diff.inDays}d ago';
    return '${(diff.inDays / 30).floor()}mo ago';
  }

  factory VaultApp.fromFirestore(DocumentSnapshot<JsonMap> doc) {
    final data = doc.data() ?? JsonMap();
    final latestVersion = (data['latestVersion'] as String?) ?? 'v1.0.0';
    final installedVersion = data['installedVersion'] as String?;

    final AppInstallStatus computedStatus;
    if (installedVersion == null || installedVersion.isEmpty) {
      computedStatus = AppInstallStatus.newApp;
    } else if (installedVersion != latestVersion) {
      computedStatus = AppInstallStatus.update;
    } else {
      computedStatus = AppInstallStatus.installed;
    }

    final rawBuilds = (data['builds'] as List<dynamic>? ?? [])
        .whereType<Map<dynamic, dynamic>>()
        .map((e) => VaultBuildEntry.fromMap(JsonMap.from(e)))
        .toList();

    final rawPerms = (data['permissions'] as List<dynamic>? ?? [])
        .whereType<String>()
        .toList();

    final updatedAtMs = (data['updatedAtMs'] as num?)?.toInt();

    return VaultApp(
      id: doc.id,
      name: (data['name'] as String?) ?? 'Android App',
      packageId: (data['packageId'] as String?) ?? doc.id,
      latestVersion: latestVersion,
      installedVersion: installedVersion,
      buildNumber: (data['buildNumber'] as num?)?.toInt() ?? 1,
      sizeMb: (data['sizeMb'] as num?)?.toDouble() ?? 0.0,
      status: computedStatus,
      changelog: (data['changelog'] as String?) ?? '',
      updatedAgo: formatRelativeTime(updatedAtMs),
      accentColor: const Color(0xFF00452A),
      icon: Icons.android_rounded,
      minSdk: (data['minSdk'] as String?) ?? 'Android',
      targetSdk: (data['targetSdk'] as String?) ?? 'API 35',
      sha256Short: (data['sha256Short'] as String?) ?? '',
      permissions: rawPerms,
      builds: rawBuilds,
      iconUrl: data['iconUrl'] as String?,
      apkFileName: data['apkFileName'] as String?,
      downloadUrl: data['downloadUrl'] as String?,
    );
  }
}

class VaultStoreController extends ChangeNotifier {
  VaultStoreController({FirebaseVaultRepository? repository})
      : _repository = repository ?? FirebaseVaultRepository() {
    _startListening();
  }

  final FirebaseVaultRepository _repository;
  StreamSubscription<List<VaultApp>>? _subscription;

  ThemeMode _themeMode = ThemeMode.light;
  bool _verifySignatures = true;
  bool _archiveOldBuilds = true;
  String _searchQuery = '';
  String _activeFilter = 'all';

  bool _isLoading = true;
  bool _isUploading = false;
  double _uploadProgress = 0.0;
  String? _syncError;

  final List<VaultApp> _apps = [];

  ThemeMode get themeMode => _themeMode;
  bool get verifySignatures => _verifySignatures;
  bool get archiveOldBuilds => _archiveOldBuilds;
  String get searchQuery => _searchQuery;
  String get activeFilter => _activeFilter;

  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;
  double get uploadProgress => _uploadProgress;
  String? get syncError => _syncError;
  bool get isCloudConnected => _syncError == null;

  List<VaultApp> get allApps => List.unmodifiable(_apps);

  List<VaultApp> get pendingUpdates =>
      _apps.where((a) => a.status == AppInstallStatus.update).toList();

  int get totalAppsCount => _apps.length;
  int get installedTotalCount =>
      _apps.where((a) => a.status != AppInstallStatus.newApp).length;
  int get upToDateInstalledCount =>
      _apps.where((a) => a.status == AppInstallStatus.installed).length;
  int get updatesCount => pendingUpdates.length;
  int get newAppsCount =>
      _apps.where((a) => a.status == AppInstallStatus.newApp).length;

  double get totalStorageMb =>
      _apps.fold<double>(0.0, (acc, app) => acc + app.sizeMb);

  int get totalArchivedBuilds =>
      _apps.fold<int>(0, (acc, app) => acc + app.builds.length);

  VaultApp? get spotlightApp {
    if (pendingUpdates.isNotEmpty) return pendingUpdates.first;
    if (_apps.isNotEmpty) return _apps.first;
    return null;
  }

  VaultApp? findByPackageId(String packageId) {
    final normalized = packageId.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    for (final app in _apps) {
      if (app.packageId.toLowerCase() == normalized) return app;
    }
    return null;
  }

  List<VaultApp> get filteredApps {
    final q = _searchQuery.trim().toLowerCase();
    return _apps.where((app) {
      final matchesFilter = switch (_activeFilter) {
        'update' => app.status == AppInstallStatus.update,
        'installed' => app.status == AppInstallStatus.installed,
        'new' => app.status == AppInstallStatus.newApp,
        _ => true,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return app.name.toLowerCase().contains(q) ||
          app.packageId.toLowerCase().contains(q);
    }).toList();
  }

  void _startListening() {
    _subscription?.cancel();
    _subscription = _repository.watchApps().listen(
      (apps) {
        _apps
          ..clear()
          ..addAll(apps);
        _isLoading = false;
        _syncError = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _syncError = error.toString();
        notifyListeners();
      },
    );
  }

  void retrySync() {
    _isLoading = true;
    _syncError = null;
    notifyListeners();
    _startListening();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setFilter(String filter) {
    _activeFilter = filter;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
  }

  void toggleVerifySignatures(bool value) {
    _verifySignatures = value;
    notifyListeners();
  }

  void toggleArchiveOldBuilds(bool value) {
    _archiveOldBuilds = value;
    notifyListeners();
  }

  Future<void> setAppShareUrl(String appId, String? url) async {
    await _repository.updateShareUrl(appId, url);
  }

  Future<void> installOrUpdateApp(String appId) async {
    final index = _apps.indexWhere((a) => a.id == appId);
    if (index == -1) return;
    await _repository.markInstalled(appId, _apps[index].latestVersion);
  }

  Future<void> updateAllApps() async {
    await _repository.updateAllPending(pendingUpdates);
  }

  Future<void> deleteApp(VaultApp app) async {
    await _repository.deleteApp(app);
  }

  Future<VaultApp> publishBuildToCloud({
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
    Uint8List? iconBytes,
  }) async {
    _isUploading = true;
    _uploadProgress = 0.02;
    notifyListeners();

    try {
      final saved = await _repository.uploadAndPublishBuild(
        name: name,
        packageId: packageId,
        version: version,
        versionCode: versionCode,
        sizeMb: sizeMb,
        minSdk: minSdk,
        targetSdk: targetSdk,
        sha256Short: sha256Short,
        permissions: permissions,
        changelog: changelog,
        apkBytes: apkBytes,
        apkFileName: apkFileName,
        archiveOldBuilds: _archiveOldBuilds,
        iconBytes: iconBytes,
        onProgress: (progress) {
          _uploadProgress = progress;
          notifyListeners();
        },
      );
      return saved;
    } finally {
      _isUploading = false;
      _uploadProgress = 0.0;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
