import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/chat_service.dart';
import '../../services/main_tab_controller.dart';
import '../../services/search_service.dart';
import '../../routes/app_routes.dart';
import '../../services/compare_service.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_palette.dart';
import '../../widgets/bottom_navigation.dart';
import '../chat/messages_screen.dart';
import '../favorites/favorites_screen.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../search/search_screen.dart';

/// The main app after login: 5 tabs + the rounded bottom navigation.
///
/// Why IndexedStack? It keeps all the tabs alive, so switching tabs keeps
/// each tab's scroll position and typed text. Property Details is pushed
/// on top of this whole shell, so pressing Back returns to the same tab
/// exactly as the user left it.
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    // These two only matter inside the main app, so they are created here
    // (fresh after every login) instead of in app.dart.
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => MainTabController()),
        ChangeNotifierProvider(create: (_) => SearchService()),
      ],
      child: const _MainShellView(),
    );
  }
}

class _MainShellView extends StatelessWidget {
  const _MainShellView();

  @override
  Widget build(BuildContext context) {
    final tabs = context.watch<MainTabController>();
    final unread = context.select<ChatService, int>(
      (chat) => chat.unreadCount(seller: false),
    );

    // Android Back on Search/Favorites/Profile goes to Home first
    // instead of closing the app.
    return PopScope(
      canPop: tabs.index == MainTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) tabs.goTo(MainTab.home);
      },
      child: Scaffold(
        // Lets content scroll behind the floating, rounded navigation bar.
        extendBody: true,
        body: _TabFade(
          index: tabs.index,
          child: IndexedStack(
            index: tabs.index,
            children: const [
              HomeScreen(),
              SearchScreen(),
              MessagesScreen(),
              FavoritesScreen(),
              ProfileScreen(),
            ],
          ),
        ),
        bottomNavigationBar: AppBottomNavigation(
          currentIndex: tabs.index,
          onTap: tabs.goTo,
          badges: {MainTab.messages: unread},
        ),
        // "Compare (2)" button floats above the navigation bar while
        // properties are selected for comparison.
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: const _CompareBar(),
      ),
    );
  }
}

/// Plays a short fade-and-rise each time the selected tab changes, so
/// switching tabs feels smooth instead of an instant jump.
class _TabFade extends StatefulWidget {
  final int index;
  final Widget child;

  const _TabFade({required this.index, required this.child});

  @override
  State<_TabFade> createState() => _TabFadeState();
}

class _TabFadeState extends State<_TabFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.medium,
    value: 1, // the first tab is shown without animation
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.standard,
  );

  @override
  void didUpdateWidget(_TabFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index && !AppMotion.reduced(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.2, end: 1).animate(_curve),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.015),
          end: Offset.zero,
        ).animate(_curve),
        child: widget.child,
      ),
    );
  }
}

/// Pill button that opens the Compare screen; pops in when the first
/// property is added and disappears when the comparison is empty.
class _CompareBar extends StatelessWidget {
  const _CompareBar();

  @override
  Widget build(BuildContext context) {
    final count = context.watch<CompareService>().count;
    return AnimatedScale(
      scale: count == 0 ? 0 : 1,
      duration: AppMotion.medium,
      curve: count == 0 ? Curves.easeIn : AppMotion.pop,
      child: count == 0
          ? const SizedBox.shrink()
          : FloatingActionButton.extended(
              heroTag: null, // avoids Hero clashes with other screens
              onPressed: () => AppRoutes.openCompare(context),
              backgroundColor: context.colors.primary,
              foregroundColor: context.colors.onPrimary,
              icon: const Icon(Icons.compare_arrows),
              label: Text('Compare ($count)'),
            ),
    );
  }
}
