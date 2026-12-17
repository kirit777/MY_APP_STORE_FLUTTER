import 'dart:io';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';

typedef OnWebFileDropped = void Function(String fileName, Uint8List bytes);
typedef OnWebDragHover = void Function(bool isHovering);

enum ApkActionOutcome {
  installing,
  permissionRequired,
  downloaded,
  failed,
}

const MethodChannel _installerChannel = MethodChannel('appvault/installer');

class WebApkDropController {
  void attach({
    required OnWebFileDropped onFileDropped,
    required OnWebDragHover onDragHover,
  }) {}

  void detach() {}
}

bool downloadApkBytesOnWeb(Uint8List bytes, String fileName) => false;

Future<ApkActionOutcome> installOrDownloadApk({
  required String url,
  Uint8List? apkBytes,
  required String fileName,
  void Function(double progress)? onProgress,
}) async {
  if (!Platform.isAndroid) {
    return ApkActionOutcome.failed;
  }

  final cacheDirPath =
      await _installerChannel.invokeMethod<String>('getCacheDir');
  if (cacheDirPath == null || cacheDirPath.isEmpty) {
    return ApkActionOutcome.failed;
  }

  final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  final dir = Directory(cacheDirPath);
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  final outFile = File('${dir.path}/$safeName');

  if (apkBytes != null && apkBytes.isNotEmpty) {
    onProgress?.call(0.5);
    await outFile.writeAsBytes(apkBytes, flush: true);
    onProgress?.call(1.0);
  } else {
    final cleanUrl = url.trim();
    if (cleanUrl.isEmpty) return ApkActionOutcome.failed;

    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(cleanUrl));
      final response = await client.send(request);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return ApkActionOutcome.failed;
      }

      final totalBytes = response.contentLength ?? 0;
      var receivedBytes = 0;
      final sink = outFile.openWrite();

      await for (final chunk in response.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        if (totalBytes > 0) {
          onProgress?.call((receivedBytes / totalBytes).clamp(0.0, 0.99));
        }
      }

      await sink.flush();
      await sink.close();
      onProgress?.call(1.0);
    } finally {
      client.close();
    }
  }

  // Verify the downloaded file is a valid APK archive (starts with PK\x03\x04)
  if (!await outFile.exists() || await outFile.length() < 4) {
    return ApkActionOutcome.failed;
  }
  final header = await outFile.openRead(0, 4).first;
  if (header.length < 4 ||
      header[0] != 0x50 ||
      header[1] != 0x4B ||
      header[2] != 0x03 ||
      header[3] != 0x04) {
    return ApkActionOutcome.failed;
  }

  final status = await _installerChannel.invokeMethod<String>(
    'installApk',
    {'filePath': outFile.path},
  );

  if (status == 'permission_required') {
    return ApkActionOutcome.permissionRequired;
  }
  if (status == 'installing') {
    return ApkActionOutcome.installing;
  }
  return ApkActionOutcome.failed;
}

Future<String> shareVaultApp({
  required String title,
  required String text,
  String? url,
  Uint8List? apkBytes,
  required String fileName,
}) async {
  final cleanUrl = url?.trim() ?? '';
  if (cleanUrl.isNotEmpty) {
    await SharePlus.instance.share(
      ShareParams(
        subject: title,
        text: '$text\n$cleanUrl',
      ),
    );
    return 'Shared app download link';
  }

  if (apkBytes != null && apkBytes.isNotEmpty) {
    final xFile = XFile.fromData(
      apkBytes,
      name: fileName,
      mimeType: 'application/vnd.android.package-archive',
    );
    await SharePlus.instance.share(
      ShareParams(
        subject: title,
        text: text,
        files: [xFile],
      ),
    );
    return 'Shared $fileName';
  }

  await SharePlus.instance.share(
    ShareParams(subject: title, text: text),
  );
  return 'Shared app details';
}
