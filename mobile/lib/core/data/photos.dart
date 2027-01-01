import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/scheduler.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'failure.dart';

/// The chosen file is not a photo this app can read.
class UnreadablePhoto implements Exception {}

/// Lets the person choose up to [max] photos and shrinks them so that neither
/// side is longer than [side]. Empty when they cancel. Tests replace it.
Future<List<Uint8List>> Function(int max, {int side}) pickPhotos = _pickPhotos;

Future<List<Uint8List>> _pickPhotos(int max, {int side = 1600}) async {
  try {
    final files = await ImagePicker().pickMultiImage(
      limit: max,
      // The phone shrinks faster than Dart, and turns HEIC into JPEG.
      maxWidth: side.toDouble(),
      maxHeight: side.toDouble(),
      requestFullMetadata: false,
    );
    return [
      // Some phones ignore the limit.
      for (final f in files.take(max))
        await compute(cleanPhoto, (await f.readAsBytes(), side)),
    ];
  } catch (_) {
    // Broken files make the decoder fail in many ways.
    throw UnreadablePhoto();
  }
}

/// A JPEG with only the picture in it. The picker copies the camera's notes to
/// the smaller file, and those can hold the exact place the photo was taken.
Uint8List cleanPhoto((Uint8List, int) job) {
  final (bytes, side) = job;
  final read = img.decodeImage(bytes);
  if (read == null) throw UnreadablePhoto();
  var photo = img.bakeOrientation(read);
  if (max(photo.width, photo.height) > side) {
    photo = photo.width >= photo.height
        ? img.copyResize(photo, width: side)
        : img.copyResize(photo, height: side);
  }
  if (photo.hasAlpha) {
    // JPEG has no transparency.
    photo = img.compositeImage(
      img.Image(width: photo.width, height: photo.height)
        ..clear(img.ColorRgb8(255, 255, 255)),
      photo,
    );
  }
  photo
    ..exif = img.ExifData()
    ..textData = null;
  return img.encodeJpg(photo, quality: 80);
}

/// Set by initBackend. Tests put a fake here.
late PhotoRepository photos;

/// The private `photos` bucket. The database decides who can open a photo.
class PhotoRepository {
  PhotoRepository(this._db);

  static const _slow = Duration(seconds: 60);

  final SupabaseClient _db;

  StorageFileApi get _bucket => _db.storage.from('photos');

  /// Saves a photo in the own folder and returns its path.
  Future<String> upload(Uint8List jpeg) => guard(() async {
    final name =
        '${DateTime.now().microsecondsSinceEpoch}'
        '-${Random.secure().nextInt(1 << 32)}';
    final path = '${_db.me}/$name.jpg';
    await _bucket.uploadBinary(
      path,
      jpeg,
      fileOptions: const FileOptions(contentType: 'image/jpeg'),
    );
    return path;
  }, timeout: _slow);

  Future<Uint8List> download(String path) =>
      guard(() => _bucket.download(path), timeout: _slow);

  Future<void> remove(String path) => guard(() => _bucket.remove([path]));

  /// Deletes my photos that nothing shows any more: of deleted posts, or
  /// uploaded for something that was never published.
  Future<void> removeUnused() => guard(() async {
    final names = await _db.rpc<List<dynamic>>('my_unused_photos');
    if (names.isNotEmpty) await _bucket.remove(names.cast<String>());
  }, timeout: _slow);

  /// Deletes every photo I ever uploaded. False when some have to stay, because
  /// they belong to something reported. They can go once the account is gone.
  Future<bool> removeAll() async {
    while (true) {
      final done = await guard(() async {
        final files = await _bucket.list(path: _db.me);
        if (files.isEmpty) return true;
        final gone = await _bucket.remove([
          for (final f in files) '${_db.me}/${f.name}',
        ]);
        return gone.isEmpty ? false : null;
      }, timeout: _slow);
      if (done != null) return done;
    }
  }
}

/// A photo from [photos]. Its path never gets another picture, so the path is
/// enough to find it in the image cache.
// ponytail: kept in memory only; add a disk cache when data use matters.
@immutable
class StoredPhoto extends ImageProvider<StoredPhoto> {
  const StoredPhoto(this.path);

  final String path;

  @override
  Future<StoredPhoto> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    StoredPhoto key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    try {
      final bytes = await photos.download(path);
      return await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
    } catch (_) {
      // Forget the failure, so the next time it is shown it loads again.
      SchedulerBinding.instance.addPostFrameCallback(
        (_) => PaintingBinding.instance.imageCache.evict(this),
      );
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) => other is StoredPhoto && other.path == path;
  @override
  int get hashCode => path.hashCode;
}
