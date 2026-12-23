import 'package:app_do_an/navigator/navigator_screen/forgot_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:app_do_an/core/network/api_client.dart';
import 'package:app_do_an/core/storage/token_storage.dart';
import 'package:app_do_an/features/auth/data/auth_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Phone recovery offers only AnPay notifications', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ForgotPasswordScreen(
          isPhoneMode: true,
          initialIdentifier: '0912345678',
        ),
      ),
    );
    expect(find.text('Nhận mã qua SMS'), findsNothing);
    expect(find.text('Nhận mã qua thông báo AnPay'), findsOneWidget);
  });

  testWidgets('Email recovery does not offer either phone channel', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ForgotPasswordScreen()));
    expect(find.text('Gửi mã xác minh'), findsOneWidget);
    expect(find.text('Nhận mã qua SMS'), findsNothing);
    expect(find.text('Nhận mã qua thông báo AnPay'), findsNothing);
  });
  for (final mode in ['fcm', 'email']) {
    test('Password recovery channel: $mode', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final storage = TokenStorage();
      final api = ApiClient(storage);
      final auth = AuthRepository(api, storage);
      final calls = <RequestOptions>[];
      api.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            calls.add(o);
            h.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: o,
                statusCode: 200,
                data: {
                  'data': {if (mode == 'fcm') 'delivery': 'FCM'},
                },
              ),
            );
          },
        ),
      );
      const phone = '+84912345678';
      final fcm = mode == 'fcm';
      await auth.forgotPasswordRequest(
        fcm ? phone : 'test@example.com',
        fcmToken: fcm ? 'device' : null,
      );
      expect(
        calls.single.path,
        fcm
            ? '/auth/phone/forgot-password/request'
            : '/auth/forgot-password/request',
      );
      expect(await storage.accessToken(), isNull);
    });
  }
}
