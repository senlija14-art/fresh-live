class PaymentService {
  bool isValidAmount(int amount) {
    return amount > 0;
  }

  int calculateCoins({
    required int amountInTaka,
    required int coinsPerTaka,
  }) {
    if (amountInTaka <= 0 || coinsPerTaka <= 0) {
      return 0;
    }

    return amountInTaka * coinsPerTaka;
  }

  String validatePayment({
    required int amountInTaka,
    required String paymentMethod,
  }) {
    if (amountInTaka <= 0) {
      return 'সঠিক টাকার পরিমাণ দিন';
    }

    if (paymentMethod.trim().isEmpty) {
      return 'পেমেন্ট পদ্ধতি নির্বাচন করুন';
    }

    return '';
  }
}
