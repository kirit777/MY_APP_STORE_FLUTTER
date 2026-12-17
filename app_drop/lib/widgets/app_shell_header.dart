import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppVaultHeader extends StatelessWidget {
  const AppVaultHeader({super.key, this.isCloudConnected = true});

  final bool isCloudConnected;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final sem = context.sem;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(
          bottom: BorderSide(color: cs.outlineVariant, width: 1),
        ),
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
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  ),
                  child: Icon(
                    Icons.widgets_rounded,
                    color: cs.onPrimary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppTokens.gutterSm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('AppVault', style: AppTextStyles.titleMd(cs.onSurface)),
                    Text(
                      'Personal Android Store',
                      style: AppTextStyles.labelSm(cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.gutterSm,
                vertical: AppTokens.gutterXs,
              ),
              decoration: BoxDecoration(
                color: isCloudConnected
                    ? sem.successContainer
                    : sem.warningContainer,
                borderRadius: BorderRadius.circular(AppTokens.radiusFull),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isCloudConnected
                        ? Icons.cloud_done_rounded
                        : Icons.cloud_off_rounded,
                    size: 14,
                    color: isCloudConnected
                        ? sem.onSuccessContainer
                        : sem.onWarningContainer,
                  ),
                  const SizedBox(width: AppTokens.gutterXs),
                  Text(
                    isCloudConnected ? 'Cloud Sync' : 'Offline',
                    style: AppTextStyles.labelSm(
                      isCloudConnected
                          ? sem.onSuccessContainer
                          : sem.onWarningContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppIconBadge extends StatelessWidget {
  const AppIconBadge({
    super.key,
    required this.icon,
    required this.accentColor,
    this.iconBytes,
    this.iconUrl,
    this.size = 56,
    this.borderColor,
  });

  final IconData icon;
  final Color accentColor;
  final Uint8List? iconBytes;
  final String? iconUrl;
  final double size;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final hasMemoryImage = iconBytes != null && iconBytes!.isNotEmpty;
    final hasNetworkImage = iconUrl != null && iconUrl!.isNotEmpty;

    Widget child;
    if (hasMemoryImage) {
      child = Image.memory(
        iconBytes!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Icon(
          icon,
          color: cs.primary,
          size: size * 0.5,
        ),
      );
    } else if (hasNetworkImage) {
      child = Image.network(
        iconUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Icon(
          icon,
          color: cs.primary,
          size: size * 0.5,
        ),
      );
    } else {
      child = Icon(
        icon,
        color: Colors.white,
        size: size * 0.5,
      );
    }

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: (hasMemoryImage || hasNetworkImage)
            ? cs.surfaceContainerLowest
            : accentColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: borderColor ?? cs.outlineVariant),
      ),
      child: child,
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.icon,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.gutterSm,
        vertical: AppTokens.gutterXs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: textColor),
            const SizedBox(width: AppTokens.gutterXs),
          ],
          Text(label, style: AppTextStyles.labelSm(textColor)),
        ],
      ),
    );
  }
}
