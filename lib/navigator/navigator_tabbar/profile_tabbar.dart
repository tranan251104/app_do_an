import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/navigator/service/notification_service.dart';
import 'package:app_do_an/navigator/navigator_screen/change_password_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/personal_info_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/welcome_screen.dart';
import 'package:app_do_an/navigator/navigator_widget/anpay_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:app_do_an/core/storage/session_preferences.dart';
import 'package:app_do_an/features/smart_otp/presentation/smart_otp_flow.dart';

class ProfileTabbar extends StatefulWidget {
  const ProfileTabbar({super.key});

  @override
  State<ProfileTabbar> createState() => _ProfileTabbarState();
}

class _ProfileTabbarState extends State<ProfileTabbar> {
  late Future<Map<String, dynamic>> _profile = _fetchUserData();

  Future<Map<String, dynamic>> _fetchUserData() => AppServices.user.me();

  Future<void> _logout() async {
    AppLogger.action('LOGOUT pressed');
    await NotificationService.unregisterCurrentDevice();
    await AppServices.auth.logout();
    await clearSessionPreferences();

    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen(fromLogin: true)),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: anPayAppBar(context, title: 'Cá nhân'),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _profile,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            final message = error is ApiException
                ? error.message
                : error.toString();
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(message),
                TextButton(
                  onPressed: () => setState(() => _profile = _fetchUserData()),
                  child: const Text('Thử lại'),
                ),
              ],
            );
          }

          final data = snapshot.data ?? const <String, dynamic>{};
          final fullName = data['fullName']?.toString() ?? '';
          final email = data['email']?.toString() ?? '';
          final phone = data['phone']?.toString() ?? '';

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: colors.primaryContainer,
                margin: EdgeInsets.zero,
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 25,
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        child: const Icon(Icons.person_outline),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fullName.isEmpty ? 'Tài khoản AnPay' : fullName,
                              style: theme.textTheme.titleLarge,
                            ),
                            if (phone.isNotEmpty || email.isNotEmpty)
                              Text(phone.isNotEmpty ? phone : email),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                elevation: 0,
                color: colors.surfaceContainerLowest,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.account_box_outlined),
                      title: const Text('Hồ sơ cá nhân'),
                      subtitle: const Text('Thông tin và xác thực'),
                      titleAlignment: ListTileTitleAlignment.center,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PersonalInfoScreen(),
                          ),
                        );
                        if (mounted) {
                          setState(() => _profile = _fetchUserData());
                        }
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.lock_outline),
                      title: const Text('Đổi mật khẩu'),
                      subtitle: const Text('Cập nhật bảo mật tài khoản'),
                      titleAlignment: ListTileTitleAlignment.center,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChangePasswordScreen(email: email),
                        ),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.verified_user_outlined),
                      title: const Text('Quản lý Smart OTP'),
                      subtitle: const Text(
                        'Kích hoạt, kiểm tra hoặc thu hồi thiết bị',
                      ),
                      titleAlignment: ListTileTitleAlignment.center,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SmartOtpManagementScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Card(
                margin: EdgeInsets.zero,
                elevation: 0,
                color: colors.surfaceContainerLowest,
                child: ListTile(
                  leading: Icon(Icons.logout, color: colors.error),
                  title: const Text('Đăng xuất'),
                  subtitle: const Text('Thoát tài khoản AnPay'),
                  onTap: _logout,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
