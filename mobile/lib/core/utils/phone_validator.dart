class PhoneValidator {
  static final RegExp _indianPhoneRegex = RegExp(r'^[6-9]\d{9}$');

  /// Validates a 10-digit Indian mobile number starting with 6, 7, 8, or 9
  static bool isValidIndianPhone(String? phone) {
    if (phone == null) return false;
    final clean = phone.trim().replaceAll(' ', '').replaceAll('-', '').replaceAll('+91', '');
    return _indianPhoneRegex.hasMatch(clean);
  }

  static bool isValid(String? phone) => isValidIndianPhone(phone);

  /// Cleans the phone number to standard 10 digits
  static String clean(String phone) {
    return phone.trim().replaceAll(' ', '').replaceAll('-', '').replaceAll('+91', '');
  }

  static String format(String phone) {
    final c = clean(phone);
    if (c.length == 10) {
      return '+91 ${c.substring(0, 5)} ${c.substring(5)}';
    }
    return phone;
  }

  static String? validate(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    if (!isValidIndianPhone(value)) {
      return 'Enter a valid 10-digit Indian mobile number';
    }
    return null;
  }
}

