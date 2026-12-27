import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/inquiry_model.dart';
import '../../models/property_model.dart';
import '../../models/purchase_request_model.dart';
import 'inquiry_details_screen.dart';
import 'listing_form_screen.dart';
import 'request_details_screen.dart';
import 'seller_property_details_screen.dart';
import 'seller_shell.dart';

/// Opens Seller panel pages on top of the tabs.
///
/// Pages opened with Navigator live outside the tabs, so the current
/// [SellerTabs] is handed to them: buttons such as "Back to My Properties"
/// can then close the page and switch to the right tab.
class SellerNav {
  SellerNav._();

  static Future<T?> push<T>(BuildContext context, Widget page) {
    final wrapped = wrapWithTabs(context, page);
    return Navigator.push<T>(
      context,
      MaterialPageRoute(builder: (_) => wrapped),
    );
  }

  /// Gives [page] the same [SellerTabs] as [context] has (if any).
  static Widget wrapWithTabs(BuildContext context, Widget page) {
    SellerTabs? tabs;
    try {
      tabs = context.read<SellerTabs>();
    } on ProviderNotFoundException {
      tabs = null;
    }
    return tabs == null
        ? page
        : ChangeNotifierProvider.value(value: tabs, child: page);
  }

  /// Closes every page above the tabs and opens [tab].
  static void backToTab(BuildContext context, int tab) {
    try {
      context.read<SellerTabs>().goTo(tab);
    } on ProviderNotFoundException {
      // Not inside the Seller panel (e.g. a test page): just close.
    }
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  static Future<void> addProperty(BuildContext context) =>
      push(context, const ListingFormScreen());

  static Future<void> editProperty(BuildContext context, Property property) =>
      push(context, ListingFormScreen(original: property));

  static Future<void> property(BuildContext context, Property property) =>
      push(context, SellerPropertyDetailsScreen(propertyId: property.id));

  static Future<void> request(BuildContext context, PurchaseRequest request) =>
      push(context, RequestDetailsScreen(requestId: request.id));

  static Future<void> inquiry(BuildContext context, Inquiry inquiry) =>
      push(context, InquiryDetailsScreen(inquiryId: inquiry.id));
}
