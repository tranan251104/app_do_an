import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_do_an/core/network/api_client.dart';
import 'package:app_do_an/core/session_idle_timer.dart';
import 'package:app_do_an/core/storage/token_storage.dart';
import 'package:app_do_an/navigator/navigator_screen/welcome_screen.dart';
import 'package:app_do_an/navigator/router/router.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the timeout route shows a dismissible login dialog', (
    tester,
  ) async {
    final router = buildRouter(false);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    router.go(idleLoginLocation);
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    expect(dialog, findsOneWidget);
    expect(
      find.descendant(
        of: dialog,
        matching: find.text('Phiên đăng nhập đã hết hạn do không hoạt động.'),
      ),
      findsOneWidget,
    );
    expect(find.text('Vui lòng đăng nhập lại.'), findsOneWidget);
    await tester.tap(find.text('Đã hiểu'));
    await tester.pumpAndSettle();

    expect(dialog, findsNothing);
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  testWidgets('times out five minutes after the last activity', (tester) async {
    var timeouts = 0;
    final timer = SessionIdleTimer(
      now: tester.binding.clock.now,
      onTimeout: () => timeouts++,
    );
    timer.setForeground(true);

    await tester.pump(const Duration(minutes: 5));
    expect(timeouts, 0);
    timer.start();
    await tester.pump(const Duration(minutes: 4));
    timer.recordActivity();

    await tester.pump(const Duration(minutes: 4, seconds: 59));
    expect(timeouts, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(timeouts, 1);
  });

  testWidgets('counts background time and expires on resume', (tester) async {
    var timeouts = 0;
    final timer = SessionIdleTimer(
      now: tester.binding.clock.now,
      onTimeout: () => timeouts++,
    );
    timer.setForeground(true);
    timer.start();
    await tester.pump(const Duration(minutes: 2));
    timer.setForeground(false);

    await tester.pump(const Duration(minutes: 2));
    timer.setForeground(true);
    expect(timeouts, 0);

    timer.setForeground(false);
    await tester.pump(const Duration(minutes: 1));
    expect(timeouts, 0);
    timer.setForeground(true);
    expect(timeouts, 1);
  });

  test(
    'token rotation keeps the session identity and cannot restore logout',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final storage = TokenStorage();
      await storage.save(accessToken: 'access', refreshToken: 'refresh');
      final session = storage.session.value;
      expect(session, isNotNull);

      expect(
        await storage.rotate(
          previousRefreshToken: 'refresh',
          accessToken: 'rotated-access',
          refreshToken: 'rotated-refresh',
        ),
        isTrue,
      );
      expect(storage.session.value, same(session));

      final expired = storage.takeSession();
      final lateRefresh = storage.rotate(
        previousRefreshToken: 'rotated-refresh',
        accessToken: 'late-access',
        refreshToken: 'late-refresh',
      );
      expect(await expired, (
        accessToken: 'rotated-access',
        refreshToken: 'rotated-refresh',
      ));
      expect(await lateRefresh, isFalse);
      expect(await storage.hasSession(), isFalse);
      expect(storage.session.value, isNull);

      await storage.save(
        accessToken: 'new-access',
        refreshToken: 'new-refresh',
      );
      expect(storage.session.value, isNot(same(session)));
      expect(await storage.refreshToken(), 'new-refresh');
    },
  );

  group('backend inactivity timeout', () {
    late TokenStorage storage;
    late Dio refreshDio;
    late ApiClient client;

    setUp(() async {
      FlutterSecureStorage.setMockInitialValues({});
      storage = TokenStorage();
      await storage.save(accessToken: 'access', refreshToken: 'refresh');
      refreshDio = Dio();
      client = ApiClient(storage, refreshDio: refreshDio);
      client.dio.httpClientAdapter = _TestAdapter((_) async => _unauthorized());
    });

    test('clears the session before notifying the app', () async {
      refreshDio.httpClientAdapter = _TestAdapter((request) async {
        expect(request.path, '/auth/refresh');
        return _unauthorized(code: 'SESSION_IDLE_TIMEOUT');
      });
      var timeouts = 0;
      var replacements = 0;
      client.onSessionIdleTimeout = () {
        expect(storage.session.value, isNull);
        timeouts++;
      };
      client.onSessionReplaced = () => replacements++;

      await expectLater(
        client.checkActiveSession(),
        throwsA(isA<DioException>()),
      );

      expect(timeouts, 1);
      expect(replacements, 0);
      expect(await storage.hasSession(), isFalse);
    });

    test('ignores a timeout response from a previous login', () async {
      final refreshStarted = Completer<void>();
      final refreshResponse = Completer<ResponseBody>();
      refreshDio.httpClientAdapter = _TestAdapter((_) {
        refreshStarted.complete();
        return refreshResponse.future;
      });
      var timeouts = 0;
      client.onSessionIdleTimeout = () => timeouts++;

      final check = expectLater(
        client.checkActiveSession(),
        throwsA(isA<DioException>()),
      );
      await refreshStarted.future;
      await storage.save(
        accessToken: 'new-access',
        refreshToken: 'new-refresh',
      );
      refreshResponse.complete(_unauthorized(code: 'SESSION_IDLE_TIMEOUT'));
      await check;

      expect(timeouts, 0);
      expect(await storage.accessToken(), 'new-access');
      expect(await storage.refreshToken(), 'new-refresh');
    });
  });
}

ResponseBody _unauthorized({String? code}) => ResponseBody.fromString(
  code == null
      ? ''
      : jsonEncode({
          'error': {'code': code, 'message': 'Phiên đăng nhập đã hết hạn'},
        }),
  401,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

class _TestAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions) respond;

  _TestAdapter(this.respond);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => respond(options);

  @override
  void close({bool force = false}) {}
}
