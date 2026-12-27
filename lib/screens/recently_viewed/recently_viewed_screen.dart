import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../routes/app_routes.dart';
import '../../services/recently_viewed_service.dart';
import '../../theme/app_palette.dart';
import '../../utils/date_formatter.dart';
import '../../widgets/animations.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/property_card.dart';

/// "Recently Viewed": the last 10 properties the user opened, newest
/// first, with the time each one was viewed. Opened from Home's View all.
class RecentlyViewedScreen extends StatelessWidget {
  const RecentlyViewedScreen({super.key});

  Future<void> _confirmClear(BuildContext context) async {
    final history = context.read<RecentlyViewedService>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear viewing history?'),
        content: const Text(
          'Recently viewed properties will be removed from this phone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) await history.clear();
  }

  @override
  Widget build(BuildContext context) {
    final history = context.watch<RecentlyViewedService>();
    final properties = history.properties;
    final viewedAt = {
      for (final view in history.views) view.propertyId: view.viewedAt,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Recently Viewed',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        actions: [
          if (properties.isNotEmpty)
            TextButton(
              onPressed: () => _confirmClear(context),
              child: const Text('Clear'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SmoothSwitcher(
        child: properties.isEmpty
            ? const Padding(
                key: ValueKey('empty'),
                padding: EdgeInsets.all(24),
                child: EmptyState(
                  icon: Icons.history,
                  title: 'No viewing history yet',
                  message:
                      'Properties you open will appear here, so you can '
                      'find them again quickly.',
                ),
              )
            : ListView.separated(
                key: const ValueKey('list'),
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                itemCount: properties.length,
                separatorBuilder: (_, _) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final property = properties[index];
                  final tag = 'recent-${property.id}';
                  return FadeSlideIn(
                    index: index,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 6),
                          child: Text(
                            'Viewed ${DateFormatter.relative(viewedAt[property.id]!)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: context.colors.textSecondary,
                            ),
                          ),
                        ),
                        PropertyCard(
                          property: property,
                          heroTag: tag,
                          onTap: () => AppRoutes.openPropertyDetails(
                            context,
                            property,
                            heroTag: tag,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
