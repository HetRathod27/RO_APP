class PhoneValidator {
  static final RegExp _indianPhoneRegex = RegExp(r'^[6-9]\d{9}$');

  /// Validates a 10-digit Indian mobile number starting with 6, 7, 8, or 9
  static bool isValidIndianPhone(String? phone) {
    if (phone == null) return false;
    final clean = PhoneValidator.clean(phone);
    return _indianPhoneRegex.hasMatch(clean);
  }

  static bool isValid(String? phone) => isValidIndianPhone(phone);

  static String asciiDigits(String text) => text.replaceAllMapped(
    RegExp('[૦-૯]'),
    (m) => (m[0]!.codeUnitAt(0) - 0xae6).toString(),
  );

  /// Cleans the phone number to standard 10 digits
  static String clean(String phone) {
    return asciiDigits(
      phone,
    ).replaceAll(RegExp(r'[\s-]'), '').replaceFirst(RegExp(r'^(\+91|0)'), '');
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
