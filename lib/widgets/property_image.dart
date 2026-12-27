import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/backend/app_database.dart';
import '../theme/app_palette.dart';

/// A listing photo that never shows Flutter's red error box: if [path] is
/// empty or the file is missing, a neat green placeholder with a house icon
/// is shown instead.
///
/// [path] is either an app asset ("assets/images/...") or a photo a seller
/// uploaded (`photo:<id>`), which is downloaded once and then kept in
/// memory by [PhotoCache].
class PropertyImage extends StatelessWidget {
  final String path;
  final BoxFit fit;
  final double? width;
  final double? height;
  final String? semanticLabel;

  const PropertyImage(
    this.path, {
    super.key,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: context.colors.tint,
      child: SizedBox(
        width: width,
        height: height,
        child: Center(
          child: Icon(
            Icons.home_work_outlined,
            size: 40,
            color: context.colors.primary,
            semanticLabel: semanticLabel ?? 'Photo not available',
          ),
        ),
      ),
    );
    if (path.isEmpty) return placeholder;

    // Decoding a smaller copy keeps memory low in long lists.
    final cacheWidth = width != null && width!.isFinite
        ? (width! * 3).round()
        : null;

    if (PhotoCache.isUploaded(path)) {
      return _UploadedPhoto(
        id: PhotoCache.idOf(path),
        fit: fit,
        width: width,
        height: height,
        cacheWidth: cacheWidth,
        semanticLabel: semanticLabel,
        placeholder: placeholder,
      );
    }

    return Image.asset(
      path,
      fit: fit,
      width: width,
      height: height,
      semanticLabel: semanticLabel,
      cacheWidth: cacheWidth,
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
  }
}

/// Downloads seller photos once per app run and shares them between
/// screens, so scrolling back and forth does not download them again.
class PhotoCache {
  PhotoCache._();

  static const String prefix = 'photo:';
  static final Map<String, Future<Uint8List?>> _cache = {};

  static bool isUploaded(String path) => path.startsWith(prefix);

  static String idOf(String path) => path.substring(prefix.length);

  static Future<Uint8List?> load(AppDatabase db, String id) =>
      _cache.putIfAbsent(id, () async {
        try {
          return await db.loadPhoto(id);
        } catch (e) {
          _cache.remove(id); // try again next time (e.g. was offline)
          return null;
        }
      });

  /// Puts freshly chosen bytes in the cache (no download needed), or
  /// forgets a photo that changed, such as the profile photo.
  static void put(String id, Uint8List bytes) =>
      _cache[id] = Future.value(bytes);

  static void forget(String id) => _cache.remove(id);
}

class _UploadedPhoto extends StatelessWidget {
  final String id;
  final BoxFit fit;
  final double? width;
  final double? height;
  final int? cacheWidth;
  final String? semanticLabel;
  final Widget placeholder;

  const _UploadedPhoto({
    required this.id,
    required this.fit,
    required this.width,
    required this.height,
    required this.cacheWidth,
    required this.semanticLabel,
    required this.placeholder,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: PhotoCache.load(context.read<AppDatabase>(), id),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null) return placeholder;
        return Image.memory(
          bytes,
          fit: fit,
          width: width,
          height: height,
          cacheWidth: cacheWidth,
          gaplessPlayback: true,
          semanticLabel: semanticLabel,
          errorBuilder: (context, error, stackTrace) => placeholder,
        );
      },
    );
  }
}
