import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'routes/app_routes.dart';
import 'services/backend/app_database.dart';
import 'services/session.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';

/// Root widget of PropMap.
///
/// [MultiProvider] makes the services available to every screen below it,
/// so any widget can call `context.watch<FavoritesService>()`.
class PropMapApp extends StatelessWidget {
  final AppServices services;

  const PropMapApp({super.key, required this.services});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppDatabase>.value(value: services.database),
        ChangeNotifierProvider.value(value: services.auth),
        ChangeNotifierProvider.value(value: services.theme),
        ChangeNotifierProvider.value(value: services.properties),
        ChangeNotifierProvider.value(value: services.favorites),
        ChangeNotifierProvider.value(value: services.profile),
        ChangeNotifierProvider.value(value: services.compare),
        ChangeNotifierProvider.value(value: services.recentlyViewed),
        ChangeNotifierProvider.value(value: services.inquiries),
        ChangeNotifierProvider.value(value: services.requests),
        ChangeNotifierProvider.value(value: services.role),
        ChangeNotifierProvider.value(value: services.seller),
        ChangeNotifierProvider.value(value: services.chat),
      ],
      // Consumer rebuilds MaterialApp when the user switches Light/Dark.
      child: Consumer<ThemeService>(
        builder: (context, theme, _) => MaterialApp(
          title: 'PropMap – Real Estate Finder',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: theme.mode,
          initialRoute: AppRoutes.splash,
          routes: AppRoutes.routes,
          // Status bar and Android navigation bar follow the theme too.
          builder: (context, child) {
            final dark = Theme.of(context).brightness == Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: dark
                    ? Brightness.light
                    : Brightness.dark,
                statusBarBrightness: dark ? Brightness.dark : Brightness.light,
                systemNavigationBarColor: Theme.of(
                  context,
                ).scaffoldBackgroundColor,
                systemNavigationBarIconBrightness: dark
                    ? Brightness.light
                    : Brightness.dark,
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
        ),
      ),
    );
  }
}
