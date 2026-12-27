import 'package:flutter/foundation.dart';

/// Which bottom-navigation tab is open.
///
/// Kept in a small ChangeNotifier so any screen can switch tabs,
/// e.g. Home's Search button calls `goTo(MainTab.search)`.
class MainTabController extends ChangeNotifier {
  int _index = MainTab.home;

  int get index => _index;

  void goTo(int tab) {
    if (tab == _index) return;
    _index = tab;
    notifyListeners();
  }
}

/// Tab numbers, so code says `MainTab.search` instead of a magic `1`.
class MainTab {
  MainTab._();

  static const int home = 0;
  static const int search = 1;
  static const int messages = 2;
  static const int favorites = 3;
  static const int profile = 4;
}
