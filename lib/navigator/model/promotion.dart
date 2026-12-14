enum DemoPromotionBenefit { percentage, fixedDiscount, cashback }

class Promotion {
  final String id;
  final String iconKey;
  final String brand;
  final String description;
  final String note;
  final String category;
  final DateTime createdAt;
  final DateTime? validUntil;
  final DemoPromotionBenefit? demoBenefit;

  const Promotion({
    required this.id,
    required this.iconKey,
    required this.brand,
    required this.description,
    required this.note,
    required this.category,
    required this.createdAt,
    required this.validUntil,
    this.demoBenefit,
  });

  bool isActiveAt(DateTime time) => !(validUntil?.isBefore(time) ?? false);

  bool isExpiringSoonAt(DateTime time, {int withinDays = 20}) {
    final remainingDays = remainingDaysAt(time);
    return remainingDays != null &&
        isActiveAt(time) &&
        remainingDays <= withinDays;
  }

  int? remainingDaysAt(DateTime time) {
    final expiry = validUntil?.toLocal();
    if (expiry == null) return null;
    final localTime = time.toLocal();
    final today = DateTime.utc(localTime.year, localTime.month, localTime.day);
    final expiryDate = DateTime.utc(expiry.year, expiry.month, expiry.day);
    return expiryDate.difference(today).inDays;
  }
}
