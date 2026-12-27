import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/property_model.dart';
import '../../models/search_filters.dart';
import '../../routes/app_routes.dart';
import '../../services/main_tab_controller.dart';
import '../../services/profile_service.dart';
import '../../services/property_service.dart';
import '../../services/search_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animations.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/listings_status.dart';
import '../../widgets/property_map.dart';
import '../map/property_map_screen.dart';
import '../../widgets/purpose_toggle.dart';
import '../../widgets/square_icon_button.dart';
import 'widgets/category_selector.dart';
import 'widgets/featured_carousel.dart';
import 'widgets/recently_viewed_section.dart';
import '../../theme/app_palette.dart';

/// Main dashboard: greeting, search bar, Buy/Rent, categories and the
/// Featured Properties carousel.
///
/// Buy/Rent and the category instantly filter the carousel. The Search
/// button opens the Search tab with the same filters plus the typed text.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  PropertyPurpose _purpose = PropertyPurpose.buy;
  PropertyType? _type = PropertyType.house; // Figma shows Houses selected

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Properties shown in the carousel for the current Buy/Rent + category.
  List<Property> get _featured => SearchFilters(
    purpose: _purpose,
    type: _type,
  ).filter(context.watch<PropertyService>().properties);

  /// Sends the current choices to the Search tab and opens it.
  void _openSearch() {
    FocusScope.of(context).unfocus();
    context.read<SearchService>().apply(
      SearchFilters(
        query: _searchController.text.trim(),
        purpose: _purpose,
        type: _type,
      ),
    );
    context.read<MainTabController>().goTo(MainTab.search);
  }

  void _showNotifications() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => const Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: EmptyState(
          icon: Icons.notifications_none,
          title: 'No notifications yet',
          message:
              'Price alerts and new-listing notifications are planned '
              'for a future version of PropMap.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final featured = _featured;
    final status = ListingsStatus.of(context);
    final firstName = context.watch<ProfileService>().profile.firstName;

    return Column(
      children: [
        // White header bar (logo + bell), as in Figma.
        Container(
          color: context.colors.surface,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 10),
              child: Row(
                children: [
                  const AppLogo(),
                  const Spacer(),
                  SquareIconButton(
                    icon: Icons.notifications_none,
                    tooltip: 'Notifications',
                    onPressed: _showNotifications,
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(
              top: 20,
              bottom: AppSizes.navBarClearance,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.screenPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // The header parts slide in one after another.
                    FadeSlideIn(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome, $firstName 👋',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: context.colors.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Find Your Perfect Home',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              color: context.colors.textPrimary,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Discover properties across Pakistan.',
                            style: TextStyle(
                              fontSize: 14,
                              color: context.colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    FadeSlideIn(
                      index: 1,
                      child: _SearchBar(
                        controller: _searchController,
                        onSearch: _openSearch,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Small map of the Buy / Rent listings; opens the full map.
                    FadeSlideIn(
                      index: 2,
                      child: MapPreviewCard(
                        properties: SearchFilters(
                          purpose: _purpose,
                        ).filter(context.watch<PropertyService>().properties),
                        label: 'All cities',
                        onTap: () => openPropertyMap(
                          context,
                          filters: SearchFilters(purpose: _purpose),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FadeSlideIn(
                      index: 2,
                      child: PurposeToggle(
                        value: _purpose,
                        onChanged: (purpose) =>
                            setState(() => _purpose = purpose),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FadeSlideIn(
                      index: 3,
                      child: CategorySelector(
                        selected: _type,
                        // Tapping the selected category again shows all types.
                        onChanged: (type) =>
                            setState(() => _type = type == _type ? null : type),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FadeSlideIn(
                      index: 4,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Featured Properties',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: context.colors.textPrimary,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _openSearch,
                            child: const Text('View all'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              // Cross-fades between loading, "nothing found" and the cards.
              SmoothSwitcher(
                child: status != null
                    ? KeyedSubtree(key: const ValueKey('status'), child: status)
                    : featured.isEmpty
                    ? EmptyState(
                        key: ValueKey('empty-$_purpose-$_type'),
                        icon: Icons.search_off,
                        title:
                            'No ${_type?.pluralLabel.toLowerCase() ?? 'properties'} '
                            '${_purpose == PropertyPurpose.rent ? 'for rent' : 'for sale'}',
                        message: 'Try another category to see more listings.',
                        actionLabel: 'Show all types',
                        onAction: () => setState(() => _type = null),
                      )
                    : FeaturedCarousel(
                        // A new key when filters change resets the scroll position.
                        key: ValueKey('$_purpose-$_type'),
                        properties: featured,
                        heroPrefix: 'home',
                        onPropertyTap: (property) =>
                            AppRoutes.openPropertyDetails(
                              context,
                              property,
                              heroTag: 'home-${property.id}',
                            ),
                      ),
              ),
              const SizedBox(height: 28),
              const FadeSlideIn(index: 5, child: RecentlyViewedSection()),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Search city or area" field with the green Search button beside it.
class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSearch;

  const _SearchBar({required this.controller, required this.onSearch});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => onSearch(),
            decoration: const InputDecoration(
              hintText: 'Search city or area',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: onSearch,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 52),
              padding: const EdgeInsets.symmetric(horizontal: 20),
            ),
            child: const Text('Search'),
          ),
        ),
      ],
    );
  }
}
