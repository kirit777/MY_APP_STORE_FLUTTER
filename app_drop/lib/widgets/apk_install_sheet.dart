import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/web_drop_helper.dart';
import '../theme/app_theme.dart';

Future<ApkActionOutcome> runApkInstallFlow({
  required BuildContext context,
  required String appName,
  required String version,
  required String url,
  Uint8List? apkBytes,
  required String fileName,
}) async {
  if (kIsWeb) {
    return installOrDownloadApk(
      url: url,
      apkBytes: apkBytes,
      fileName: fileName,
    );
  }

  final progressNotifier = ValueNotifier<double>(0.0);
  var dialogOpen = true;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      final cs = ctx.cs;
      return PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: cs.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          ),
          title: Text(
            'Installing $appName',
            style: AppTextStyles.titleMd(cs.onSurface),
          ),
          content: ValueListenableBuilder<double>(
            valueListenable: progressNotifier,
            builder: (_, value, _) {
              final pct = (value * 100).toInt();
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value >= 1.0
                        ? 'Opening Android installer popup...'
                        : 'Fetching $version package... $pct%',
                    style: AppTextStyles.bodySm(
                      cs.onSurfaceVariant,
                      tabular: true,
                    ),
                  ),
                  const SizedBox(height: AppTokens.gutterMd),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                    child: LinearProgressIndicator(
                      value: value > 0 ? value : null,
                      minHeight: 8,
                      backgroundColor: cs.surfaceContainerHigh,
                      color: cs.primary,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      );
    },
  ).then((_) => dialogOpen = false);

  ApkActionOutcome outcome = ApkActionOutcome.failed;
  try {
    outcome = await installOrDownloadApk(
      url: url,
      apkBytes: apkBytes,
      fileName: fileName,
      onProgress: (p) => progressNotifier.value = p,
    );
  } catch (_) {
    outcome = ApkActionOutcome.failed;
  } finally {
    if (dialogOpen && context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
    progressNotifier.dispose();
  }

  return outcome;
}
