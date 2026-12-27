import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/chat_service.dart';
import '../../widgets/bottom_navigation.dart';
import '../chat/messages_screen.dart';
import 'seller_dashboard_screen.dart';
import 'my_properties_screen.dart';
import 'buyer_inquiries_screen.dart';
import 'purchase_requests_screen.dart';
import 'seller_profile_screen.dart';

/// Which Seller panel tab is open. Screens call `goTo` to switch tabs
/// (e.g. the dashboard's "My Properties" quick action).
class SellerTabs extends ChangeNotifier {
  static const int overview = 0;
  static const int listings = 1;
  static const int inquiries = 2;
  static const int requests = 3;
  static const int messages = 4;
  static const int profile = 5;

  int _index = overview;
  int get index => _index;

  void goTo(int index) {
    if (index == _index) return;
    _index = index;
    notifyListeners();
  }
}

/// The Seller panel after sign-in: 6 tabs and the same rounded, floating
/// bottom navigation as the buyer app.
class SellerShell extends StatelessWidget {
  const SellerShell({super.key});

  static const List<AppNavItem> items = [
    AppNavItem(Icons.home_outlined, Icons.home_rounded, 'Overview'),
    AppNavItem(Icons.grid_view_outlined, Icons.grid_view_rounded, 'Listings'),
    AppNavItem(Icons.chat_bubble_outline, Icons.chat_bubble, 'Inquiries'),
    AppNavItem(Icons.description_outlined, Icons.description, 'Requests'),
    AppNavItem(Icons.forum_outlined, Icons.forum, 'Messages'),
    AppNavItem(Icons.person_outline, Icons.person, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SellerTabs(),
      child: Builder(
        builder: (context) {
          final tabs = context.watch<SellerTabs>();
          final unread = context.select<ChatService, int>(
            (chat) => chat.unreadCount(seller: true),
          );
          return PopScope(
            // Back on another tab returns to Overview first.
            canPop: tabs.index == SellerTabs.overview,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) tabs.goTo(SellerTabs.overview);
            },
            child: Scaffold(
              extendBody: true,
              body: IndexedStack(
                index: tabs.index,
                children: const [
                  SellerDashboardScreen(),
                  MyPropertiesScreen(),
                  BuyerInquiriesScreen(),
                  PurchaseRequestsScreen(),
                  MessagesScreen(asSeller: true),
                  SellerProfileScreen(),
                ],
              ),
              bottomNavigationBar: AppBottomNavigation(
                items: items,
                currentIndex: tabs.index,
                onTap: tabs.goTo,
                badges: {SellerTabs.messages: unread},
              ),
            ),
          );
        },
      ),
    );
  }
}
