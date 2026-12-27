/// The signed-in user's basic profile.
///
/// Stored in Firestore at users/{uid} (see ProfileService).
class UserProfile {
  final String fullName;
  final String email;
  final String phone;

  const UserProfile({
    required this.fullName,
    required this.email,
    required this.phone,
  });

  /// Used while no one is signed in, or before the profile has loaded.
  static const UserProfile empty = UserProfile(
    fullName: '',
    email: '',
    phone: '',
  );

  /// Letters for the profile picture: "Ali Khan" -> "AK".
  String get initials {
    final letters = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    return letters.isEmpty ? '?' : letters;
  }

  /// First name for the Home greeting ("Welcome, Ali").
  String get firstName {
    final parts = fullName.trim().split(' ');
    return parts.first.isEmpty ? 'there' : parts.first;
  }

  /// Returns a copy with some fields changed (used by Edit Profile).
  UserProfile copyWith({String? fullName, String? email, String? phone}) {
    return UserProfile(
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
    );
  }

  /// Converts to a Map so it can be saved in Firestore.
  Map<String, String> toMap() => {
    'fullName': fullName,
    'email': email,
    'phone': phone,
  };

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      fullName: map['fullName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
    );
  }
}
