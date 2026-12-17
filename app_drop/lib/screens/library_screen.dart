import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/vault_app.dart';
import '../services/web_drop_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/apk_install_sheet.dart';
import '../widgets/app_shell_header.dart';
import 'app_detail_screen.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({
    super.key,
    required this.controller,
    required this.onNavigateToUpload,
  });

  final VaultStoreController controller;
  final VoidCallback onNavigateToUpload;

  Future<void> _handleShare(BuildContext context, VaultApp app) async {
    final statusMsg = await shareVaultApp(
      title: app.shareTitle,
      text: app.shareSummary,
      url: app.downloadUrl,
      apkBytes: app.apkBytes,
      fileName: app.resolvedFileName,
    );
    if (context.mounted) {
      _toast(context, statusMsg);
    }
  }

  Future<void> _handleInstall(BuildContext context, VaultApp app) async {
    final outcome = await runApkInstallFlow(
      context: context,
      appName: app.name,
      version: app.latestVersion,
      url: app.downloadUrl ?? '',
      apkBytes: app.apkBytes,
      fileName: app.resolvedFileName,
    );

    if (outcome == ApkActionOutcome.failed) {
      if (context.mounted) {
        _toast(context, 'Failed to download ${app.name} APK');
      }
      return;
    }

    if (app.status != AppInstallStatus.installed) {
      await controller.installOrUpdateApp(app.id);
    }

    if (context.mounted) {
      final msg = switch (outcome) {
        ApkActionOutcome.permissionRequired =>
          'Allow "Install unknown apps" for AppVault to continue',
        ApkActionOutcome.installing => 'Android installer opened for ${app.name}',
        _ => 'Downloading ${app.name} ${app.latestVersion}...',
      };
      _toast(context, msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final sem = context.sem;
    final spotlight = controller.spotlightApp;
    final apps = controller.filteredApps;

    return Column(
      children: [
        AppVaultHeader(isCloudConnected: controller.isCloudConnected),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.pageMargin,
              AppTokens.gutterLg,
              AppTokens.pageMargin,
              104,
            ),
            children: [
              if (controller.syncError != null) ...[
                Container(
                  padding: const EdgeInsets.all(AppTokens.gutterMd),
                  decoration: BoxDecoration(
                    color: cs.errorContainer,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline_rounded, color: cs.error),
                      const SizedBox(width: AppTokens.gutterSm),
                      Expanded(
                        child: Text(
                          'Firestore sync error: ${controller.syncError}',
                          style: AppTextStyles.bodySm(cs.onErrorContainer),
                        ),
                      ),
                      TextButton(
                        onPressed: controller.retrySync,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.gutterLg),
              ],

              if (controller.isLoading)
                Container(
                  padding: const EdgeInsets.all(AppTokens.section),
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: cs.onPrimary,
                        ),
                      ),
                      const SizedBox(width: AppTokens.gutterMd),
                      Text(
                        'Syncing apps from Cloud...',
                        style: AppTextStyles.titleMd(cs.onPrimary),
                      ),
                    ],
                  ),
                )
              else if (spotlight != null)
                _SpotlightBanner(
                  app: spotlight,
                  onTapCard: () => _openDetail(context, spotlight.id),
                  onShare: () => _handleShare(context, spotlight),
                  onAction: () => _handleInstall(context, spotlight),
                )
              else
                _EmptyVaultHero(onUploadTap: onNavigateToUpload),
              const SizedBox(height: AppTokens.gutterLg),

              Row(
                children: [
                  Expanded(
                    child: _SummaryCard(
                      label: 'Total Apps',
                      value: '${controller.totalAppsCount}',
                      backgroundColor: cs.surfaceContainerLowest,
                      labelColor: cs.onSurfaceVariant,
                      valueColor: cs.onSurface,
                    ),
                  ),
                  const SizedBox(width: AppTokens.gutterSm),
                  Expanded(
                    child: _SummaryCard(
                      label: 'Installed',
                      value: '${controller.installedTotalCount}',
                      backgroundColor: cs.surfaceContainerLowest,
                      labelColor: cs.onSurfaceVariant,
                      valueColor: sem.success,
                    ),
                  ),
                  const SizedBox(width: AppTokens.gutterSm),
                  Expanded(
                    child: _SummaryCard(
                      label: 'Updates',
                      value: '${controller.updatesCount}',
                      backgroundColor: controller.updatesCount > 0
                          ? sem.warningContainer
                          : cs.surfaceContainerLowest,
                      labelColor: controller.updatesCount > 0
                          ? sem.onWarningContainer
                          : cs.onSurfaceVariant,
                      valueColor: controller.updatesCount > 0
                          ? sem.onWarningContainer
                          : cs.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.gutterLg),

              TextField(
                onChanged: controller.setSearchQuery,
                style: AppTextStyles.bodyMd(cs.onSurface),
                decoration: InputDecoration(
                  hintText: 'Search apps or package ID...',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: cs.onSurfaceVariant,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.gutterLg),

              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChipItem(
                      label: 'All (${controller.totalAppsCount})',
                      selected: controller.activeFilter == 'all',
                      onTap: () => controller.setFilter('all'),
                    ),
                    const SizedBox(width: AppTokens.gutterSm),
                    _FilterChipItem(
                      label: 'Updates (${controller.updatesCount})',
                      selected: controller.activeFilter == 'update',
                      onTap: () => controller.setFilter('update'),
                    ),
                    const SizedBox(width: AppTokens.gutterSm),
                    _FilterChipItem(
                      label: 'Installed (${controller.upToDateInstalledCount})',
                      selected: controller.activeFilter == 'installed',
                      onTap: () => controller.setFilter('installed'),
                    ),
                    const SizedBox(width: AppTokens.gutterSm),
                    _FilterChipItem(
                      label: 'New (${controller.newAppsCount})',
                      selected: controller.activeFilter == 'new',
                      onTap: () => controller.setFilter('new'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.gutterLg),

              if (!controller.isLoading && apps.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppTokens.section),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        controller.totalAppsCount == 0
                            ? Icons.cloud_upload_outlined
                            : Icons.search_off_rounded,
                        color: cs.onSurfaceVariant,
                        size: 28,
                      ),
                      const SizedBox(height: AppTokens.gutterSm),
                      Text(
                        controller.totalAppsCount == 0
                            ? 'No apps in Vault yet'
                            : 'No matching apps found',
                        style: AppTextStyles.titleMd(cs.onSurface),
                      ),
                      const SizedBox(height: AppTokens.gutterXs),
                      Text(
                        controller.totalAppsCount == 0
                            ? 'Upload an APK in the Upload tab to store it online.'
                            : 'Try clearing your search or filter selection.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySm(cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                )
              else if (apps.isNotEmpty)
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: apps.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: AppTokens.gutterMd,
                    mainAxisSpacing: AppTokens.gutterMd,
                    childAspectRatio: 0.78,
                  ),
                  itemBuilder: (context, index) {
                    final app = apps[index];
                    return _AppGridCard(
                      app: app,
                      onTap: () => _openDetail(context, app.id),
                      onShare: () => _handleShare(context, app),
                      onAction: () => _handleInstall(context, app),
                    );
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _openDetail(BuildContext context, String appId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AppDetailScreen(
          controller: controller,
          appId: appId,
        ),
      ),
    );
  }

  void _toast(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }
}

class _EmptyVaultHero extends StatelessWidget {
  const _EmptyVaultHero({required this.onUploadTap});

  final VoidCallback onUploadTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Container(
      padding: const EdgeInsets.all(AppTokens.gutterXl),
      decoration: BoxDecoration(
        color: cs.primary,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusPill(
            label: 'Cloud Vault Ready',
            backgroundColor: cs.primaryContainer,
            textColor: cs.onPrimaryContainer,
          ),
          const SizedBox(height: AppTokens.gutterMd),
          Text(
            'Your Personal Android Store',
            style: AppTextStyles.headlineMd(cs.onPrimary),
          ),
          const SizedBox(height: AppTokens.gutterXs),
          Text(
            'Upload signed APKs once and install them directly on your Android devices.',
            style: AppTextStyles.bodySm(cs.onPrimaryContainer),
          ),
          const SizedBox(height: AppTokens.gutterLg),
          FilledButton.icon(
            onPressed: onUploadTap,
            style: FilledButton.styleFrom(
              backgroundColor: cs.surfaceContainerLowest,
              foregroundColor: cs.primary,
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.gutterLg,
                vertical: AppTokens.gutterSm + 2,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.radiusDefault),
              ),
            ),
            icon: const Icon(Icons.upload_file_rounded, size: 18),
            label: Text(
              'Upload First APK',
              style: AppTextStyles.labelMd(cs.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotlightBanner extends StatelessWidget {
  const _SpotlightBanner({
    required this.app,
    required this.onTapCard,
    required this.onShare,
    required this.onAction,
  });

  final VaultApp app;
  final VoidCallback onTapCard;
  final VoidCallback onShare;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final versionText = app.installedVersion != null &&
            app.installedVersion != app.latestVersion
        ? '${app.installedVersion} → ${app.latestVersion}'
        : app.latestVersion;

    final actionLabel = switch (app.status) {
      AppInstallStatus.update => 'Update',
      AppInstallStatus.newApp => 'Install',
      AppInstallStatus.installed => kIsWeb ? 'Download' : 'Install',
    };

    final actionIcon = switch (app.status) {
      AppInstallStatus.update => Icons.system_update_rounded,
      AppInstallStatus.newApp => Icons.download_rounded,
      AppInstallStatus.installed => Icons.install_mobile_rounded,
    };

    return InkWell(
      onTap: onTapCard,
      borderRadius: BorderRadius.circular(AppTokens.radiusLg),
      child: Container(
        padding: const EdgeInsets.all(AppTokens.gutterXl),
        decoration: BoxDecoration(
          color: cs.primary,
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                StatusPill(
                  label: 'Latest Build · ${app.updatedAgo}',
                  backgroundColor: cs.primaryContainer,
                  textColor: cs.onPrimaryContainer,
                ),
                Text(
                  versionText,
                  style: AppTextStyles.monoSm(cs.onPrimaryContainer),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.gutterMd),
            Row(
              children: [
                AppIconBadge(
                  icon: app.icon,
                  accentColor: app.accentColor,
                  iconBytes: app.iconBytes,
                  iconUrl: app.iconUrl,
                  size: 64,
                  borderColor: cs.primaryContainer,
                ),
                const SizedBox(width: AppTokens.gutterMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.name,
                        style: AppTextStyles.headlineMd(cs.onPrimary),
                      ),
                      const SizedBox(height: AppTokens.gutterXs),
                      Text(
                        app.changelog,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySm(cs.onPrimaryContainer),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.gutterMd),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    '${app.sizeMb.toStringAsFixed(1)} MB · Direct Install',
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.monoSm(cs.onPrimaryContainer),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: onShare,
                      tooltip: 'Share App Link',
                      style: IconButton.styleFrom(
                        backgroundColor: cs.primaryContainer,
                        foregroundColor: cs.onPrimaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusDefault),
                        ),
                      ),
                      icon: const Icon(Icons.share_rounded, size: 18),
                    ),
                    const SizedBox(width: AppTokens.gutterSm),
                    FilledButton.icon(
                      onPressed: onAction,
                      style: FilledButton.styleFrom(
                        backgroundColor: cs.surfaceContainerLowest,
                        foregroundColor: cs.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.gutterMd,
                          vertical: AppTokens.gutterSm,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusDefault),
                        ),
                      ),
                      icon: Icon(actionIcon, size: 16),
                      label: Text(
                        actionLabel,
                        style: AppTextStyles.labelMd(cs.primary),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.backgroundColor,
    required this.labelColor,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color backgroundColor;
  final Color labelColor;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Container(
      padding: const EdgeInsets.all(AppTokens.gutterMd),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.labelSm(labelColor)),
          const SizedBox(height: AppTokens.gutterXs),
          Text(
            value,
            style: AppTextStyles.headlineMd(valueColor, tabular: true),
          ),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.radiusFull),
      child: AnimatedContainer(
        duration: AppTokens.stateChange,
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.gutterMd,
          vertical: AppTokens.gutterSm,
        ),
        decoration: BoxDecoration(
          color: selected ? cs.primary : cs.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppTokens.radiusFull),
          border: selected ? null : Border.all(color: cs.outlineVariant),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelMd(
            selected ? cs.onPrimary : cs.onSurfaceVariant,
            tabular: true,
          ),
        ),
      ),
    );
  }
}

class _AppGridCard extends StatelessWidget {
  const _AppGridCard({
    required this.app,
    required this.onTap,
    required this.onShare,
    required this.onAction,
  });

  final VaultApp app;
  final VoidCallback onTap;
  final VoidCallback onShare;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final sem = context.sem;

    final (pillLabel, pillBg, pillFg) = switch (app.status) {
      AppInstallStatus.update => (
          'Update',
          sem.warningContainer,
          sem.onWarningContainer,
        ),
      AppInstallStatus.newApp => (
          'New',
          cs.surfaceContainer,
          cs.onSurfaceVariant,
        ),
      AppInstallStatus.installed => (
          'Installed',
          sem.successContainer,
          sem.onSuccessContainer,
        ),
    };

    final (btnLabel, btnIcon, btnBg, btnFg, outlined) = switch (app.status) {
      AppInstallStatus.update => (
          'Update',
          Icons.system_update_rounded,
          cs.secondary,
          cs.onSecondary,
          false,
        ),
      AppInstallStatus.newApp => (
          'Install',
          Icons.install_mobile_rounded,
          cs.primary,
          cs.onPrimary,
          false,
        ),
      AppInstallStatus.installed => (
          kIsWeb ? 'APK' : 'Install',
          kIsWeb ? Icons.download_rounded : Icons.install_mobile_rounded,
          cs.surfaceContainerLowest,
          cs.onSurface,
          true,
        ),
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      child: Container(
        padding: const EdgeInsets.all(AppTokens.gutterLg),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AppIconBadge(
                      icon: app.icon,
                      accentColor: app.accentColor,
                      iconBytes: app.iconBytes,
                      iconUrl: app.iconUrl,
                      size: 52,
                    ),
                    StatusPill(
                      label: pillLabel,
                      backgroundColor: pillBg,
                      textColor: pillFg,
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.gutterSm),
                Text(
                  app.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMd(cs.onSurface),
                ),
                const SizedBox(height: 2),
                Text(
                  '${app.latestVersion} · ${app.sizeMb.toStringAsFixed(1)} MB',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.monoSm(cs.onSurfaceVariant),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onAction,
                    style: FilledButton.styleFrom(
                      backgroundColor: btnBg,
                      foregroundColor: btnFg,
                      side: outlined ? BorderSide(color: cs.outlineVariant) : null,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.gutterSm,
                        vertical: AppTokens.gutterSm,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppTokens.radiusDefault),
                      ),
                    ),
                    icon: Icon(btnIcon, size: 15),
                    label: Text(btnLabel, style: AppTextStyles.labelMd(btnFg)),
                  ),
                ),
                const SizedBox(width: AppTokens.gutterXs + 2),
                SizedBox(
                  width: 38,
                  height: 38,
                  child: OutlinedButton(
                    onPressed: onShare,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      side: BorderSide(color: cs.outlineVariant),
                      foregroundColor: cs.onSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppTokens.radiusDefault),
                      ),
                    ),
                    child: const Icon(Icons.share_rounded, size: 16),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
