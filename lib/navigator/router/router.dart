import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/features/smart_otp/presentation/smart_otp_onboarding_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/create_account_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/goal_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/home_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/main_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/profile_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/tabbar_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/welcome_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/wallet_number_screen.dart';
import 'package:app_do_an/navigator/secondary_screen/transfermoney_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:app_do_an/features/lucky_money/presentation/lucky_money_screen.dart';
import 'package:app_do_an/features/lucky_money/presentation/lucky_money_detail_screen.dart';

const idleLoginLocation = '/welcome?reason=idle';

GoRouter buildRouter(bool isFirstLaunch) {
  final observer = AppRouteObserver();
  final initialLocation = isFirstLaunch ? '/createprofile' : '/welcome';
  AppLogger.app('Router created', {
    'isFirstLaunch': isFirstLaunch,
    'initialLocation': initialLocation,
    'startupPolicy': 'first_install_register_otherwise_login',
  });
  return GoRouter(
    observers: [observer],
    initialLocation: initialLocation,
    // Guard entry points, not just the Login button. This also handles direct
    // GoRouter navigation from push notifications or a stale in-app link.
    redirect: (context, state) async {
      final path = state.uri.path;
      final protected =
          path == '/' ||
          path == '/main' ||
          path == '/tabbar' ||
          path == '/tabbar/transfer' ||
          path == '/transfer' ||
          path == '/lucky-money' ||
          path.startsWith('/lucky-money/');
      final accountSetup =
          path == '/profile' ||
          path == '/goal' ||
          path == '/wallet-number' ||
          path == '/smart-otp/onboarding';
      if (!protected && !accountSetup) return null;
      if (!await AppServices.tokens.hasSession()) return '/welcome';
      if (accountSetup) return null;
      try {
        final status = await AppServices.smartOtp.status();
        final deviceId = status['deviceId']?.toString() ?? '';
        if (status['active'] == true &&
            deviceId.isNotEmpty &&
            (await AppServices.smartOtpKeyStore.hasLocalDevice(deviceId) ||
                await AppServices.smartOtpKeyStore.recoverConfirmedDevice(
                  deviceId,
                ))) {
          return null;
        }
      } catch (_) {
        // Fail closed; the onboarding page can retry and show a useful error.
      }
      return '/smart-otp/onboarding?next=main';
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => HomeScreen()),
      GoRoute(
        path: '/smart-otp/onboarding',
        builder: (context, state) => SmartOtpOnboardingScreen(
          next: state.uri.queryParameters['next'] ?? 'main',
        ),
      ),
      GoRoute(
        path: '/createprofile',
        builder: (context, state) =>
            const PopScope(canPop: false, child: CreateAccountScreen()),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) =>
            const PopScope(canPop: false, child: ProfileScreen()),
      ),
      GoRoute(path: '/goal', builder: (context, state) => GoalScreen()),
      GoRoute(
        path: '/wallet-number',
        builder: (context, state) {
          final finishToLogin = state.uri.queryParameters['finish'] != 'main';
          return PopScope(
            canPop: false,
            child: WalletNumberScreen(finishToLogin: finishToLogin),
          );
        },
      ),
      GoRoute(
        path: '/welcome',
        pageBuilder: (context, state) {
          if (state.uri.toString() == idleLoginLocation) {
            return const NoTransitionPage<void>(
              key: ValueKey('idle-login'),
              name: '/welcome',
              child: PopScope(
                canPop: false,
                child: WelcomeScreen(fromLogin: true, sessionTimedOut: true),
              ),
            );
          }
          return MaterialPage<void>(
            canPop: false,
            key: state.pageKey,
            name: state.name ?? state.path,
            arguments: state.uri.queryParameters,
            restorationId: state.pageKey.value,
            child: const WelcomeScreen(fromLogin: true),
          );
        },
      ),
      GoRoute(
        path: '/main',
        builder: (context, state) {
          final fromLogin = state.uri.queryParameters['fromLogin'] == 'true';
          return MainScreen(fromLogin: fromLogin);
        },
      ),
      GoRoute(
        path: '/tabbar',
        pageBuilder: (context, state) {
          final rawTab =
              int.tryParse(state.uri.queryParameters['tab'] ?? '0') ?? 0;
          final tab = rawTab.clamp(0, 4).toInt();
          final tabs = TabbarScreen(
            initialIndex: tab,
            homeAction: state.uri.queryParameters['action'],
            initialTransactionId: state.uri.queryParameters['transactionId'],
            navigationToken: state.uri.queryParameters['notification'],
          );
          // Pageless transfer forms belong to the page underneath them.
          // Replace that page when starting again after a completed transfer.
          if (state.uri.path == '/tabbar/transfer' && state.extra is String) {
            return NoTransitionPage<void>(
              key: ValueKey('home-after-${state.extra}'),
              child: tabs,
            );
          }
          return MaterialPage<void>(
            key: state.pageKey,
            name: state.path,
            child: tabs,
          );
        },
        routes: [
          GoRoute(
            path: 'transfer',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.extra is String
                  ? ValueKey('transfer-after-${state.extra}')
                  : state.pageKey,
              child: const TransferMoneyScreen(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/transfer',
        redirect: (context, state) =>
            state.uri.replace(path: '/tabbar/transfer').toString(),
      ),
      GoRoute(
        path: '/lucky-money',
        builder: (context, state) => const LuckyMoneyScreen(),
      ),
      GoRoute(
        path: '/lucky-money/:id',
        builder: (context, state) =>
            LuckyMoneyDetailScreen(envelopeId: state.pathParameters['id']!),
      ),
    ],
  );
}
