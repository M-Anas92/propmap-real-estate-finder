import 'dart:typed_data';

import '../../models/chat_model.dart';
import '../../models/inquiry_model.dart';
import '../../models/listing_draft.dart';
import '../../models/property_model.dart';
import '../../models/purchase_request_model.dart';
import '../../models/user_model.dart';

/// A user's saved document: profile plus settings.
class UserRecord {
  final UserProfile profile;
  final bool notificationsEnabled;

  const UserRecord({required this.profile, required this.notificationsEnabled});
}

/// Everything the app reads from or writes to its online database.
///
/// The real app uses [FirestoreDatabase]; tests use an in-memory version.
abstract class AppDatabase {
  /// All property listings, newest first.
  Future<List<Property>> fetchProperties();

  /// The user's profile document, or null if it does not exist yet.
  Future<UserRecord?> loadUser(String uid);

  Future<void> saveUser(String uid, UserRecord record);

  Future<Set<String>> loadFavoriteIds(String uid);

  Future<void> addFavorite(String uid, String propertyId);

  Future<void> removeFavorite(String uid, String propertyId);

  /// Saves a "Contact Owner" message and returns the saved inquiry.
  Future<Inquiry> sendEnquiry({
    required String uid,
    required UserProfile sender,
    required Property property,
    required String message,
  });

  /// The user's own inquiries, newest first.
  Future<List<Inquiry>> loadInquiries(String uid);

  /// Saves a Buy/Rent request and returns it with its new ID.
  Future<PurchaseRequest> submitPurchaseRequest(
    String uid,
    PurchaseRequest request,
  );

  /// The user's own Buy/Rent requests, newest first.
  Future<List<PurchaseRequest>> loadPurchaseRequests(String uid);

  /// Marks one of the user's requests as cancelled.
  Future<void> cancelPurchaseRequest(String uid, String requestId);

  // ----- Seller panel -----

  /// Saves a new listing owned by [uid] (status Active), uploads its photos
  /// and returns it as buyers will see it.
  Future<Property> publishProperty({
    required String uid,
    required UserProfile seller,
    required ListingDraft draft,
  });

  /// Saves the seller's changes to [original]; returns the updated listing.
  Future<Property> updateProperty({
    required Property original,
    required ListingDraft draft,
  });

  /// Active / Sold / Rented.
  Future<void> setPropertyStatus(String propertyId, PropertyStatus status);

  /// Removes the listing and its uploaded photos.
  Future<void> deleteProperty(Property property);

  /// Bytes of an uploaded photo (`photo:<id>`), or null if it is missing.
  Future<Uint8List?> loadPhoto(String photoId);

  /// Saves a photo under a fixed ID (used for the seller's profile photo).
  Future<void> savePhoto(String photoId, String ownerId, Uint8List bytes);

  /// Inquiries buyers sent about listings owned by [uid], newest first.
  Future<List<Inquiry>> loadSellerInquiries(String uid);

  /// Reviewed / Responded (status only – no message is sent).
  Future<void> setInquiryStatus(String inquiryId, String status);

  /// Buy / Rent requests for listings owned by [uid], newest first.
  Future<List<PurchaseRequest>> loadSellerRequests(String uid);

  /// Accepted / Rejected / Unavailable.
  Future<void> setRequestStatus(String requestId, String status);

  // ----- Buyer <-> seller chat -----

  /// Live list of every conversation [uid] takes part in (as buyer or
  /// seller). Emits again whenever one of them changes.
  Stream<List<ChatThread>> watchChats(String uid);

  /// Live list of the messages in one conversation, oldest first.
  Stream<List<ChatMessage>> watchMessages(String chatId);

  /// Returns the conversation about [property] with [buyerId], creating it
  /// (with no messages) the first time.
  Future<ChatThread> openChat({
    required Property property,
    required String buyerId,
    required String buyerName,
  });

  /// Adds a message and updates the conversation's last-message preview.
  Future<void> sendMessage({
    required ChatThread thread,
    required String senderId,
    required String text,
  });

  /// Remembers that [uid] has read the conversation up to now.
  Future<void> markChatRead(ChatThread thread, String uid);
}
