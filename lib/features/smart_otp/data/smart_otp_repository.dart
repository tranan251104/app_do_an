import 'package:app_do_an/core/network/api_client.dart';

class SmartOtpRepository {
  final ApiClient api;
  SmartOtpRepository(this.api);

  Future<Map<String, dynamic>> status() async => _get('/smart-otp/status');
  static bool supportsSignedEnrollment(Map<String, dynamic> status) =>
      status['enrollmentChannel'] == 'SIGNED_DEVICE_DEMO';

  Future<Map<String, dynamic>> authorization(String transactionId) async =>
      _get('/smart-otp/transactions/$transactionId');
  Future<Map<String, dynamic>> beginEnrollment(String publicKey) async =>
      _post('/smart-otp/enroll/start', {'publicKey': publicKey});
  Future<Map<String, dynamic>> confirmEnrollment(
    String deviceId,
    String otp,
  ) async =>
      _post('/smart-otp/enroll/confirm', {'deviceId': deviceId, 'otp': otp});
  Future<Map<String, dynamic>> beginSignedEnrollment(String publicKey) =>
      _post('/smart-otp/enroll/signed/start', {'publicKey': publicKey});

  Future<Map<String, dynamic>> confirmSignedEnrollment({
    required String deviceId,
    required String signature,
    required String code,
  }) => _post('/smart-otp/enroll/signed/confirm', {
    'deviceId': deviceId,
    'signature': signature,
    'smartOtpCode': code,
  });
  Future<void> revoke(String deviceId) async {
    try {
      await api.dio.delete('/smart-otp/devices/$deviceId');
    } catch (error) {
      throw ApiClient.mapError(error);
    }
  }

  Future<Map<String, dynamic>> _get(String path) async {
    try {
      final response = await api.dio.get<Map<String, dynamic>>(path);
      return Map<String, dynamic>.from(response.data?['data'] as Map);
    } catch (error) {
      throw ApiClient.mapError(error);
    }
  }

  Future<Map<String, dynamic>> _post(
      String path, Map<String, dynamic> payload) async {
    try {
      final response = await api.dio.post<Map<String, dynamic>>(
        path,
        data: payload,
      );
      return Map<String, dynamic>.from(response.data?['data'] as Map);
    } catch (error) {
      throw ApiClient.mapError(error);
    }
  }
}
