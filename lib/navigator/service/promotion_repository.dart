import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/navigator/model/promotion.dart';

abstract interface class PromotionRepository {
  Future<List<Promotion>> fetchPromotions();
}

class BackendPromotionRepository implements PromotionRepository {
  @override
  Future<List<Promotion>> fetchPromotions() async {
    final rows = await AppServices.catalog.promotions();
    final demoBenefits = DemoPromotionBenefit.values.asNameMap();

    return rows.map((row) {
      final category = row['category'] as String? ?? 'Khác';
      final validFrom = row['validFrom'] as String?;
      final validUntil = row['validUntil'] as String?;

      return Promotion(
        id: row['id'] as String,
        iconKey: switch (row['code']) {
          'ANPAY_DEMO_PERCENT' ||
          'ANPAY_DEMO_FIXED' ||
          'ANPAY_DEMO_CASHBACK' ||
          'WELCOME10' ||
          'DATA5' => 'anpay',
          _ => _iconKey(category),
        },
        brand: row['title'] as String,
        description: row['description'] as String? ?? '',
        note: '',
        category: category,
        createdAt: validFrom == null
            ? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true)
            : DateTime.parse(validFrom).toLocal(),
        validUntil: validUntil == null
            ? null
            : DateTime.parse(validUntil).toLocal(),
        demoBenefit:
            demoBenefits[row['demoBenefit']] ??
            switch (row['code']) {
              'WELCOME10' ||
              'ANPAY_DEMO_PERCENT' => DemoPromotionBenefit.percentage,
              'DATA5' ||
              'ANPAY_DEMO_FIXED' => DemoPromotionBenefit.fixedDiscount,
              'ANPAY_DEMO_CASHBACK' => DemoPromotionBenefit.cashback,
              _ => null,
            },
      );
    }).toList();
  }
}

String _iconKey(String category) {
  final value = category.toLowerCase();
  if (value.contains('du lịch')) return 'flight';
  if (value.contains('di chuyển')) return 'car';
  if (value.contains('ăn')) return 'food';
  if (value.contains('công nghệ')) return 'devices';
  if (value.contains('giải trí')) return 'ticket';
  if (value.contains('sức khỏe')) return 'hospital';
  if (value.contains('giáo dục')) return 'school';
  return 'shopping_bag';
}
