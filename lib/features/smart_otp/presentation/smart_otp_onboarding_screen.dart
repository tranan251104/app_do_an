import 'package:app_do_an/core/app_services.dart';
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
  bool _missingLocalKey = false;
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
      _missingLocalKey = false;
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
        setState(() {
          _missingLocalKey = true;
          _loading = false;
        });
        return;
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

  Future<void> _manageDevices() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const SmartOtpManagementScreen()),
    );
    if (mounted) await _check();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final title = _loading
        ? 'Đang kiểm tra thiết bị'
        : _missingLocalKey
        ? 'Kích hoạt lại Smart OTP'
        : 'Chưa thể kiểm tra Smart OTP';
    final description = _missingLocalKey
        ? 'AnPay không tìm thấy khóa xác thực trên bản cài này. Bạn có thể gặp bước này sau khi cài lại ứng dụng trên cùng một điện thoại.'
        : _error ?? 'Vui lòng đợi trong giây lát.';

    // Both hardware Back and the app-bar back arrow must not skip activation.
    return PopScope(
      canPop: false,
      child: _setupRequired
          ? SmartOtpSetupScreen(
              mandatory: true,
              signedEnrollment: _signedEnrollment,
              onActivated: _check,
            )
          : Scaffold(
              appBar: AppBar(
                automaticallyImplyLeading: false,
                centerTitle: true,
                backgroundColor: theme.scaffoldBackgroundColor,
                surfaceTintColor: Colors.transparent,
                title: const Text('AnPay Smart OTP'),
              ),
              body: SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              _loading
                                  ? Icons.security_outlined
                                  : _missingLocalKey
                                  ? Icons.phonelink_lock_outlined
                                  : Icons.error_outline,
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          description,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.5,
                          ),
                        ),
                        if (_missingLocalKey) ...[
                          const SizedBox(height: 24),
                          const _ReactivationSteps(),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 18,
                                  color: colors.onPrimaryContainer,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Việc kích hoạt lại chỉ thay đổi đăng ký Smart OTP. Tài khoản và số dư được giữ nguyên.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (_loading) ...[
                          const SizedBox(height: 24),
                          const LinearProgressIndicator(),
                        ] else ...[
                          const SizedBox(height: 24),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 52),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: _missingLocalKey
                                ? _manageDevices
                                : _check,
                            child: Text(
                              _missingLocalKey
                                  ? 'Bắt đầu kích hoạt lại'
                                  : 'Thử lại',
                              textAlign: TextAlign.center,
                            ),
                          ),
                          if (_missingLocalKey) ...[
                            const SizedBox(height: 8),
                            OutlinedButton(
                              onPressed: _check,
                              child: const Text('Kiểm tra lại thiết bị'),
                            ),
                          ],
                          TextButton(
                            onPressed: _logout,
                            child: const Text('Đăng xuất'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _ReactivationSteps extends StatelessWidget {
  const _ReactivationSteps();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.link_off_outlined, color: colors.primary),
            title: const Text('Thu hồi đăng ký cũ'),
            subtitle: const Text('Xác nhận trong mục Thiết bị Smart OTP.'),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          ListTile(
            leading: Icon(Icons.verified_user_outlined, color: colors.primary),
            title: const Text('Kích hoạt trên điện thoại này'),
            subtitle: const Text('Làm theo hướng dẫn để thiết lập Smart OTP.'),
          ),
        ],
      ),
    );
  }
}
