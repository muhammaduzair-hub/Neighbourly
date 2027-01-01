import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart';

import '../../../core/data/failure.dart';
import '../../../core/data/photos.dart';
import 'profile_repository.dart';

/// Packs everything I wrote or set into one ZIP, `data.json` with my photos
/// next to it, and hands it to [use]. The file is gone afterwards: it holds
/// private messages.
Future<void> exportMyData(Future<void> Function(File zip) use) async {
  Directory? folder;
  try {
    final data = await profiles.export();
    folder = await Directory.systemTemp.createTemp('export');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    final zip = File('${folder.path}/neighbourly-$day.zip');
    // Written piece by piece, so only one photo is in memory at a time.
    final out = ZipFileEncoder()..create(zip.path);
    try {
      out.addArchiveFile(
        ArchiveFile.string(
          'data.json',
          const JsonEncoder.withIndent('  ').convert(data),
        ),
      );
      for (final path in (data['photos'] as List).cast<String>()) {
        final bytes = await photos.download(path);
        out.addArchiveFile(
          ArchiveFile.noCompress(
            'photos/${path.split('/').last}',
            bytes.length,
            bytes,
          ),
        );
      }
    } finally {
      await out.close();
    }
    await use(zip);
  } on FileSystemException catch (e) {
    debugPrint('Export failed: $e');
    throw Failure.other;
  } finally {
    await folder?.delete(recursive: true);
  }
}
