import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/vault_app.dart';
import '../services/web_drop_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/apk_install_sheet.dart';
import '../widgets/app_shell_header.dart';

class AppDetailScreen extends StatelessWidget {
  const AppDetailScreen({
    super.key,
    required this.controller,
    required this.appId,
  });

  final VaultStoreController controller;
  final String appId;

  Future<void> _shareApp(BuildContext context, VaultApp app) async {
    final msg = await shareVaultApp(
      title: app.shareTitle,
      text: app.shareSummary,
      url: app.downloadUrl,
      apkBytes: app.apkBytes,
      fileName: app.resolvedFileName,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
      );
    }
  }

  Future<void> _installApp(
    BuildContext context,
    VaultApp app, {
    String? customUrl,
    String? customVersion,
    String? customFileName,
  }) async {
    final outcome = await runApkInstallFlow(
      context: context,
      appName: app.name,
      version: customVersion ?? app.latestVersion,
      url: customUrl ?? app.downloadUrl ?? '',
      apkBytes: customUrl == null ? app.apkBytes : null,
      fileName: customFileName ?? app.resolvedFileName,
    );

    if (outcome == ApkActionOutcome.failed) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to download ${app.name} APK'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    if (customVersion == null && app.status != AppInstallStatus.installed) {
      await controller.installOrUpdateApp(app.id);
    }

    if (context.mounted) {
      final msg = switch (outcome) {
        ApkActionOutcome.permissionRequired =>
          'Allow "Install unknown apps" for AppVault to continue',
        ApkActionOutcome.installing => 'Android installer opened for ${app.name}',
        _ => 'Downloading ${app.name} ${customVersion ?? app.latestVersion}...',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, VaultApp app) async {
    final cs = context.cs;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cs.surfaceContainerLowest,
        title: Text('Remove App', style: AppTextStyles.titleMd(cs.onSurface)),
        content: Text(
          'Delete ${app.name} (${app.packageId}) and its uploaded APK files from Cloud?',
          style: AppTextStyles.bodyMd(cs.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: cs.error,
              foregroundColor: cs.onError,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.deleteApp(app);
      if (context.mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final cs = context.cs;
        final sem = context.sem;
        final match = controller.allApps.where((a) => a.id == appId);
        if (match.isEmpty) {
          return const Scaffold(body: SizedBox.shrink());
        }
        final app = match.first;
        final hasUrl = (app.downloadUrl ?? '').isNotEmpty;

        final (btnText, btnBg, btnFg) = switch (app.status) {
          AppInstallStatus.update => (
              'Update ${app.latestVersion}',
              cs.secondary,
              cs.onSecondary,
            ),
          AppInstallStatus.newApp => (
              'Install ${app.latestVersion}',
              cs.primary,
              cs.onPrimary,
            ),
          AppInstallStatus.installed => (
              kIsWeb ? 'Download APK' : 'Install ${app.latestVersion}',
              cs.primary,
              cs.onPrimary,
            ),
        };

        return Scaffold(
          backgroundColor: cs.surface,
          body: Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: cs.surface,
                  border: Border(bottom: BorderSide(color: cs.outlineVariant)),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.pageMargin,
                  vertical: AppTokens.gutterMd,
                ),
                child: SafeArea(
                  bottom: false,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          InkWell(
                            onTap: () => Navigator.of(context).pop(),
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusDefault),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: cs.surfaceContainerLowest,
                                borderRadius: BorderRadius.circular(
                                  AppTokens.radiusDefault,
                                ),
                                border: Border.all(color: cs.outlineVariant),
                              ),
                              child: Icon(
                                Icons.arrow_back_rounded,
                                color: cs.onSurface,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppTokens.gutterSm),
                          Text(
                            'App Details',
                            style: AppTextStyles.titleMd(cs.onSurface),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          StatusPill(
                            label: 'Signed APK',
                            icon: Icons.verified_rounded,
                            backgroundColor: sem.successContainer,
                            textColor: sem.onSuccessContainer,
                          ),
                          const SizedBox(width: AppTokens.gutterSm),
                          InkWell(
                            onTap: () => _confirmDelete(context, app),
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusDefault),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: cs.surfaceContainerLowest,
                                borderRadius: BorderRadius.circular(
                                  AppTokens.radiusDefault,
                                ),
                                border: Border.all(color: cs.outlineVariant),
                              ),
                              child: Icon(
                                Icons.delete_outline_rounded,
                                color: cs.error,
                                size: 19,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 36),
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          height: 96,
                          width: double.infinity,
                          color: cs.primary,
                          padding: const EdgeInsets.fromLTRB(
                            AppTokens.pageMargin,
                            AppTokens.gutterMd,
                            AppTokens.pageMargin,
                            0,
                          ),
                          alignment: Alignment.topRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTokens.gutterSm,
                              vertical: AppTokens.gutterXs,
                            ),
                            decoration: BoxDecoration(
                              color: cs.primaryContainer,
                              borderRadius:
                                  BorderRadius.circular(AppTokens.radiusFull),
                            ),
                            child: Text(
                              'Build #${app.buildNumber}',
                              style:
                                  AppTextStyles.monoSm(cs.onPrimaryContainer),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppTokens.pageMargin,
                            56,
                            AppTokens.pageMargin,
                            0,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(AppTokens.gutterXl),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerLowest,
                              borderRadius:
                                  BorderRadius.circular(AppTokens.radiusLg),
                              border: Border.all(color: cs.outlineVariant),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppIconBadge(
                                      icon: app.icon,
                                      accentColor: app.accentColor,
                                      iconBytes: app.iconBytes,
                                      iconUrl: app.iconUrl,
                                      size: 64,
                                    ),
                                    const SizedBox(width: AppTokens.gutterLg),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            app.name,
                                            style: AppTextStyles.headlineMd(
                                              cs.onSurface,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            app.packageId,
                                            style: AppTextStyles.monoSm(
                                              cs.onSurfaceVariant,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            '${app.latestVersion} · ${app.sizeMb.toStringAsFixed(1)} MB · ${app.updatedAgo}',
                                            style: AppTextStyles.bodySm(
                                              cs.onSurfaceVariant,
                                              tabular: true,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppTokens.gutterLg),
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: FilledButton(
                                        onPressed: () =>
                                            _installApp(context, app),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: btnBg,
                                          foregroundColor: btnFg,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: AppTokens.gutterMd,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              AppTokens.radiusDefault,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          btnText,
                                          style: AppTextStyles.labelLg(btnFg),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppTokens.gutterSm),
                                    Expanded(
                                      flex: 2,
                                      child: OutlinedButton.icon(
                                        onPressed: () =>
                                            _shareApp(context, app),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: cs.onSurface,
                                          side: BorderSide(
                                            color: cs.outlineVariant,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: AppTokens.gutterMd,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              AppTokens.radiusDefault,
                                            ),
                                          ),
                                        ),
                                        icon: const Icon(
                                          Icons.share_rounded,
                                          size: 17,
                                        ),
                                        label: Text(
                                          'Share',
                                          style:
                                              AppTextStyles.labelMd(cs.onSurface),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.gutterLg),

                    if (hasUrl) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.pageMargin,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(AppTokens.gutterLg),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerLowest,
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusMd),
                            border: Border.all(color: cs.outlineVariant),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.link_rounded,
                                color: cs.primary,
                                size: 22,
                              ),
                              const SizedBox(width: AppTokens.gutterMd),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Direct HTTPS Download Link',
                                      style: AppTextStyles.labelLg(cs.onSurface),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      app.downloadUrl!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.monoSm(
                                        cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => _shareApp(context, app),
                                icon: Icon(
                                  Icons.copy_rounded,
                                  color: cs.primary,
                                  size: 20,
                                ),
                                tooltip: 'Copy & Share URL',
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppTokens.gutterLg),
                    ],

                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.pageMargin,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(AppTokens.gutterLg),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerLowest,
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusMd),
                          border: Border.all(color: cs.outlineVariant),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "What's New",
                              style: AppTextStyles.titleMd(cs.onSurface),
                            ),
                            const SizedBox(height: AppTokens.gutterSm),
                            Text(
                              app.changelog,
                              style: AppTextStyles.bodyMd(cs.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTokens.gutterLg),

                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.pageMargin,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(AppTokens.gutterLg),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerLowest,
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusMd),
                          border: Border.all(color: cs.outlineVariant),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Package Info',
                              style: AppTextStyles.titleMd(cs.onSurface),
                            ),
                            const SizedBox(height: AppTokens.gutterMd),
                            _MetaRow('Package ID', app.packageId, mono: true),
                            const Divider(height: 20),
                            _MetaRow(
                              'Installed',
                              app.installedVersion ?? 'Not installed',
                              mono: true,
                            ),
                            const Divider(height: 20),
                            _MetaRow(
                              'SDK',
                              '${app.minSdk} · Target ${app.targetSdk}',
                            ),
                            const Divider(height: 20),
                            _MetaRow('SHA-256', app.sha256Short, mono: true),
                          ],
                        ),
                      ),
                    ),
                    if (app.permissions.isNotEmpty) ...[
                      const SizedBox(height: AppTokens.gutterLg),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.pageMargin,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(AppTokens.gutterLg),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerLowest,
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusMd),
                            border: Border.all(color: cs.outlineVariant),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Permissions (${app.permissions.length})',
                                style: AppTextStyles.titleMd(cs.onSurface),
                              ),
                              const SizedBox(height: AppTokens.gutterSm),
                              Wrap(
                                spacing: AppTokens.gutterSm,
                                runSpacing: AppTokens.gutterSm,
                                children: app.permissions
                                    .map(
                                      (perm) => Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppTokens.gutterSm,
                                          vertical: AppTokens.gutterXs,
                                        ),
                                        decoration: BoxDecoration(
                                          color: cs.surfaceContainerLow,
                                          borderRadius: BorderRadius.circular(
                                            AppTokens.radiusSm,
                                          ),
                                          border: Border.all(
                                            color: cs.outlineVariant,
                                          ),
                                        ),
                                        child: Text(
                                          perm,
                                          style: AppTextStyles.monoSm(
                                            cs.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppTokens.gutterLg),

                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.pageMargin,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cloud Build History',
                            style: AppTextStyles.titleMd(cs.onSurface),
                          ),
                          const SizedBox(height: AppTokens.gutterSm),
                          ...app.builds.map(
                            (b) => Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppTokens.gutterSm,
                              ),
                              child: Container(
                                padding:
                                    const EdgeInsets.all(AppTokens.gutterMd),
                                decoration: BoxDecoration(
                                  color: cs.surfaceContainerLowest,
                                  borderRadius: BorderRadius.circular(
                                    AppTokens.radiusMd,
                                  ),
                                  border: Border.all(color: cs.outlineVariant),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.history_rounded,
                                      size: 20,
                                      color: cs.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: AppTokens.gutterMd),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${b.version} (Build #${b.buildNumber})',
                                            style: AppTextStyles.monoMd(
                                              cs.onSurface,
                                            ),
                                          ),
                                          Text(
                                            '${b.sizeMb.toStringAsFixed(1)} MB · ${b.releasedAgo}',
                                            style: AppTextStyles.bodySm(
                                              cs.onSurfaceVariant,
                                              tabular: true,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if ((b.downloadUrl ?? '').isNotEmpty) ...[
                                      IconButton(
                                        onPressed: () async {
                                          final msg = await shareVaultApp(
                                            title: '${app.name} (${b.version})',
                                            text:
                                                '${app.name} ${b.version} · ${app.packageId}',
                                            url: b.downloadUrl,
                                            fileName: b.fileName ??
                                                '${app.packageId}-${b.version}.apk',
                                          );
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(msg),
                                                behavior:
                                                    SnackBarBehavior.floating,
                                              ),
                                            );
                                          }
                                        },
                                        icon: Icon(
                                          Icons.share_rounded,
                                          color: cs.onSurfaceVariant,
                                          size: 20,
                                        ),
                                        tooltip: 'Share build link',
                                      ),
                                      IconButton(
                                        onPressed: () => _installApp(
                                          context,
                                          app,
                                          customUrl: b.downloadUrl,
                                          customVersion: b.version,
                                          customFileName: b.fileName ??
                                              '${app.packageId}-${b.version}.apk',
                                        ),
                                        icon: Icon(
                                          Icons.install_mobile_rounded,
                                          color: cs.primary,
                                        ),
                                        tooltip: 'Install this build',
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow(this.label, this.value, {this.mono = false});

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.bodySm(cs.onSurfaceVariant)),
        const SizedBox(width: AppTokens.gutterMd),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: mono
                ? AppTextStyles.monoSm(cs.onSurface)
                : AppTextStyles.labelMd(cs.onSurface),
          ),
        ),
      ],
    );
  }
}
