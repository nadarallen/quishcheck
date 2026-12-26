import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Exports history bytes as a file through the platform share sheet.
abstract interface class Exporter {
  Future<void> exportHistory({
    required String filename,
    required Uint8List bytes,
  });
}

/// Writes export bytes to the cache directory, shares them, and cleans up.
class SharePlusExporter implements Exporter {
  SharePlusExporter({
    Future<Directory> Function()? getCacheDir,
    Future<void> Function(XFile file)? shareFile,
  }) : _getCacheDir = getCacheDir ?? getTemporaryDirectory,
       _shareFile = shareFile ?? _defaultShareFile;

  final Future<Directory> Function() _getCacheDir;
  final Future<void> Function(XFile file) _shareFile;

  static const String _prefix = 'quishcheck-history-';
  static const String _suffix = '.json';

  static Future<void> _defaultShareFile(XFile file) {
    return SharePlus.instance.share(ShareParams(files: [file]));
  }

  @override
  Future<void> exportHistory({
    required String filename,
    required Uint8List bytes,
  }) async {
    final cacheDir = await _getCacheDir();
    await _deleteOldExports(cacheDir);

    final file = File('${cacheDir.path}/$filename');
    await file.writeAsBytes(bytes, flush: true);
    try {
      await _shareFile(XFile(file.path, mimeType: 'application/json'));
    } finally {
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  Future<void> _deleteOldExports(Directory dir) async {
    if (!await dir.exists()) return;
    await for (final entity in dir.list()) {
      if (entity is File) {
        final name = entity.uri.pathSegments.last;
        if (name.startsWith(_prefix) && name.endsWith(_suffix)) {
          await entity.delete();
        }
      }
    }
  }
}

final exporterProvider = Provider<Exporter>((ref) => SharePlusExporter());
