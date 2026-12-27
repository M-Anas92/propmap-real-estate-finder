/// Form validators used by the Login, Sign Up, Forgot Password and
/// Edit Profile forms.
///
/// Each function returns null when the value is valid, or an error message
/// that Flutter shows under the field.
class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

  /// Pakistani mobile numbers: 03001234567, +923001234567, +92 300 1234567.
  static final RegExp _pkPhoneRegex = RegExp(r'^(\+92|0)3\d{9}$');

  static String? fullName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Please enter your full name';
    if (name.length < 3) return 'Name must be at least 3 characters';
    if (!RegExp(r"^[a-zA-Z .'-]+$").hasMatch(name)) {
      return 'Name can only contain letters and spaces';
    }
    return null;
  }

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Please enter your email';
    if (!_emailRegex.hasMatch(email)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  static String? phone(String? value) {
    // Spaces and dashes are allowed while typing, so remove them first.
    final phone = (value ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (phone.isEmpty) return 'Please enter your phone number';
    if (!_pkPhoneRegex.hasMatch(phone)) {
      return 'Enter a valid number, e.g. 03001234567';
    }
    return null;
  }

  /// Login only needs "not empty"; strength rules apply at Sign Up.
  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return 'Please enter your password';
    return null;
  }

  static String? newPassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Please enter a password';
    if (password.length < 8) return 'Password must be at least 8 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(password) ||
        !RegExp(r'\d').hasMatch(password)) {
      return 'Use both letters and numbers';
    }
    return null;
  }

  /// Returns a validator that checks the value equals [password()].
  /// A function is used so it reads the latest password text.
  static String? Function(String?) confirmPassword(String Function() password) {
    return (value) {
      if (value == null || value.isEmpty) return 'Please confirm your password';
      if (value != password()) return 'Passwords do not match';
      return null;
    };
  }
}
