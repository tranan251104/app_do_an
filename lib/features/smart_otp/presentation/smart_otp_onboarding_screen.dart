import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/navigator/navigator_widget/auth_app_bar.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/features/smart_otp/data/smart_otp_repository.dart';
import 'package:app_do_an/features/smart_otp/presentation/smart_otp_flow.dart';
import 'package:app_do_an/navigator/service/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Required step between *both* registration modes/login and the home page.
/// Uses live backend state rather than a local "onboarded" preference.
class SmartOtpOnboardingScreen extends StatefulWidget {
  const SmartOtpOnboardingScreen({super.key, required this.next});
  final String next;

  @override
  State<SmartOtpOnboardingScreen> createState() =>
      _SmartOtpOnboardingScreenState();
}

class _SmartOtpOnboardingScreenState extends State<SmartOtpOnboardingScreen> {
  bool _loading = true;
  bool _setupRequired = false;
  String? _previousDeviceId;
  bool _signedEnrollment = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  String get _nextRoute => switch (widget.next) {
    'profile' => '/profile',
    'wallet' => '/wallet-number?finish=main',
    _ => '/main?fromLogin=true',
  };

  Future<void> _check() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _setupRequired = false;
      _previousDeviceId = null;
      _error = null;
    });
    try {
      final status = await AppServices.smartOtp.status();
      if (!mounted) return;
      final deviceId = status['deviceId']?.toString() ?? '';
      if (status['active'] == true) {
        if (deviceId.isNotEmpty &&
            (await AppServices.smartOtpKeyStore.hasLocalDevice(deviceId) ||
                await AppServices.smartOtpKeyStore.recoverConfirmedDevice(
                  deviceId,
                ))) {
          if (mounted) context.go(_nextRoute);
          return;
        }
        if (!mounted) return;
        if (deviceId.isEmpty) throw StateError('Thiếu mã thiết bị Smart OTP.');
        _previousDeviceId = deviceId;
      }

      final signedEnrollment = SmartOtpRepository.supportsSignedEnrollment(
        status,
      );
      if (!signedEnrollment) {
        final me = await AppServices.user.me();
        final hasEmail = (me['email']?.toString().trim() ?? '').isNotEmpty;
        if (!hasEmail) {
          final registered = await NotificationService.registerCurrentDevice(
            source: 'smart_otp_onboarding',
          );
          if (!registered) {
            throw StateError(
              'Chưa đăng ký được thiết bị FCM để nhận OTP kích hoạt.',
            );
          }
        }
      }
      if (mounted) {
        setState(() {
          _signedEnrollment = signedEnrollment;
          _setupRequired = true;
          _loading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Không thể kiểm tra Smart OTP: $e';
          _loading = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    await NotificationService.unregisterCurrentDevice();
    await AppServices.auth.logout();
    if (mounted) context.go('/welcome');
  }

  @override
  Widget build(BuildContext context) {
    if (_setupRequired) {
      return SmartOtpSetupScreen(
        mandatory: true,
        previousDeviceId: _previousDeviceId,
        signedEnrollment: _signedEnrollment,
        onActivated: _check,
        onLogout: _logout,
      );
    }
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: authAppBar(context, title: 'Smart OTP'),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (_loading) ...[
                const Text('Đang kiểm tra thiết bị'),
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
              ] else ...[
                Text(_error ?? 'Chưa thể kiểm tra Smart OTP.'),
                const SizedBox(height: 24),
                FilledButton(onPressed: _check, child: const Text('Thử lại')),
                TextButton(onPressed: _logout, child: const Text('Đăng xuất')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
