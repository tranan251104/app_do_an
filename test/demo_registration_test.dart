import 'package:app_do_an/core/network/api_client.dart';
import 'package:app_do_an/core/storage/token_storage.dart';
import 'package:app_do_an/features/auth/data/auth_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final success in [true, false]) {
    test(
      'Demo phone registration stores AnPay session only on success=$success',
      () async {
        FlutterSecureStorage.setMockInitialValues({});
        final storage = TokenStorage();
        final api = ApiClient(storage);
        final auth = AuthRepository(api, storage);
        final calls = <RequestOptions>[];
        api.dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              calls.add(options);
              if (!success) {
                handler.reject(
                  DioException(
                    requestOptions: options,
                    type: DioExceptionType.connectionError,
                  ),
                );
                return;
              }
              handler.resolve(
                Response<Map<String, dynamic>>(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'data': {
                      'accessToken': 'access',
                      'refreshToken': 'refresh',
                    },
                  },
                ),
              );
            },
          ),
        );
        final result = auth.verifyPhoneOtp(
          fullName: 'Test',
          phoneNumber: '+84912345678',
          password: ' Sample-pass1! ',
          challengeId: 'challenge',
          otp: '123456',
        );
        if (success) {
          await result;
        } else {
          await expectLater(result, throwsA(anything));
        }
        expect(calls.single.path, '/auth/phone/verify-otp');
        expect(calls.single.method, 'POST');
        expect(calls.single.data, {
          'phoneNumber': '+84912345678',
          'fullName': 'Test',
          'password': ' Sample-pass1! ',
          'challengeId': 'challenge',
          'otp': '123456',
          'deviceId': 'flutter-app',
        });
        expect(await storage.accessToken(), success ? 'access' : null);
      },
    );
  }
}
