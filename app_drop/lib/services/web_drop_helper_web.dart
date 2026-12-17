import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

typedef OnWebFileDropped = void Function(String fileName, Uint8List bytes);
typedef OnWebDragHover = void Function(bool isHovering);

enum ApkActionOutcome {
  installing,
  permissionRequired,
  downloaded,
  failed,
}

class WebApkDropController {
  JSFunction? _dragOverListener;
  JSFunction? _dragLeaveListener;
  JSFunction? _dropListener;

  void attach({
    required OnWebFileDropped onFileDropped,
    required OnWebDragHover onDragHover,
  }) {
    detach();

    _dragOverListener = ((web.Event event) {
      event.preventDefault();
      onDragHover(true);
    }).toJS;

    _dragLeaveListener = ((web.Event event) {
      final dragEvent = event as web.DragEvent;
      if (dragEvent.relatedTarget == null) {
        onDragHover(false);
      }
    }).toJS;

    _dropListener = ((web.Event event) {
      event.preventDefault();
      onDragHover(false);
      final dragEvent = event as web.DragEvent;
      final files = dragEvent.dataTransfer?.files;
      if (files == null || files.length == 0) return;

      final file = files.item(0);
      if (file == null) return;

      final reader = web.FileReader();
      reader.onloadend = ((web.Event _) {
        final result = reader.result;
        if (result != null) {
          final buffer = (result as JSArrayBuffer).toDart;
          onFileDropped(file.name, buffer.asUint8List());
        }
      }).toJS;
      reader.readAsArrayBuffer(file);
    }).toJS;

    web.window.addEventListener('dragover', _dragOverListener);
    web.window.addEventListener('dragleave', _dragLeaveListener);
    web.window.addEventListener('drop', _dropListener);
  }

  void detach() {
    if (_dragOverListener != null) {
      web.window.removeEventListener('dragover', _dragOverListener);
      _dragOverListener = null;
    }
    if (_dragLeaveListener != null) {
      web.window.removeEventListener('dragleave', _dragLeaveListener);
      _dragLeaveListener = null;
    }
    if (_dropListener != null) {
      web.window.removeEventListener('drop', _dropListener);
      _dropListener = null;
    }
  }
}

bool downloadApkBytesOnWeb(Uint8List bytes, String fileName) {
  final blob = web.Blob([bytes.toJS].toJS);
  final url = web.URL.createObjectURL(blob);
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = fileName;
  anchor.click();
  web.URL.revokeObjectURL(url);
  return true;
}

Future<bool> openDownloadUrl(String url, {String? fileName}) async {
  final cleanUrl = url.trim();
  if (cleanUrl.isEmpty) return false;
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = cleanUrl
    ..target = '_blank'
    ..rel = 'noopener noreferrer';
  if (fileName != null && fileName.isNotEmpty) {
    anchor.download = fileName;
  }
  anchor.click();
  return true;
}

Future<ApkActionOutcome> installOrDownloadApk({
  required String url,
  Uint8List? apkBytes,
  required String fileName,
  void Function(double progress)? onProgress,
}) async {
  onProgress?.call(0.5);
  if (url.trim().isNotEmpty) {
    await openDownloadUrl(url, fileName: fileName);
    onProgress?.call(1.0);
    return ApkActionOutcome.downloaded;
  }
  if (apkBytes != null && apkBytes.isNotEmpty) {
    downloadApkBytesOnWeb(apkBytes, fileName);
    onProgress?.call(1.0);
    return ApkActionOutcome.downloaded;
  }
  return ApkActionOutcome.failed;
}

Future<void> _copyToClipboard(String value) async {
  try {
    await web.window.navigator.clipboard.writeText(value).toDart;
  } catch (_) {}
}

Future<String> shareVaultApp({
  required String title,
  required String text,
  String? url,
  Uint8List? apkBytes,
  required String fileName,
}) async {
  final navObj = web.window.navigator as JSObject;
  final hasShare = navObj.has('share');
  final hasCanShare = navObj.has('canShare');
  final cleanUrl = url?.trim() ?? '';

  if (cleanUrl.isNotEmpty) {
    await _copyToClipboard(cleanUrl);
    if (hasShare) {
      try {
        await web.window.navigator
            .share(web.ShareData(title: title, text: text, url: cleanUrl))
            .toDart;
        return 'Shared app download link';
      } catch (_) {
        return 'Download URL copied to clipboard';
      }
    }
    return 'Download URL copied to clipboard';
  }

  if (apkBytes != null && apkBytes.isNotEmpty) {
    final jsFile = web.File(
      [apkBytes.toJS].toJS,
      fileName,
      web.FilePropertyBag(type: 'application/vnd.android.package-archive'),
    );
    final fileShareData = web.ShareData(
      title: title,
      text: text,
      files: [jsFile].toJS,
    );

    if (hasShare &&
        hasCanShare &&
        web.window.navigator.canShare(fileShareData)) {
      try {
        await web.window.navigator.share(fileShareData).toDart;
        return 'Shared $fileName';
      } catch (_) {}
    }

    downloadApkBytesOnWeb(apkBytes, fileName);
    await _copyToClipboard('$title\n$text');
    return 'Downloaded $fileName & copied details';
  }

  await _copyToClipboard('$title\n$text');
  return 'Copied app details to clipboard';
}
