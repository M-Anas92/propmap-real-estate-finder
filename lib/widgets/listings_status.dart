import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/property_service.dart';
import 'empty_state.dart';
import '../theme/app_palette.dart';

/// Shown instead of a property list while the listings are downloading,
/// or when downloading failed (e.g. no internet).
///
/// Returns null when the listings are ready, so screens can write:
/// `ListingsStatus.of(context) ?? MyList(...)`.
class ListingsStatus {
  static Widget? of(BuildContext context) {
    final properties = context.watch<PropertyService>();
    switch (properties.status) {
      case LoadStatus.idle:
      case LoadStatus.loading:
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(
            child: CircularProgressIndicator(color: context.colors.primary),
          ),
        );
      case LoadStatus.error:
        return EmptyState(
          icon: Icons.wifi_off,
          title: 'Could not load properties',
          message: 'Please check your internet connection and try again.',
          actionLabel: 'Try again',
          onAction: properties.load,
        );
      case LoadStatus.ready:
        return null;
    }
  }
}
