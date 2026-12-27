import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_palette.dart';
import '../../../widgets/property_image.dart';
import 'full_screen_gallery.dart';

/// Swipeable main photo with a "1 / 3" counter, plus tappable thumbnails.
class PropertyGallery extends StatefulWidget {
  final List<String> images;
  final String title;

  /// Tag of the card photo this screen was opened from (see PropertyCard).
  final String? heroTag;

  const PropertyGallery({
    super.key,
    required this.images,
    required this.title,
    this.heroTag,
  });

  @override
  State<PropertyGallery> createState() => _PropertyGalleryState();
}

class _PropertyGalleryState extends State<PropertyGallery> {
  final _pageController = PageController();
  int _current = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _showImage(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  /// Opens the full-screen viewer; when it closes, show the same photo here.
  Future<void> _openFullScreen() async {
    final lastIndex = await openFullScreenGallery(
      context,
      images: widget.images,
      title: widget.title,
      initialIndex: _current,
    );
    if (!mounted || lastIndex == null || lastIndex == _current) return;
    _pageController.jumpToPage(lastIndex);
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;

    return Column(
      children: [
        SizedBox(
          height: 228,
          child: Stack(
            children: [
              // Swipe between photos; tap one to open it full screen.
              PageView.builder(
                controller: _pageController,
                itemCount: images.isEmpty ? 1 : images.length,
                onPageChanged: (index) => setState(() => _current = index),
                itemBuilder: (context, index) {
                  final Widget image = PropertyImage(
                    images.isEmpty ? '' : images[index],
                    width: double.infinity,
                    height: 228,
                    semanticLabel: '${widget.title}, photo ${index + 1}',
                  );
                  // Only the first photo matches the card's photo.
                  final tag = widget.heroTag;
                  return GestureDetector(
                    onTap: _openFullScreen,
                    child: index == 0 && tag != null
                        ? Hero(tag: tag, child: image)
                        : image,
                  );
                },
              ),
              Positioned(
                left: 16,
                bottom: 12,
                child: _OverlayPill(
                  icon: Icons.open_in_full,
                  text: 'Tap to expand',
                  onTap: _openFullScreen,
                ),
              ),
              if (images.isNotEmpty)
                Positioned(
                  right: 16,
                  bottom: 12,
                  child: _OverlayPill(
                    icon: Icons.photo_library_outlined,
                    text: '${_current + 1} / ${images.length}',
                  ),
                ),
            ],
          ),
        ),
        if (images.length > 1) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: images.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) => _Thumbnail(
                image: images[index],
                selected: index == _current,
                onTap: () => _showImage(index),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Thumbnail extends StatelessWidget {
  final String image;
  final bool selected;
  final VoidCallback onTap;

  const _Thumbnail({
    required this.image,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 62,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? context.colors.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: PropertyImage(image, width: 62, height: 44),
        ),
      ),
    );
  }
}

/// Small dark pill on top of the photo ("1 / 4", "Tap to expand").
/// Always dark with white text, in both themes, so it reads on any photo.
class _OverlayPill extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  const _OverlayPill({required this.icon, required this.text, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.textPrimary.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(100),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.white),
            const SizedBox(width: 6),
            Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
