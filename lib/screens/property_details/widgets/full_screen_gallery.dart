import 'package:flutter/material.dart';

import '../../../theme/app_motion.dart';
import '../../../widgets/property_image.dart';

/// Opens the photos full screen, starting at [initialIndex].
/// Returns the index of the photo that was showing when the user closed it,
/// so the small gallery can jump to the same photo.
Future<int?> openFullScreenGallery(
  BuildContext context, {
  required List<String> images,
  required String title,
  int initialIndex = 0,
}) {
  return Navigator.push<int>(
    context,
    PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black,
      transitionDuration: AppMotion.medium,
      reverseTransitionDuration: AppMotion.fast,
      pageBuilder: (_, _, _) => FullScreenGallery(
        images: images,
        title: title,
        initialIndex: initialIndex,
      ),
      // Smooth transition: the viewer fades in while growing slightly.
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: AppMotion.standard,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}

/// Black full-screen photo viewer: swipe between photos, pinch or
/// double-tap to zoom, back button and "2 / 4" counter at the top.
class FullScreenGallery extends StatefulWidget {
  final List<String> images;
  final String title;
  final int initialIndex;

  const FullScreenGallery({
    super.key,
    required this.images,
    required this.title,
    this.initialIndex = 0,
  });

  @override
  State<FullScreenGallery> createState() => _FullScreenGalleryState();
}

class _FullScreenGalleryState extends State<FullScreenGallery> {
  late final PageController _pageController = PageController(
    initialPage: widget.initialIndex,
  );
  late int _current = widget.initialIndex;

  /// While a photo is zoomed in, swiping moves around the photo instead of
  /// changing to the next one.
  bool _zoomed = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _close() => Navigator.pop(context, _current);

  @override
  Widget build(BuildContext context) {
    final images = widget.images;

    return PopScope(
      canPop: false, // handle Back ourselves so we can return the index
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              physics: _zoomed
                  ? const NeverScrollableScrollPhysics()
                  : const PageScrollPhysics(),
              itemCount: images.isEmpty ? 1 : images.length,
              onPageChanged: (index) => setState(() {
                _current = index;
                _zoomed = false;
              }),
              itemBuilder: (context, index) => _ZoomablePhoto(
                path: images.isEmpty ? '' : images[index],
                label: '${widget.title}, photo ${index + 1}',
                onZoomChanged: (zoomed) {
                  if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
                },
              ),
            ),
            // Top bar: back button, title and counter.
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Back',
                      onPressed: _close,
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (images.isNotEmpty)
                      Text(
                        '${_current + 1} / ${images.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // Hint at the bottom.
            Positioned(
              left: 0,
              right: 0,
              bottom: 24,
              child: SafeArea(
                child: Text(
                  'Pinch or double-tap to zoom',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One photo that can be zoomed with two fingers or a double tap.
class _ZoomablePhoto extends StatefulWidget {
  final String path;
  final String label;
  final ValueChanged<bool> onZoomChanged;

  const _ZoomablePhoto({
    required this.path,
    required this.label,
    required this.onZoomChanged,
  });

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto>
    with SingleTickerProviderStateMixin {
  final _transform = TransformationController();
  late final AnimationController _zoomAnimation = AnimationController(
    vsync: this,
    duration: AppMotion.medium,
  );
  Animation<Matrix4>? _matrixTween;
  TapDownDetails? _doubleTapAt;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_reportZoom);
    _zoomAnimation.addListener(() {
      final tween = _matrixTween;
      if (tween != null) _transform.value = tween.value;
    });
  }

  @override
  void dispose() {
    _transform.removeListener(_reportZoom);
    _transform.dispose();
    _zoomAnimation.dispose();
    super.dispose();
  }

  void _reportZoom() {
    widget.onZoomChanged(_transform.value.getMaxScaleOnAxis() > 1.01);
  }

  /// Double tap: zoom 2.5× into the tapped point, or back to normal.
  void _onDoubleTap() {
    final zoomedIn = _transform.value.getMaxScaleOnAxis() > 1.01;
    final Matrix4 target;
    if (zoomedIn) {
      target = Matrix4.identity();
    } else {
      final point = _doubleTapAt?.localPosition ?? Offset.zero;
      const scale = 2.5;
      target = Matrix4.identity()
        ..translateByDouble(
          -point.dx * (scale - 1),
          -point.dy * (scale - 1),
          0,
          1,
        )
        ..scaleByDouble(scale, scale, 1, 1);
    }
    _matrixTween = Matrix4Tween(begin: _transform.value, end: target).animate(
      CurvedAnimation(parent: _zoomAnimation, curve: AppMotion.standard),
    );
    _zoomAnimation.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (details) => _doubleTapAt = details,
      onDoubleTap: _onDoubleTap,
      child: InteractiveViewer(
        transformationController: _transform,
        minScale: 1,
        maxScale: 4,
        child: Center(
          child: PropertyImage(
            widget.path,
            fit: BoxFit.contain,
            width: double.infinity,
            semanticLabel: widget.label,
          ),
        ),
      ),
    );
  }
}
