import '../../widgets/property_map.dart';
import '../map/property_map_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/property_model.dart';
import '../../models/search_filters.dart';
import '../../routes/app_routes.dart';
import '../../services/property_service.dart';
import '../../services/search_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animations.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/listings_status.dart';
import '../../widgets/property_card.dart';
import '../../widgets/tab_header.dart';
import 'widgets/advanced_filters_sheet.dart';
import 'widgets/search_filter_form.dart';
import '../../theme/app_palette.dart';

/// "Search Properties" tab: filter form on top, results underneath.
///
/// The form edits a draft; nothing changes until Apply Filters (or the
/// keyboard's search key) is pressed. Results come from [SearchService],
/// so a search started on Home shows up here too.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _formKey = GlobalKey<FormState>();
  final _queryController = TextEditingController();
  final _minPriceController = TextEditingController();
  final _maxPriceController = TextEditingController();
  final _minAreaController = TextEditingController();
  final _maxAreaController = TextEditingController();

  // Draft values of the form (applied when the user taps Apply Filters).
  String? _city;
  PropertyPurpose _purpose = PropertyPurpose.buy;
  PropertyType? _type;
  int? _minBedrooms;
  int? _minBathrooms;
  SortOption _sort = SortOption.newest;

  bool _showFilters = true; // the header's filter icon hides/shows the form
  late final SearchService _searchService;

  @override
  void initState() {
    super.initState();
    _searchService = context.read<SearchService>();
    _copyFromFilters(_searchService.filters);
    // If Home starts a new search, refresh the form to match it.
    _searchService.addListener(_onSearchServiceChanged);
  }

  @override
  void dispose() {
    _searchService.removeListener(_onSearchServiceChanged);
    _queryController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    _minAreaController.dispose();
    _maxAreaController.dispose();
    super.dispose();
  }

  void _onSearchServiceChanged() {
    setState(() => _copyFromFilters(_searchService.filters));
  }

  /// Puts saved filter values into the form fields.
  void _copyFromFilters(SearchFilters filters) {
    _queryController.text = filters.query;
    _minPriceController.text = filters.minPrice?.toString() ?? '';
    _maxPriceController.text = filters.maxPrice?.toString() ?? '';
    _minAreaController.text = filters.minAreaSqFt?.toString() ?? '';
    _maxAreaController.text = filters.maxAreaSqFt?.toString() ?? '';
    _city = filters.city;
    _purpose = filters.purpose;
    _type = filters.type;
    _minBedrooms = filters.minBedrooms;
    _minBathrooms = filters.minBathrooms;
    _sort = filters.sort;
  }

  void _applyFilters() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return; // e.g. min > max

    _searchService.apply(
      SearchFilters(
        query: _queryController.text.trim(),
        city: _city,
        purpose: _purpose,
        type: _type,
        minPrice: int.tryParse(_minPriceController.text),
        maxPrice: int.tryParse(_maxPriceController.text),
        minBedrooms: _minBedrooms,
        minBathrooms: _minBathrooms,
        minAreaSqFt: int.tryParse(_minAreaController.text),
        maxAreaSqFt: int.tryParse(_maxAreaController.text),
        sort: _sort,
      ),
    );
  }

  /// The draft advanced values, in the sheet's format.
  AdvancedFilterValues get _advanced => AdvancedFilterValues(
    minBedrooms: _minBedrooms,
    minBathrooms: _minBathrooms,
    minAreaSqFt: int.tryParse(_minAreaController.text),
    maxAreaSqFt: int.tryParse(_maxAreaController.text),
    sort: _sort,
  );

  /// Opens the Advanced Filters sheet; its Apply Filters button applies
  /// everything (basic + advanced) together.
  Future<void> _openAdvancedFilters() async {
    FocusScope.of(context).unfocus();
    final values = await showAdvancedFilters(context, _advanced);
    if (values == null || !mounted) return;
    setState(() {
      _minBedrooms = values.minBedrooms;
      _minBathrooms = values.minBathrooms;
      _minAreaController.text = values.minAreaSqFt?.toString() ?? '';
      _maxAreaController.text = values.maxAreaSqFt?.toString() ?? '';
      _sort = values.sort;
    });
    _applyFilters();
  }

  /// Changes only the order of the results (from the quick Sort menu).
  void _changeSort(SortOption sort) {
    _searchService.apply(_searchService.filters.copyWith(sort: sort));
  }

  void _clearFilters() {
    FocusScope.of(context).unfocus();
    _formKey.currentState?.reset(); // removes old error messages
    _searchService.clear(); // the listener then empties the form
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('All filters cleared'),
          duration: Duration(seconds: 1),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final filters = context.watch<SearchService>().filters;
    final results = filters.apply(context.watch<PropertyService>().properties);
    final status = ListingsStatus.of(context);

    return Column(
      children: [
        TabHeader(
          title: 'Search Properties',
          action: IconButton(
            tooltip: _showFilters ? 'Hide filters' : 'Show filters',
            // The badge shows how many filters are switched on.
            icon: Badge(
              isLabelVisible: filters.activeCount > 0,
              label: Text('${filters.activeCount}'),
              backgroundColor: context.colors.primary,
              textColor: context.colors.onPrimary,
              child: Icon(
                _showFilters ? Icons.tune : Icons.tune_outlined,
                color: context.colors.primary,
              ),
            ),
            onPressed: () => setState(() => _showFilters = !_showFilters),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              24,
              16,
              24,
              AppSizes.navBarClearance,
            ),
            children: [
              // AnimatedSize smoothly opens/closes the filter form.
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                alignment: Alignment.topCenter,
                child: _showFilters
                    ? Column(
                        children: [
                          SearchFilterForm(
                            formKey: _formKey,
                            queryController: _queryController,
                            minPriceController: _minPriceController,
                            maxPriceController: _maxPriceController,
                            city: _city,
                            purpose: _purpose,
                            type: _type,
                            advancedCount: _advanced.activeCount,
                            onCityChanged: (city) =>
                                setState(() => _city = city),
                            onPurposeChanged: (purpose) =>
                                setState(() => _purpose = purpose),
                            onTypeChanged: (type) =>
                                setState(() => _type = type),
                            onAdvancedPressed: _openAdvancedFilters,
                            onSubmitted: _applyFilters,
                            // Map of the current results; opens the full map.
                            map: MapPreviewCard(
                              properties: results,
                              label: filters.city ?? 'All cities',
                              onTap: () =>
                                  openPropertyMap(context, filters: filters),
                            ),
                          ),
                          const SizedBox(height: 20),
                          CustomButton(
                            label: 'Apply Filters',
                            icon: Icons.tune,
                            onPressed: _applyFilters,
                          ),
                          const SizedBox(height: 4),
                          TextButton.icon(
                            onPressed: _clearFilters,
                            icon: const Icon(Icons.restart_alt, size: 18),
                            label: const Text('Clear All'),
                          ),
                          const SizedBox(height: 8),
                        ],
                      )
                    : const SizedBox(width: double.infinity),
              ),
              if (status != null)
                status
              else ...[
                _ResultsHeader(
                  count: results.length,
                  sort: filters.sort,
                  onSortChanged: _changeSort,
                ),
                if (filters.activeLabels.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _ActiveFilters(
                    labels: filters.activeLabels,
                    onClearAll: _clearFilters,
                  ),
                ],
                const SizedBox(height: 12),
                if (results.isEmpty)
                  EmptyState(
                    icon: Icons.search_off,
                    title: 'No properties found',
                    message:
                        'No listings match these filters. '
                        'Try another city, type, price, bedrooms or area.',
                    actionLabel: 'Clear All',
                    onAction: _clearFilters,
                  )
                else
                  for (final (index, property) in results.indexed) ...[
                    // The key makes new results animate in when filters change.
                    FadeSlideIn(
                      key: ValueKey('result-${property.id}'),
                      index: index,
                      child: PropertyCard(
                        property: property,
                        heroTag: 'search-${property.id}',
                        onTap: () => AppRoutes.openPropertyDetails(
                          context,
                          property,
                          heroTag: 'search-${property.id}',
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// "Properties for you ........ 2 results  [sort]"
class _ResultsHeader extends StatelessWidget {
  final int count;
  final SortOption sort;
  final ValueChanged<SortOption> onSortChanged;

  const _ResultsHeader({
    required this.count,
    required this.sort,
    required this.onSortChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Properties for you',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
        ),
        Text(
          count == 1 ? '1 result' : '$count results',
          style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
        ),
        // Quick sort menu, so the order can change without opening filters.
        PopupMenuButton<SortOption>(
          tooltip: 'Sort: ${sort.label}',
          initialValue: sort,
          icon: Icon(Icons.swap_vert, color: context.colors.primary),
          onSelected: onSortChanged,
          itemBuilder: (context) => [
            for (final option in SortOption.values)
              CheckedPopupMenuItem(
                value: option,
                checked: option == sort,
                child: Text(option.label),
              ),
          ],
        ),
      ],
    );
  }
}

/// Small chips showing which filters are on, e.g. "Lahore", "3+ beds",
/// with a Clear All link.
class _ActiveFilters extends StatelessWidget {
  final List<String> labels;
  final VoidCallback onClearAll;

  const _ActiveFilters({required this.labels, required this.onClearAll});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final label in labels)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: context.colors.tint,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.colors.primary,
              ),
            ),
          ),
        TextButton(
          onPressed: onClearAll,
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: const Text('Clear All'),
        ),
      ],
    );
  }
}
