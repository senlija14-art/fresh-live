class AuthService {
  bool isValidName(String name) {
    return name.trim().length >= 3;
  }

  bool isValidPhone(String phone) {
    final cleanedPhone = phone.replaceAll(
      RegExp(r'[\s-]'),
      '',
    );

    return RegExp(r'^01[3-9]\d{8}$').hasMatch(cleanedPhone);
  }

  bool isValidPin(String pin) {
    return RegExp(r'^\d{4}$').hasMatch(pin);
  }

  String validateLogin({
    required String phone,
    required String pin,
  }) {
    if (!isValidPhone(phone)) {
      return 'সঠিক মোবাইল নম্বর দিন';
    }

    if (!isValidPin(pin)) {
      return '৪ সংখ্যার PIN দিন';
    }

    return '';
  }
}
