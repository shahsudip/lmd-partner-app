class AppValidators {
  static String? required(String? value) {
    if (value == null || value.trim().isEmpty) return 'Required';
    return null;
  }

  static String? email(String? value) {
    final error = required(value);
    if (error != null) return error;
    final email = value!.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return 'Enter a valid email';
    }
    return null;
  }

  static String? phone(String? value) {
    final error = required(value);
    if (error != null) return error;
    if (!RegExp(r'^\+91[6-9]\d{9}$').hasMatch(value!.trim())) {
      return 'Use +91 followed by 10 digits';
    }
    return null;
  }

  static String? pan(String? value) {
    if (required(value) != null) return 'Required';
    if (!RegExp(r'^[A-Z]{5}\d{4}[A-Z]$').hasMatch(value!.trim())) {
      return 'Enter a valid PAN';
    }
    return null;
  }

  static String? gstOrNotApplicable(String? value) {
    if (required(value) != null) return 'Required';
    final normalized = value!.trim().toUpperCase();
    if (normalized == 'NOT_APPLICABLE') return null;
    if (!RegExp(r'^\d{2}[A-Z]{5}\d{4}[A-Z][1-9A-Z]Z[A-Z0-9]$')
        .hasMatch(normalized)) {
      return 'Enter GSTIN or NOT_APPLICABLE';
    }
    return null;
  }

  static String? ifsc(String? value) {
    if (required(value) != null) return 'Required';
    if (!RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch(value!.trim())) {
      return 'Enter a valid IFSC';
    }
    return null;
  }

  static String? accountNumber(String? value) {
    if (required(value) != null) return 'Required';
    if (!RegExp(r'^\d{6,20}$').hasMatch(value!.trim())) {
      return 'Enter 6 to 20 digits';
    }
    return null;
  }

  static String? pinCode(String? value) {
    if (required(value) != null) return 'Required';
    if (!RegExp(r'^\d{6}$').hasMatch(value!.trim())) {
      return 'Enter a 6-digit PIN code';
    }
    return null;
  }

  static String? positiveNumber(String? value) {
    if (required(value) != null) return 'Required';
    final number = num.tryParse(value!.trim());
    if (number == null || !number.isFinite || number <= 0) {
      return 'Enter a positive number';
    }
    return null;
  }

  static String? latitude(String? value) =>
      _coordinate(value, -90, 90, 'Enter a latitude between -90 and 90');

  static String? longitude(String? value) =>
      _coordinate(value, -180, 180, 'Enter a longitude between -180 and 180');

  static String? _coordinate(
    String? value,
    double minimum,
    double maximum,
    String message,
  ) {
    final error = required(value);
    if (error != null) return error;
    final number = double.tryParse(value!.trim());
    if (number == null ||
        !number.isFinite ||
        number < minimum ||
        number > maximum) {
      return message;
    }
    return null;
  }

  static String? positiveInteger(String? value) {
    if (required(value) != null) {
      return 'Required';
    }
    final trimmed = value?.trim() ?? '';
    final number = int.tryParse(trimmed);
    if (number == null || number < 1) {
      return 'Enter a whole number of 1 or more';
    }
    return null;
  }

  static String? stayDate(String? value) {
    if (required(value) != null) {
      return 'Required';
    }
    final trimmed = value?.trim() ?? '';
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(trimmed)) {
      return 'Use YYYY-MM-DD';
    }
    final components = trimmed.split('-').map(int.parse).toList();
    final date = DateTime.utc(components[0], components[1], components[2]);
    if (date.year != components[0] ||
        date.month != components[1] ||
        date.day != components[2]) {
      return 'Enter a valid date';
    }
    final today = DateTime.now();
    final start = DateTime.utc(today.year, today.month, today.day);
    if (date.isBefore(start)) return 'Choose today or a future date';
    return null;
  }
}
