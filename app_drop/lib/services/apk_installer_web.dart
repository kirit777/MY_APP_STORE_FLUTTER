import 'package:url_launcher/url_launcher.dart';

Future<String> downloadAndInstallApk({
  required String downloadUrl,
  required String appId,
  required void Function(double progress) onProgress,
}) async {
  onProgress(1.0);
  final uri = Uri.parse(downloadUrl);
  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!launched) {
    throw Exception('Could not open download link in browser.');
  }
  return 'Download started in browser.';
}
