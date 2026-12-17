import 'package:flutter/material.dart';
import '../models/vault_app.dart';
import '../services/web_drop_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/apk_install_sheet.dart';
import '../widgets/app_shell_header.dart';

class UpdatesSettingsScreen extends StatelessWidget {
  const UpdatesSettingsScreen({super.key, required this.controller});

  final VaultStoreController controller;

  Future<void> _installPending(BuildContext context, VaultApp app) async {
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to download ${app.name} update'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }
    await controller.installOrUpdateApp(app.id);
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final sem = context.sem;
    final pending = controller.pendingUpdates;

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
              Container(
                padding: const EdgeInsets.all(AppTokens.gutterXl),
                decoration: BoxDecoration(
                  color: cs.primary,
                  borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Vault Storage · Online',
                          style: AppTextStyles.labelSm(cs.onPrimaryContainer),
                        ),
                        const SizedBox(height: AppTokens.gutterXs),
                        Text(
                          '${controller.totalStorageMb.toStringAsFixed(1)} MB used',
                          style: AppTextStyles.headlineMd(
                            cs.onPrimary,
                            tabular: true,
                          ),
                        ),
                        const SizedBox(height: AppTokens.gutterXs),
                        Text(
                          '${controller.totalAppsCount} apps · ${controller.totalArchivedBuilds} stored APK builds',
                          style: AppTextStyles.bodySm(
                            cs.onPrimaryContainer,
                            tabular: true,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: cs.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.cloud_done_rounded,
                        color: cs.onPrimaryContainer,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.gutterXl),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pending Updates',
                        style: AppTextStyles.headlineMd(cs.onSurface),
                      ),
                      Text(
                        pending.isEmpty
                            ? 'No pending updates'
                            : '${pending.length} apps ready to install',
                        style: AppTextStyles.bodySm(
                          cs.onSurfaceVariant,
                          tabular: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.gutterMd),

              if (pending.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppTokens.gutterLg),
                  decoration: BoxDecoration(
                    color: sem.successContainer,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: sem.onSuccessContainer,
                      ),
                      const SizedBox(width: AppTokens.gutterMd),
                      Text(
                        'All apps in AppVault are up to date.',
                        style: AppTextStyles.bodyMd(sem.onSuccessContainer),
                      ),
                    ],
                  ),
                )
              else
                ...pending.map(
                  (app) => Padding(
                    padding: const EdgeInsets.only(bottom: AppTokens.gutterSm),
                    child: Container(
                      padding: const EdgeInsets.all(AppTokens.gutterLg),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                        border: Border.all(color: cs.outlineVariant),
                      ),
                      child: Row(
                        children: [
                          AppIconBadge(
                            icon: app.icon,
                            accentColor: app.accentColor,
                            iconBytes: app.iconBytes,
                            iconUrl: app.iconUrl,
                            size: 48,
                          ),
                          const SizedBox(width: AppTokens.gutterMd),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  app.name,
                                  style: AppTextStyles.titleMd(cs.onSurface),
                                ),
                                Text(
                                  '${app.installedVersion ?? "New"} → ${app.latestVersion} · ${app.sizeMb.toStringAsFixed(1)} MB',
                                  style: AppTextStyles.monoSm(
                                    cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppTokens.gutterSm),
                          FilledButton(
                            onPressed: () => _installPending(context, app),
                            style: FilledButton.styleFrom(
                              backgroundColor: cs.secondary,
                              foregroundColor: cs.onSecondary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTokens.gutterMd,
                                vertical: AppTokens.gutterSm,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppTokens.radiusDefault,
                                ),
                              ),
                            ),
                            child: Text(
                              'Update',
                              style: AppTextStyles.labelMd(cs.onSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              const SizedBox(height: AppTokens.gutterXl),

              Text(
                'Vault Settings',
                style: AppTextStyles.headlineMd(cs.onSurface),
              ),
              const SizedBox(height: AppTokens.gutterMd),
              Container(
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: Column(
                  children: [
                    SwitchListTile(
                      value: controller.themeMode == ThemeMode.dark,
                      onChanged: (isDark) => controller.setThemeMode(
                        isDark ? ThemeMode.dark : ThemeMode.light,
                      ),
                      title: Text(
                        'Dark Vault Theme',
                        style: AppTextStyles.labelLg(cs.onSurface),
                      ),
                      subtitle: Text(
                        'Switch between Forest Light and Obsidian Mint',
                        style: AppTextStyles.bodySm(cs.onSurfaceVariant),
                      ),
                      activeThumbColor: cs.primary,
                    ),
                    const Divider(),
                    SwitchListTile(
                      value: controller.verifySignatures,
                      onChanged: controller.toggleVerifySignatures,
                      title: Text(
                        'Verify APK Signatures',
                        style: AppTextStyles.labelLg(cs.onSurface),
                      ),
                      subtitle: Text(
                        'Block mismatched keystores before installing',
                        style: AppTextStyles.bodySm(cs.onSurfaceVariant),
                      ),
                      activeThumbColor: cs.primary,
                    ),
                    const Divider(),
                    SwitchListTile(
                      value: controller.archiveOldBuilds,
                      onChanged: controller.toggleArchiveOldBuilds,
                      title: Text(
                        'Archive Previous Builds',
                        style: AppTextStyles.labelLg(cs.onSurface),
                      ),
                      subtitle: Text(
                        'Keep older APK versions for quick rollback',
                        style: AppTextStyles.bodySm(cs.onSurfaceVariant),
                      ),
                      activeThumbColor: cs.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
