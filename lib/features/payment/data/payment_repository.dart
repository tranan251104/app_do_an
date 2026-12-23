import 'package:dio/dio.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_client.dart';
import '../../../core/util/idempotency_key.dart';

class PaymentRepository {
  final ApiClient api;

  PaymentRepository(this.api);

  static const _utilityDemo = '/payments/utility-demo';

  Future<Map<String, dynamic>> quoteUtilityDemo(Map<String, dynamic> order) =>
      _postUtilityDemo('$_utilityDemo/quote', data: order);

  Future<Map<String, dynamic>> prepareUtilityDemo(
    Map<String, dynamic> order,
    String idempotencyKey,
  ) => _postUtilityDemo(
    '$_utilityDemo/prepare',
    data: order,
    options: Options(headers: {'Idempotency-Key': idempotencyKey}),
  );

  Future<Map<String, dynamic>> renewUtilityDemo(String id) =>
      _postUtilityDemo('$_utilityDemo/$id/renew');

  Future<Map<String, dynamic>> confirmUtilityDemo(
    String id,
    Map<String, String> proof,
  ) => _postUtilityDemo('$_utilityDemo/$id/confirm', data: proof);

  Future<Map<String, dynamic>> _postUtilityDemo(
    String route, {
    Object? data,
    Options? options,
  }) async {
    try {
      final response = await api.dio.post<Map<String, dynamic>>(
        route,
        data: data,
        options: options,
      );
      final body = response.data?['data'];
      if (body is! Map) {
        throw const FormatException('Missing demo payment response');
      }
      return Map<String, dynamic>.from(body);
    } catch (error) {
      throw ApiClient.mapError(error);
    }
  }

  /// Creates a DEV/LOCAL ANPAY payment intent.
  ///
  /// The backend owns the amount, transaction, ledger and wallet update.
  /// Flutter only receives a checkoutUrl and opens the ANPAY gateway page.
  Future<Map<String, dynamic>> createAnPayGatewayTopup(int amount) async {
    final key = IdempotencyKey.generate();
    AppLogger.repo('PAYMENT', 'ANPAY GATEWAY TOPUP create start', {
      'amount': amount,
      'idempotencyKey': AppLogger.mask(key),
    });

    try {
      final response = await api.dio.post<Map<String, dynamic>>(
        '/payments/topups/mock',
        options: Options(headers: {'Idempotency-Key': key}),
        data: {'amount': amount},
      );

      final rawData = response.data?['data'];
      if (rawData is! Map) {
        throw const FormatException(
          'Backend payment response has no data object',
        );
      }

      final data = Map<String, dynamic>.from(rawData);
      AppLogger.success('PAYMENT', 'ANPAY GATEWAY TOPUP create success', {
        'paymentIntentId': AppLogger.mask(data['paymentIntentId']?.toString()),
        'orderCode': data['orderCode']?.toString(),
        'amount': data['amount'],
        'status': data['status']?.toString(),
        'checkoutUrlPresent':
            (data['checkoutUrl']?.toString().isNotEmpty ?? false),
      });
      return data;
    } catch (error, stackTrace) {
      AppLogger.error(
        'PAYMENT',
        'ANPAY GATEWAY TOPUP create failed',
        error: error,
        stackTrace: stackTrace,
        data: {'amount': amount},
      );
      throw ApiClient.mapError(error);
    }
  }
}
