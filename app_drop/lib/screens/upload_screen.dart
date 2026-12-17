import 'dart:typed_data';
import 'dart:ui';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/vault_app.dart';
import '../services/apk_parser.dart';
import '../services/web_drop_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell_header.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({
    super.key,
    required this.controller,
    required this.onPublished,
  });

  final VaultStoreController controller;
  final VoidCallback onPublished;

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final WebApkDropController _webDropController = WebApkDropController();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _packageController = TextEditingController();
  final TextEditingController _versionController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  bool _isDragging = false;
  bool _isParsing = false;
  ParsedApkInfo? _parsedApk;
  Uint8List? _apkBytes;

  @override
  void initState() {
    super.initState();
    _webDropController.attach(
      onDragHover: (hovering) {
        if (mounted && _isDragging != hovering) {
          setState(() => _isDragging = hovering);
        }
      },
      onFileDropped: (fileName, bytes) {
        if (mounted) {
          _processApkBytes(fileName, bytes);
        }
      },
    );
  }

  @override
  void dispose() {
    _webDropController.detach();
    _nameController.dispose();
    _packageController.dispose();
    _versionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickApkFile() async {
    if (widget.controller.isUploading) return;
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['apk'],
    );
    if (files.isEmpty) return;

    final file = files.first;
    final bytes = await file.readAsBytes();
    _processApkBytes(file.name, bytes);
  }

  void _processApkBytes(String fileName, Uint8List bytes) {
    if (!fileName.toLowerCase().endsWith('.apk')) {
      _showMsg('Please drop a valid .apk file.');
      return;
    }

    setState(() => _isParsing = true);
    try {
      final info = ApkParser.parse(bytes, fileName);
      setState(() {
        _parsedApk = info;
        _apkBytes = bytes;
        _nameController.text = info.appName;
        _packageController.text = info.packageId;
        _versionController.text = info.versionName;
        _isParsing = false;
      });
    } catch (e) {
      setState(() => _isParsing = false);
      _showMsg('Could not read APK manifest: $e');
    }
  }

  Future<void> _submit() async {
    if (widget.controller.isUploading) return;
    final info = _parsedApk;
    final apkBytes = _apkBytes;
    final name = _nameController.text.trim();
    final packageId = _packageController.text.trim();
    final versionRaw = _versionController.text.trim();

    if (info == null || apkBytes == null) {
      _showMsg('Drop or select an .apk file first.');
      return;
    }
    if (name.isEmpty || packageId.isEmpty || versionRaw.isEmpty) {
      _showMsg('App Name, Package ID, and Version are required.');
      return;
    }

    final version = versionRaw.startsWith('v') ? versionRaw : 'v$versionRaw';

    try {
      await widget.controller.publishBuildToCloud(
        name: name,
        packageId: packageId,
        version: version,
        versionCode: info.versionCode,
        sizeMb: info.sizeMb,
        minSdk: info.minSdk,
        targetSdk: info.targetSdk,
        sha256Short: info.sha256Short,
        permissions: info.permissions,
        changelog: _notesController.text.trim().isEmpty
            ? 'Signed build (${info.fileName}) uploaded to AppVault.'
            : _notesController.text.trim(),
        iconBytes: info.iconBytes,
        apkBytes: apkBytes,
        apkFileName: info.fileName,
      );

      if (!mounted) return;
      _showMsg('$name $version uploaded to Firebase with HTTPS share link');
      setState(() {
        _parsedApk = null;
        _apkBytes = null;
        _nameController.clear();
        _packageController.clear();
        _versionController.clear();
        _notesController.clear();
      });
      widget.onPublished();
    } catch (e) {
      if (!mounted) return;
      _showMsg('Firebase upload failed: $e');
    }
  }

  void _showMsg(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final sem = context.sem;
    final isUploading = widget.controller.isUploading;
    final progress = widget.controller.uploadProgress;

    final existingMatch =
        widget.controller.findByPackageId(_packageController.text);
    final typedVersion = _versionController.text.trim();
    final formattedVersion = typedVersion.isEmpty
        ? ''
        : (typedVersion.startsWith('v') ? typedVersion : 'v$typedVersion');

    return Column(
      children: [
        AppVaultHeader(isCloudConnected: widget.controller.isCloudConnected),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.pageMargin,
              AppTokens.gutterLg,
              AppTokens.pageMargin,
              104,
            ),
            children: [
              Text('Upload Build', style: AppTextStyles.headlineMd(cs.onSurface)),
              const SizedBox(height: AppTokens.gutterXs),
              Text(
                'Drop an .apk file anywhere here or tap to browse. Uploads to Firebase Storage and generates a shareable HTTPS link automatically.',
                style: AppTextStyles.bodyMd(cs.onSurfaceVariant),
              ),
              const SizedBox(height: AppTokens.gutterLg),

              InkWell(
                onTap: _pickApkFile,
                borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                child: CustomPaint(
                  painter: _DashedRoundedRectPainter(
                    color: _isDragging ? cs.primary : cs.outline,
                    radius: AppTokens.radiusLg,
                  ),
                  child: AnimatedContainer(
                    duration: AppTokens.stateChange,
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppTokens.gutterXl),
                    decoration: BoxDecoration(
                      color: _isDragging
                          ? cs.surfaceContainerHigh
                          : cs.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: cs.primary,
                            shape: BoxShape.circle,
                          ),
                          child: _isParsing
                              ? Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: cs.onPrimary,
                                  ),
                                )
                              : Icon(
                                  _isDragging
                                      ? Icons.file_download_rounded
                                      : Icons.upload_file_rounded,
                                  color: cs.onPrimary,
                                  size: 26,
                                ),
                        ),
                        const SizedBox(height: AppTokens.gutterMd),
                        Text(
                          _isDragging
                              ? 'Release APK to inspect'
                              : (_parsedApk?.fileName ??
                                  'Drop .apk here or click to choose'),
                          textAlign: TextAlign.center,
                          style: _parsedApk != null
                              ? AppTextStyles.monoMd(cs.onSurface)
                              : AppTextStyles.titleMd(cs.onSurface),
                        ),
                        const SizedBox(height: AppTokens.gutterXs),
                        Text(
                          _parsedApk != null
                              ? '${_parsedApk!.sizeMb.toStringAsFixed(1)} MB · Build #${_parsedApk!.versionCode} · ${_parsedApk!.minSdk}'
                              : 'Automatically reads AndroidManifest.xml & app icon',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodySm(
                            cs.onSurfaceVariant,
                            tabular: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.gutterLg),

              if (_parsedApk != null) ...[
                Container(
                  padding: const EdgeInsets.all(AppTokens.gutterLg),
                  decoration: BoxDecoration(
                    color: existingMatch != null
                        ? sem.warningContainer
                        : sem.successContainer,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AppIconBadge(
                            icon: Icons.android_rounded,
                            accentColor: cs.primary,
                            iconBytes: _parsedApk!.iconBytes,
                            size: 52,
                          ),
                          const SizedBox(width: AppTokens.gutterMd),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  existingMatch != null
                                      ? 'Update Ready · ${existingMatch.name}'
                                      : 'Extracted · ${_parsedApk!.appName}',
                                  style: AppTextStyles.titleMd(
                                    existingMatch != null
                                        ? sem.onWarningContainer
                                        : sem.onSuccessContainer,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  existingMatch != null
                                      ? '${existingMatch.packageId} · ${existingMatch.latestVersion} → $formattedVersion'
                                      : '${_parsedApk!.packageId} · $formattedVersion (Build #${_parsedApk!.versionCode})',
                                  style: AppTextStyles.monoSm(
                                    existingMatch != null
                                        ? sem.onWarningContainer
                                        : sem.onSuccessContainer,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.gutterSm),
                      Text(
                        '${_parsedApk!.minSdk} · Target ${_parsedApk!.targetSdk} · SHA-256 ${_parsedApk!.sha256Short}',
                        style: AppTextStyles.monoSm(
                          existingMatch != null
                              ? sem.onWarningContainer
                              : sem.onSuccessContainer,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.gutterLg),
              ],

              Text('App Name', style: AppTextStyles.labelLg(cs.onSurface)),
              const SizedBox(height: AppTokens.gutterSm),
              TextField(
                controller: _nameController,
                enabled: !isUploading,
                onChanged: (_) => setState(() {}),
                style: AppTextStyles.bodyMd(cs.onSurface),
                decoration: const InputDecoration(
                  hintText: 'Auto-filled from dropped APK',
                ),
              ),
              const SizedBox(height: AppTokens.gutterMd),

              Text('Package ID', style: AppTextStyles.labelLg(cs.onSurface)),
              const SizedBox(height: AppTokens.gutterSm),
              TextField(
                controller: _packageController,
                enabled: !isUploading,
                onChanged: (_) => setState(() {}),
                style: AppTextStyles.monoMd(cs.onSurface),
                decoration: const InputDecoration(
                  hintText: 'Auto-filled from dropped APK',
                ),
              ),
              const SizedBox(height: AppTokens.gutterMd),

              Text('Version', style: AppTextStyles.labelLg(cs.onSurface)),
              const SizedBox(height: AppTokens.gutterSm),
              TextField(
                controller: _versionController,
                enabled: !isUploading,
                onChanged: (_) => setState(() {}),
                style: AppTextStyles.monoMd(cs.onSurface),
                decoration: const InputDecoration(
                  hintText: 'Auto-filled from dropped APK',
                ),
              ),
              const SizedBox(height: AppTokens.gutterMd),

              Text('Release Notes', style: AppTextStyles.labelLg(cs.onSurface)),
              const SizedBox(height: AppTokens.gutterSm),
              TextField(
                controller: _notesController,
                enabled: !isUploading,
                maxLines: 3,
                style: AppTextStyles.bodyMd(cs.onSurface),
                decoration: const InputDecoration(
                  hintText: 'Optional changelog for this build...',
                ),
              ),
              const SizedBox(height: AppTokens.gutterXl),

              if (isUploading) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                  child: LinearProgressIndicator(
                    value: progress > 0 ? progress : null,
                    minHeight: 8,
                    backgroundColor: cs.surfaceContainerHigh,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: AppTokens.gutterSm),
                Text(
                  'Uploading APK to Firebase Storage... ${(progress * 100).toInt()}%',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.monoSm(cs.onSurfaceVariant),
                ),
                const SizedBox(height: AppTokens.gutterMd),
              ],

              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isUploading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: cs.primary,
                    foregroundColor: cs.onPrimary,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppTokens.gutterMd + 2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppTokens.radiusDefault),
                    ),
                  ),
                  icon: const Icon(Icons.cloud_upload_rounded, size: 18),
                  label: Text(
                    isUploading
                        ? 'Uploading to Firebase...'
                        : (existingMatch != null
                            ? 'Publish Update to Cloud'
                            : 'Upload APK to Cloud'),
                    style: AppTextStyles.labelLg(cs.onPrimary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DashedRoundedRectPainter extends CustomPainter {
  _DashedRoundedRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
