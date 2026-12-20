import 'dart:async';
import 'dart:ui';

import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/session_idle_timer.dart';
import 'package:app_do_an/core/storage/session_preferences.dart';
import 'package:app_do_an/features/smart_otp/data/smart_otp_activation_push.dart';
import 'package:app_do_an/navigator/router/router.dart';
import 'package:app_do_an/navigator/service/notification_navigation_service.dart';
import 'package:app_do_an/navigator/service/notification_service.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    AppLogger.error(
      'FLUTTER',
      'Uncaught Flutter framework error',
      error: details.exception,
      stackTrace: details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    AppLogger.error(
      'UNCAUGHT',
      'Unhandled asynchronous/platform error',
      error: error,
      stackTrace: stackTrace,
    );
    return false;
  };
  AppLogger.app('BOOT Flutter binding initialized');
  await EasyLocalization.ensureInitialized();
  AppLogger.success('APP', 'EasyLocalization initialized');

  // Firebase remains only for FCM and the phone-link verification flow.
  // Account sessions and money state are owned by the AnPay backend.
  AppLogger.app('Firebase initialization started');
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  AppLogger.success('APP', 'Firebase initialized');
  AppLogger.app('Notification service initialization started');
  await NotificationService.init();
  AppLogger.success('APP', 'Notification service initialized');

  final isFirstLaunch = await AppServices.tokens.isFirstLaunchAndMark();

  // Security rule for AnPay:
  // - first cold launch after install -> registration screen;
  // - every later cold launch -> login screen, even if an old token exists.
  // Clear persisted auth tokens on returning launches so the user cannot be
  // treated as authenticated before entering credentials again.
  if (isFirstLaunch) {
    AppLogger.app('First app launch detected; registration will be shown', {
      'initialRoute': '/createprofile',
    });
  } else {
    AppLogger.app('Returning app launch detected; login will be required', {
      'initialRoute': '/welcome',
    });
    await AppServices.tokens.clear();
  }

  final appRouter = buildRouter(isFirstLaunch);
  NotificationNavigationService.attachRouter(appRouter);
  var showingSessionReplacement = false;
  AppServices.api.onSessionReplaced = () {
    if (showingSessionReplacement) return;
    showingSessionReplacement = true;
    appRouter.go('/welcome');
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final context = appRouter.routerDelegate.navigatorKey.currentContext;
        if (context == null || !context.mounted) return;
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('Phiên đăng nhập đã kết thúc'),
            content: const Text(
              'Tài khoản của bạn đã được đăng nhập trên thiết bị khác. '
              'Vui lòng đăng nhập lại nếu bạn muốn tiếp tục trên thiết bị này.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Đã hiểu'),
              ),
            ],
          ),
        );
      } finally {
        showingSessionReplacement = false;
      }
    });
  };

  AppLogger.app('runApp called');
  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('vi')],
      path: 'assets/langs',
      fallbackLocale: const Locale('vi'),
      startLocale: const Locale('vi'),
      saveLocale: true,
      child: MyApp(router: appRouter),
    ),
  );
}

class MyApp extends StatefulWidget {
  final GoRouter router;

  const MyApp({super.key, required this.router});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  static const _sessionCheckInterval = Duration(seconds: 10);
  late final _idleTimer = SessionIdleTimer(
    onTimeout: () => unawaited(_logoutAfterInactivity()),
  );
  Timer? _sessionTimer;
  bool _checkingSession = false;
  bool _expiringIdleSession = false;
  TextEditingController? _focusedEditor;
  String? _focusedText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppServices.tokens.session.addListener(_sessionChanged);
    AppServices.api.onSessionIdleTimeout = _onServerIdleTimeout;
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
    FocusManager.instance.addListener(_watchFocusedEditor);
    _sessionChanged();
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _idleTimer.setForeground(true);
      _startSessionChecks();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    _idleTimer.setForeground(foreground);
    if (foreground) {
      _startSessionChecks();
    } else {
      _sessionTimer?.cancel();
      _sessionTimer = null;
    }
  }

  void _sessionChanged() {
    if (AppServices.tokens.session.value == null) {
      _idleTimer.stop();
    } else {
      _idleTimer.start();
    }
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent || event is KeyRepeatEvent) {
      _idleTimer.recordActivity();
    }
    return false;
  }

  void _watchFocusedEditor() {
    final editor = FocusManager.instance.primaryFocus?.context
        ?.findAncestorStateOfType<EditableTextState>()
        ?.widget
        .controller;
    if (identical(_focusedEditor, editor)) return;
    _focusedEditor?.removeListener(_handleTextEdit);
    _focusedEditor = editor;
    _focusedText = editor?.text;
    editor?.addListener(_handleTextEdit);
  }

  void _handleTextEdit() {
    final text = _focusedEditor?.text;
    if (_focusedText == text) return;
    _focusedText = text;
    _idleTimer.recordActivity();
  }

  void _onServerIdleTimeout() {
    unawaited(_logoutAfterInactivity(sessionAlreadyCleared: true));
  }

  Future<void> _logoutAfterInactivity({
    bool sessionAlreadyCleared = false,
  }) async {
    if (!mounted || _expiringIdleSession) return;
    setState(() => _expiringIdleSession = true);
    FocusManager.instance.primaryFocus?.unfocus();
    SmartOtpActivationPush.clear();

    try {
      try {
        await AppServices.auth.logoutForInactivity(
          sessionAlreadyCleared: sessionAlreadyCleared,
        );
      } finally {
        await clearSessionPreferences();
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        'AUTH',
        'Idle session cleanup failed',
        error: error,
        stackTrace: stackTrace,
      );
    }

    if (!mounted) return;
    widget.router.routerDelegate.addListener(_revealIdleLogin);
    widget.router.go(idleLoginLocation);
    _revealIdleLogin();
  }

  void _revealIdleLogin() {
    final delegate = widget.router.routerDelegate;
    if (delegate.currentConfiguration.uri.toString() != idleLoginLocation) {
      return;
    }
    delegate.removeListener(_revealIdleLogin);
    setState(() => _expiringIdleSession = false);
  }

  void _startSessionChecks() {
    _sessionTimer ??= Timer.periodic(
      _sessionCheckInterval,
      (_) => unawaited(_checkSession()),
    );
    unawaited(_checkSession());
  }

  Future<void> _checkSession() async {
    if (_checkingSession || _expiringIdleSession) return;
    _checkingSession = true;
    try {
      await AppServices.api.checkActiveSession();
    } catch (_) {
      // The API client reports ended sessions. Network failures can be retried.
    } finally {
      _checkingSession = false;
    }
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    _idleTimer.stop();
    AppServices.tokens.session.removeListener(_sessionChanged);
    if (AppServices.api.onSessionIdleTimeout == _onServerIdleTimeout) {
      AppServices.api.onSessionIdleTimeout = null;
    }
    FocusManager.instance.removeListener(_watchFocusedEditor);
    _focusedEditor?.removeListener(_handleTextEdit);
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    widget.router.routerDelegate.removeListener(_revealIdleLogin);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      locale: const Locale('vi'),
      supportedLocales: const [Locale('vi')],
      localizationsDelegates: context.localizationDelegates,
      routerConfig: widget.router,
      builder: (context, child) => ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          top: false,
          left: false,
          right: false,
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => _idleTimer.recordActivity(),
            onPointerMove: (_) => _idleTimer.recordActivity(),
            onPointerSignal: (_) => _idleTimer.recordActivity(),
            onPointerPanZoomStart: (_) => _idleTimer.recordActivity(),
            onPointerPanZoomUpdate: (_) => _idleTimer.recordActivity(),
            child: Offstage(
              offstage: _expiringIdleSession,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF5734B5),
          primary: const Color(0xFF5734B5),
        ),
        fontFamily: 'Inter',
        scaffoldBackgroundColor: const Color(0xFFF7F5FB),
        inputDecorationTheme: const InputDecorationThemeData(
          filled: true,
          fillColor: Colors.white,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: Color(0xFFCAC4D0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: Color(0xFF5734B5), width: 2),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
      ),
    );
  }
}
