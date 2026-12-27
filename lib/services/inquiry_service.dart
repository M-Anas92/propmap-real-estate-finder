import 'package:flutter/foundation.dart';

import '../models/inquiry_model.dart';
import '../models/property_model.dart';
import '../models/user_model.dart';
import 'backend/app_database.dart';
import 'property_service.dart' show LoadStatus;

/// The user's "Contact Owner" inquiries (Profile → My Inquiries).
///
/// Each inquiry is saved in the user's Firebase data with its property ID
/// and date. Listing owners are sample data, so nobody actually replies:
/// the app says "saved", never "sent to the owner".
class InquiryService extends ChangeNotifier {
  final AppDatabase _db;

  InquiryService(this._db);

  String? _uid;
  List<Inquiry> _inquiries = [];
  LoadStatus _status = LoadStatus.idle;

  List<Inquiry> get inquiries => List.unmodifiable(_inquiries);
  LoadStatus get status => _status;

  /// Loads the inquiries of user [uid], or clears them on sign-out.
  Future<void> loadFor(String? uid) async {
    _uid = uid;
    _inquiries = [];
    _status = uid == null ? LoadStatus.idle : LoadStatus.loading;
    notifyListeners();
    if (uid == null) return;
    try {
      final list = await _db.loadInquiries(uid);
      if (_uid != uid) return;
      _inquiries = list;
      _status = LoadStatus.ready;
    } catch (e) {
      debugPrint('Could not load inquiries: $e');
      if (_uid != uid) return;
      _status = LoadStatus.error;
    }
    notifyListeners();
  }

  Future<void> reload() => loadFor(_uid);

  /// Saves a new inquiry; throws if it could not be saved.
  Future<Inquiry> submit({
    required Property property,
    required UserProfile sender,
    required String message,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Not signed in');
    final inquiry = await _db.sendEnquiry(
      uid: uid,
      sender: sender,
      property: property,
      message: message,
    );
    _inquiries = [inquiry, ..._inquiries];
    notifyListeners();
    return inquiry;
  }
}
