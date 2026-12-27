import 'package:flutter/material.dart';

import '../../../models/property_model.dart';
import '../../../widgets/animations.dart';
import '../../../widgets/property_card.dart';
import '../../../theme/app_palette.dart';

/// Horizontal list of property cards with page dots underneath,
/// matching the Featured Properties row in Figma (next card peeks in).
class FeaturedCarousel extends StatefulWidget {
  final List<Property> properties;
  final ValueChanged<Property> onPropertyTap;

  /// Start of each card's photo tag, e.g. 'home' gives 'home-p1'.
  final String heroPrefix;

  const FeaturedCarousel({
    super.key,
    required this.properties,
    required this.onPropertyTap,
    this.heroPrefix = 'featured',
  });

  @override
  State<FeaturedCarousel> createState() => _FeaturedCarouselState();
}

class _FeaturedCarouselState extends State<FeaturedCarousel> {
  static const double _gap = 14;
  final _scrollController = ScrollController();
  int _currentIndex = 0;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Card is 80% of the screen width (315 px on the 393 px Figma frame).
    final cardWidth = MediaQuery.sizeOf(context).width * 0.8;

    return Column(
      children: [
        // A horizontal list needs a fixed height. Instead of guessing it,
        // an invisible copy of a card gives the Stack its exact height, so
        // cards never get cut off (any font size, any phone).
        SizedBox(
          width: double.infinity,
          child: Stack(
            children: [
              Visibility(
                visible: false,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: ExcludeSemantics(
                  child: PropertyCard(
                    property: widget.properties.first,
                    width: cardWidth,
                    onTap: () {},
                  ),
                ),
              ),
              Positioned.fill(child: _buildList(cardWidth)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (widget.properties.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.properties.length, (index) {
              final active = index == _currentIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active
                      ? context.colors.primary
                      : context.colors.border,
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
      ],
    );
  }

  Widget _buildList(double cardWidth) {
    // NotificationListener updates the dots while the user scrolls.
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        final index = (notification.metrics.pixels / (cardWidth + _gap))
            .round()
            .clamp(0, widget.properties.length - 1);
        if (index != _currentIndex) setState(() => _currentIndex = index);
        return false;
      },
      child: ListView.separated(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: widget.properties.length,
        separatorBuilder: (_, _) => const SizedBox(width: _gap),
        itemBuilder: (context, index) {
          final property = widget.properties[index];
          // Cards glide in from the right, one after another.
          return FadeSlideIn(
            index: index,
            offset: const Offset(48, 0),
            child: PropertyCard(
              property: property,
              width: cardWidth,
              heroTag: '${widget.heroPrefix}-${property.id}',
              onTap: () => widget.onPropertyTap(property),
            ),
          );
        },
      ),
    );
  }
}
