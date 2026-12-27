import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The two panels of PropMap.
enum AccountRole { buyer, seller }

extension AccountRoleLabel on AccountRole {
  String get label => this == AccountRole.buyer ? 'Buyer' : 'Seller';
}

/// Remembers which panel the user picked on "How will you use PropMap?".
///
/// The choice is a display preference saved on this phone
/// (shared_preferences), not a permission: what a seller may change is
/// checked by Firebase security rules (only the owner of a listing can edit
/// it or decide on its requests).
class RoleService extends ChangeNotifier {
  static const String _key = 'account_role';

  AccountRole _role = AccountRole.buyer;

  AccountRole get role => _role;
  bool get isSeller => _role == AccountRole.seller;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _role = prefs.getString(_key) == AccountRole.seller.name
        ? AccountRole.seller
        : AccountRole.buyer;
    notifyListeners();
  }

  Future<void> setRole(AccountRole role) async {
    _role = role;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, role.name);
  }
}
