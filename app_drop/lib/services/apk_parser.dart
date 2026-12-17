import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';

class ParsedApkInfo {
  const ParsedApkInfo({
    required this.fileName,
    required this.appName,
    required this.packageId,
    required this.versionName,
    required this.versionCode,
    required this.minSdk,
    required this.targetSdk,
    required this.sizeMb,
    required this.sha256Short,
    required this.permissions,
    this.iconBytes,
  });

  final String fileName;
  final String appName;
  final String packageId;
  final String versionName;
  final int versionCode;
  final String minSdk;
  final String targetSdk;
  final double sizeMb;
  final String sha256Short;
  final List<String> permissions;
  final Uint8List? iconBytes;
}

class ApkParser {
  static ParsedApkInfo parse(Uint8List apkBytes, String fileName) {
    final sizeMb = (apkBytes.length / (1024 * 1024)).clamp(0.1, 9999.0);
    final digest = sha256.convert(apkBytes).toString().toUpperCase();
    final pairs = <String>[];
    for (var i = 0; i + 2 <= digest.length; i += 2) {
      pairs.add(digest.substring(i, i + 2));
    }
    final shaShort = pairs.length >= 8
        ? '${pairs.take(4).join(':')}...${pairs.skip(pairs.length - 2).join(':')}'
        : digest;

    final archive = ZipDecoder().decodeBytes(apkBytes);

    Uint8List? manifestBytes;
    Uint8List? resourcesBytes;
    final zipEntries = <String, ArchiveFile>{};

    for (final entry in archive) {
      if (!entry.isFile) continue;
      zipEntries[entry.name] = entry;
      if (entry.name == 'AndroidManifest.xml') {
        manifestBytes = Uint8List.fromList(entry.content);
      } else if (entry.name == 'resources.arsc') {
        resourcesBytes = Uint8List.fromList(entry.content);
      }
    }

    final resourceStrings = resourcesBytes != null
        ? _parseResourcesArsc(resourcesBytes)
        : const <int, String>{};

    String packageId = '';
    String versionName = '1.0.0';
    int versionCode = 1;
    int? minSdkInt;
    int? targetSdkInt;
    String? rawLabel;
    int? labelResId;
    String? rawIconPath;
    int? iconResId;
    final permissions = <String>[];

    if (manifestBytes != null) {
      final parsed = _parseBinaryManifest(
        manifestBytes,
        resourceStrings,
      );
      packageId = parsed.packageId;
      versionName = parsed.versionName;
      versionCode = parsed.versionCode;
      minSdkInt = parsed.minSdk;
      targetSdkInt = parsed.targetSdk;
      rawLabel = parsed.label;
      labelResId = parsed.labelResId;
      rawIconPath = parsed.iconPath;
      iconResId = parsed.iconResId;
      permissions.addAll(parsed.permissions);
    }

    if (packageId.isEmpty) {
      final base = fileName
          .replaceAll(RegExp(r'\.(apk|aab)$', caseSensitive: false), '')
          .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '.')
          .toLowerCase();
      packageId = base.contains('.') ? base : 'com.vault.$base';
    }

    String resolvedLabel = (rawLabel ?? '').trim();
    if (resolvedLabel.isEmpty && labelResId != null) {
      resolvedLabel = (resourceStrings[labelResId] ?? '').trim();
    }
    if (resolvedLabel.isEmpty || resolvedLabel.startsWith('@')) {
      final lastSegment = packageId.split('.').last;
      resolvedLabel = lastSegment.isEmpty
          ? 'Android App'
          : '${lastSegment[0].toUpperCase()}${lastSegment.substring(1)}';
    }

    String? iconArchivePath = rawIconPath;
    if ((iconArchivePath == null || !iconArchivePath.startsWith('res/')) &&
        iconResId != null) {
      iconArchivePath = resourceStrings[iconResId];
    }

    Uint8List? iconBytes;
    if (iconArchivePath != null && zipEntries.containsKey(iconArchivePath)) {
      final candidate = Uint8List.fromList(zipEntries[iconArchivePath]!.content);
      if (_isRasterImage(candidate)) {
        iconBytes = candidate;
      }
    }
    iconBytes ??= _findFallbackLauncherIcon(zipEntries);

    final formattedVersion =
        versionName.startsWith('v') ? versionName : 'v$versionName';

    return ParsedApkInfo(
      fileName: fileName,
      appName: resolvedLabel,
      packageId: packageId,
      versionName: formattedVersion,
      versionCode: versionCode,
      minSdk: minSdkInt != null ? _sdkLabel(minSdkInt) : 'Android 7.0 (API 24)',
      targetSdk: targetSdkInt != null ? 'API $targetSdkInt' : 'API 35',
      sizeMb: sizeMb,
      sha256Short: shaShort,
      permissions: permissions,
      iconBytes: iconBytes,
    );
  }

  static bool _isRasterImage(Uint8List bytes) {
    if (bytes.length < 12) return false;
    if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return true;
    }
    if (bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return true;
    }
    return false;
  }

  static Uint8List? _findFallbackLauncherIcon(
    Map<String, ArchiveFile> entries,
  ) {
    ArchiveFile? best;
    for (final entry in entries.values) {
      final lower = entry.name.toLowerCase();
      if (!lower.startsWith('res/')) continue;
      if (!lower.endsWith('.png') && !lower.endsWith('.webp')) continue;
      if (lower.contains('ic_launcher') && !lower.contains('round')) {
        if (best == null || entry.size > best.size) {
          best = entry;
        }
      }
    }
    if (best == null) return null;
    final bytes = Uint8List.fromList(best.content);
    return _isRasterImage(bytes) ? bytes : null;
  }

  static String _sdkLabel(int api) {
    const names = <int, String>{
      21: 'Android 5.0',
      23: 'Android 6.0',
      24: 'Android 7.0',
      26: 'Android 8.0',
      28: 'Android 9',
      29: 'Android 10',
      30: 'Android 11',
      31: 'Android 12',
      33: 'Android 13',
      34: 'Android 14',
      35: 'Android 15',
      36: 'Android 16',
    };
    final os = names[api];
    return os != null ? '$os (API $api)' : 'API $api';
  }

  static _ManifestResult _parseBinaryManifest(
    Uint8List bytes,
    Map<int, String> resourceStrings,
  ) {
    final bd = ByteData.sublistView(bytes);
    if (bytes.length < 8) return const _ManifestResult();

    final headerSize = bd.getUint16(2, Endian.little);
    var offset = headerSize;

    var strings = const <String>[];
    var resourceIds = const <int>[];

    String packageId = '';
    String versionName = '1.0.0';
    int versionCode = 1;
    int? minSdk;
    int? targetSdk;
    String? label;
    int? labelResId;
    String? iconPath;
    int? iconResId;
    final permissions = <String>[];

    while (offset + 8 <= bytes.length) {
      final chunkType = bd.getUint16(offset, Endian.little);
      final chunkHeaderSize = bd.getUint16(offset + 2, Endian.little);
      final chunkSize = bd.getUint32(offset + 4, Endian.little);
      if (chunkSize < 8 || offset + chunkSize > bytes.length) break;

      if (chunkType == 0x0001) {
        strings = _readStringPool(bytes, bd, offset);
      } else if (chunkType == 0x0180) {
        final count = (chunkSize - chunkHeaderSize) ~/ 4;
        final ids = <int>[];
        for (var i = 0; i < count; i++) {
          ids.add(bd.getUint32(offset + chunkHeaderSize + i * 4, Endian.little));
        }
        resourceIds = ids;
      } else if (chunkType == 0x0102 && offset + 36 <= bytes.length) {
        final nameIdx = bd.getInt32(offset + 20, Endian.little);
        final tagName =
            (nameIdx >= 0 && nameIdx < strings.length) ? strings[nameIdx] : '';
        final attrStart = bd.getUint16(offset + 24, Endian.little);
        final attrSize = bd.getUint16(offset + 26, Endian.little);
        final attrCount = bd.getUint16(offset + 28, Endian.little);

        var attrPos = offset + 16 + attrStart;
        for (var i = 0; i < attrCount; i++) {
          if (attrPos + 20 > offset + chunkSize) break;
          final attrNameIdx = bd.getInt32(attrPos + 4, Endian.little);
          final rawValIdx = bd.getInt32(attrPos + 8, Endian.little);
          final dataType = bd.getUint8(attrPos + 15);
          final data = bd.getUint32(attrPos + 16, Endian.little);

          final attrName = (attrNameIdx >= 0 && attrNameIdx < strings.length)
              ? strings[attrNameIdx]
              : '';
          final attrResId =
              (attrNameIdx >= 0 && attrNameIdx < resourceIds.length)
                  ? resourceIds[attrNameIdx]
                  : 0;

          String? strVal;
          if (rawValIdx >= 0 && rawValIdx < strings.length) {
            strVal = strings[rawValIdx];
          } else if (dataType == 0x03 && data < strings.length) {
            strVal = strings[data];
          }

          if (tagName == 'manifest') {
            if (attrName == 'package' && strVal != null) {
              packageId = strVal;
            } else if ((attrResId == 0x0101021c || attrName == 'versionName') &&
                strVal != null) {
              versionName = strVal;
            } else if (attrResId == 0x0101021b || attrName == 'versionCode') {
              if (dataType == 0x10 || dataType == 0x11) {
                versionCode = data;
              } else if (strVal != null) {
                versionCode = int.tryParse(strVal) ?? versionCode;
              }
            }
          } else if (tagName == 'uses-sdk') {
            if (attrResId == 0x0101020c || attrName == 'minSdkVersion') {
              minSdk = (dataType == 0x10 || dataType == 0x11)
                  ? data
                  : int.tryParse(strVal ?? '');
            } else if (attrResId == 0x01010270 ||
                attrName == 'targetSdkVersion') {
              targetSdk = (dataType == 0x10 || dataType == 0x11)
                  ? data
                  : int.tryParse(strVal ?? '');
            }
          } else if (tagName == 'application') {
            if (attrResId == 0x01010001 || attrName == 'label') {
              if (dataType == 0x01) {
                labelResId = data;
                label = resourceStrings[data];
              } else if (strVal != null) {
                label = strVal;
              }
            } else if (attrResId == 0x01010002 || attrName == 'icon') {
              if (dataType == 0x01) {
                iconResId = data;
                iconPath = resourceStrings[data];
              } else if (strVal != null) {
                iconPath = strVal;
              }
            }
          } else if (tagName == 'uses-permission') {
            if ((attrResId == 0x01010003 || attrName == 'name') &&
                strVal != null) {
              final shortPerm = strVal.split('.').last;
              if (!permissions.contains(shortPerm)) {
                permissions.add(shortPerm);
              }
            }
          }

          attrPos += attrSize > 0 ? attrSize : 20;
        }
      }

      offset += chunkSize;
    }

    return _ManifestResult(
      packageId: packageId,
      versionName: versionName,
      versionCode: versionCode,
      minSdk: minSdk,
      targetSdk: targetSdk,
      label: label,
      labelResId: labelResId,
      iconPath: iconPath,
      iconResId: iconResId,
      permissions: permissions,
    );
  }

  static Map<int, String> _parseResourcesArsc(Uint8List bytes) {
    final bd = ByteData.sublistView(bytes);
    if (bytes.length < 12) return const {};

    final headerSize = bd.getUint16(2, Endian.little);
    var offset = headerSize;
    var globalStrings = const <String>[];
    final result = <int, String>{};

    while (offset + 8 <= bytes.length) {
      final chunkType = bd.getUint16(offset, Endian.little);
      final chunkHeaderSize = bd.getUint16(offset + 2, Endian.little);
      final chunkSize = bd.getUint32(offset + 4, Endian.little);
      if (chunkSize < 8 || offset + chunkSize > bytes.length) break;

      if (chunkType == 0x0001) {
        globalStrings = _readStringPool(bytes, bd, offset);
      } else if (chunkType == 0x0200 && offset + 12 <= bytes.length) {
        final packageId = bd.getUint32(offset + 8, Endian.little);
        var pkgOffset = offset + chunkHeaderSize;
        final pkgEnd = offset + chunkSize;

        while (pkgOffset + 8 <= pkgEnd) {
          final subType = bd.getUint16(pkgOffset, Endian.little);
          final subHeaderSize = bd.getUint16(pkgOffset + 2, Endian.little);
          final subSize = bd.getUint32(pkgOffset + 4, Endian.little);
          if (subSize < 8 || pkgOffset + subSize > pkgEnd) break;

          if (subType == 0x0201 && pkgOffset + 24 <= pkgEnd) {
            final typeId = bd.getUint8(pkgOffset + 8);
            final entryCount = bd.getUint32(pkgOffset + 12, Endian.little);
            final entriesStart = bd.getUint32(pkgOffset + 16, Endian.little);
            final offsetsBase = pkgOffset + subHeaderSize;
            final dataBase = pkgOffset + entriesStart;

            for (var idx = 0; idx < entryCount; idx++) {
              final offPos = offsetsBase + idx * 4;
              if (offPos + 4 > dataBase || offPos + 4 > pkgOffset + subSize) {
                break;
              }
              final entryOff = bd.getUint32(offPos, Endian.little);
              if (entryOff == 0xFFFFFFFF) continue;

              final entryPos = dataBase + entryOff;
              if (entryPos + 16 > pkgOffset + subSize) continue;

              final flags = bd.getUint16(entryPos + 2, Endian.little);
              if ((flags & 0x0001) != 0) continue;

              final valueType = bd.getUint8(entryPos + 11);
              final valueData = bd.getUint32(entryPos + 12, Endian.little);

              if (valueType == 0x03 && valueData < globalStrings.length) {
                final resId = (packageId << 24) | (typeId << 16) | idx;
                final candidate = globalStrings[valueData];
                final existing = result[resId];
                if (existing == null ||
                    (existing.endsWith('.xml') &&
                        (candidate.endsWith('.png') ||
                            candidate.endsWith('.webp')))) {
                  result[resId] = candidate;
                }
              }
            }
          }

          pkgOffset += subSize;
        }
      }

      offset += chunkSize;
    }

    return result;
  }

  static List<String> _readStringPool(
    Uint8List bytes,
    ByteData bd,
    int chunkOffset,
  ) {
    if (chunkOffset + 28 > bytes.length) return const [];
    final stringCount = bd.getUint32(chunkOffset + 8, Endian.little);
    final flags = bd.getUint32(chunkOffset + 16, Endian.little);
    final stringsStart = bd.getUint32(chunkOffset + 20, Endian.little);
    final isUtf8 = (flags & 0x00000100) != 0;

    final offsetsBase = chunkOffset + 28;
    final poolBase = chunkOffset + stringsStart;
    final list = <String>[];

    for (var i = 0; i < stringCount; i++) {
      final offPos = offsetsBase + i * 4;
      if (offPos + 4 > bytes.length) break;
      final strOffset = bd.getUint32(offPos, Endian.little);
      var pos = poolBase + strOffset;
      if (pos >= bytes.length) {
        list.add('');
        continue;
      }

      if (isUtf8) {
        if (pos < bytes.length) {
          final first = bytes[pos++];
          if ((first & 0x80) != 0 && pos < bytes.length) pos++;
        }
        var byteLen = 0;
        if (pos < bytes.length) {
          final first = bytes[pos++];
          if ((first & 0x80) != 0 && pos < bytes.length) {
            byteLen = ((first & 0x7F) << 8) | bytes[pos++];
          } else {
            byteLen = first;
          }
        }
        final end = (pos + byteLen).clamp(pos, bytes.length);
        list.add(utf8.decode(bytes.sublist(pos, end), allowMalformed: true));
      } else {
        if (pos + 2 > bytes.length) {
          list.add('');
          continue;
        }
        var charLen = bd.getUint16(pos, Endian.little);
        pos += 2;
        if ((charLen & 0x8000) != 0 && pos + 2 <= bytes.length) {
          charLen = ((charLen & 0x7FFF) << 16) | bd.getUint16(pos, Endian.little);
          pos += 2;
        }
        final units = <int>[];
        for (var c = 0; c < charLen && pos + 2 <= bytes.length; c++) {
          units.add(bd.getUint16(pos, Endian.little));
          pos += 2;
        }
        list.add(String.fromCharCodes(units));
      }
    }

    return list;
  }
}

class _ManifestResult {
  const _ManifestResult({
    this.packageId = '',
    this.versionName = '1.0.0',
    this.versionCode = 1,
    this.minSdk,
    this.targetSdk,
    this.label,
    this.labelResId,
    this.iconPath,
    this.iconResId,
    this.permissions = const [],
  });

  final String packageId;
  final String versionName;
  final int versionCode;
  final int? minSdk;
  final int? targetSdk;
  final String? label;
  final int? labelResId;
  final String? iconPath;
  final int? iconResId;
  final List<String> permissions;
}
