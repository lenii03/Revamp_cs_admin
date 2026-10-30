import 'package:email_validator/email_validator.dart';

/// Form validators ported 1:1 from the old CS Admin (`ConstantsUtils`), so
/// both apps accept and reject the same input with the same messages.
class AppValidators {
  AppValidators._();

  static final RegExp _illegalCharacters = RegExp(
    r"^(?!(.*[a-zA-Z0-9_]+\(.*\))|(.*[{\[(].*[\}\])]).*|(.*[a-zA-Z0-9_]+\s*([=:]).*)).*$",
  );
  static final RegExp _passwordPattern = RegExp(
    r"^(?=.*[A-Z])(?=.*[a-z])[^\s]+$",
  );

  static String? regularText(String? value, String fieldName) {
    final text = value ?? '';
    if (text.trim().isEmpty) return '$fieldName is required';
    if (!_illegalCharacters.hasMatch(text)) {
      return '$fieldName contains illegal characters';
    }
    return null;
  }

  static String? employeeId(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Employee Id is required';
    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Email is required';
    if (!EmailValidator.validate(text)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  static String? retypeEmail(String? value, String originalEmail) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Re-enter email is required';
    if (!EmailValidator.validate(text)) {
      return 'Please enter a valid email address';
    }
    if (text.toLowerCase() != originalEmail.trim().toLowerCase()) {
      return 'Email did not match';
    }
    return null;
  }

  static String? handphoneNo(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Handphone No is required';
    if (!RegExp(r'^\+?[0-9]{7,20}$').hasMatch(text)) {
      return 'Please enter a valid handphone number (7–20 digits, numbers only)';
    }
    return null;
  }

  static String? newPassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Password is required';
    if (text.length < 6 || text.length > 20) {
      return 'Password must be between 6 and 20 characters';
    }
    if (!_passwordPattern.hasMatch(text)) {
      return 'Password must combine upper and lower case letters without spaces';
    }
    return null;
  }

  static String? retypePassword(String? value, String newPassword) {
    final text = value ?? '';
    if (text.isEmpty) return 'Password is required';
    if (text.length < 6) {
      return 'Password must be between 6 and 20 characters';
    }
    if (!_passwordPattern.hasMatch(text)) {
      return 'Password must combine upper and lower case letters without spaces';
    }
    if (text != newPassword) return 'Password do not match';
    return null;
  }
}
