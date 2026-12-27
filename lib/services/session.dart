import 'auth_service.dart';
import 'chat_service.dart';
import 'backend/app_database.dart';
import 'compare_service.dart';
import 'favorites_service.dart';
import 'inquiry_service.dart';
import 'profile_service.dart';
import 'property_service.dart';
import 'purchase_request_service.dart';
import 'recently_viewed_service.dart';
import 'role_service.dart';
import 'seller_service.dart';
import 'theme_service.dart';

/// All of PropMap's services, created together in one place.
///
/// main.dart builds this with the real Firebase backends; tests build it
/// with in-memory fakes. app.dart then shares every service with the
/// screens through Provider.
class AppServices {
  final AppDatabase database;
  final AuthService auth;
  final ThemeService theme;
  final PropertyService properties;
  final FavoritesService favorites;
  final ProfileService profile;
  final CompareService compare;
  final RecentlyViewedService recentlyViewed;
  final InquiryService inquiries;
  final PurchaseRequestService requests;
  final RoleService role;
  final SellerService seller;
  final ChatService chat;

  AppServices._({
    required this.database,
    required this.auth,
    required this.theme,
    required this.properties,
    required this.favorites,
    required this.profile,
    required this.compare,
    required this.recentlyViewed,
    required this.inquiries,
    required this.requests,
    required this.role,
    required this.seller,
    required this.chat,
  });

  factory AppServices({
    required AuthService auth,
    required AppDatabase database,
    ThemeService? theme,
    RoleService? role,
  }) {
    final properties = PropertyService(database);
    return AppServices._(
      database: database,
      auth: auth,
      theme: theme ?? ThemeService(),
      properties: properties,
      favorites: FavoritesService(database, properties),
      profile: ProfileService(database),
      compare: CompareService(properties),
      recentlyViewed: RecentlyViewedService(properties),
      inquiries: InquiryService(database),
      requests: PurchaseRequestService(database),
      role: role ?? RoleService(),
      seller: SellerService(database, properties),
      chat: ChatService(database),
    );
  }

  /// Restores the saved theme and the signed-in account, then starts
  /// following sign-in / sign-out (see [connectServices]).
  Future<void> start() async {
    await theme.load();
    await role.load();
    await auth.load();
    connectServices(
      auth: auth,
      profile: profile,
      favorites: favorites,
      properties: properties,
      compare: compare,
      recentlyViewed: recentlyViewed,
      inquiries: inquiries,
      requests: requests,
      seller: seller,
      chat: chat,
    );
  }
}

/// Loads the right data whenever someone signs in or out:
/// * sign in  -> download listings, profile, favorites, inquiries and
///               requests of that user, and read their viewing history
/// * sign out -> forget them, so the next user starts clean
void connectServices({
  required AuthService auth,
  required ProfileService profile,
  required FavoritesService favorites,
  required PropertyService properties,
  CompareService? compare,
  RecentlyViewedService? recentlyViewed,
  InquiryService? inquiries,
  PurchaseRequestService? requests,
  SellerService? seller,
  ChatService? chat,
}) {
  String? lastUid;
  var firstRun = true;

  void sync() {
    final user = auth.user;
    if (!firstRun && user?.uid == lastUid) return; // nothing changed
    firstRun = false;
    lastUid = user?.uid;

    profile.loadFor(user);
    favorites.loadFor(user?.uid);
    compare?.clear();
    recentlyViewed?.loadFor(user?.uid);
    inquiries?.loadFor(user?.uid);
    requests?.loadFor(user?.uid);
    seller?.loadFor(user?.uid);
    chat?.loadFor(user?.uid);
    if (user != null) {
      properties.load();
    } else {
      properties.clear();
    }
  }

  auth.addListener(sync);
  sync();
}
