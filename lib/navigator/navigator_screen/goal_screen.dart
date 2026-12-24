import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/navigator/navigator_widget/anpay_app_bar.dart';
import 'package:app_do_an/navigator/navigator_widget/auth_header.dart';
import 'package:app_do_an/navigator/service/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GoalScreen extends StatefulWidget {
  const GoalScreen({super.key});

  @override
  State<GoalScreen> createState() => _StateGoalScreen();
}

class _StateGoalScreen extends State<GoalScreen> {
  final PageController _controller = PageController();
  int currentIndex = 0;
  bool _assigningRandom = false;

  static const pages = [
    (
      Icons.manage_accounts_outlined,
      'Thiết lập tài khoản',
      'Hoàn thiện thông tin và chọn mã ví AnPay của bạn.',
    ),
    (
      Icons.shield_outlined,
      'Chuyển tiền an toàn',
      'Gửi và nhận tiền bằng ví AnPay. Smart OTP bảo vệ các giao dịch cần xác thực.',
    ),
    (
      Icons.receipt_long_outlined,
      'Thanh toán và quản lý chi tiêu',
      'Tìm dịch vụ và theo dõi các khoản thu, chi ngay trong AnPay.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _primaryAction() async {
    AppLogger.action('ONBOARDING primary pressed', {'pageIndex': currentIndex});
    if (currentIndex < pages.length - 1) {
      await _controller.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isRegistered', true);
    if (!mounted) return;
    context.go('/wallet-number?finish=login');
  }

  Future<void> _assignRandomAndFinish() async {
    AppLogger.action('ONBOARDING skip beautiful number pressed');
    setState(() => _assigningRandom = true);
    try {
      final wallet = await AppServices.wallet.assignRandomAccountNumber();
      final walletCode = wallet['walletCode']?.toString() ?? '';
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: Colors.green, size: 52),
          title: const Text('Số tài khoản AnPay đã được tạo'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Hệ thống đã cấp cho bạn:'),
              const SizedBox(height: 12),
              SelectableText(
                walletCode,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.deepPurple,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('ĐẾN ĐĂNG NHẬP'),
            ),
          ],
        ),
      );

      await NotificationService.unregisterCurrentDevice();
      await AppServices.auth.logout();
      if (!mounted) return;
      context.go('/welcome');
    } on ApiException catch (e) {
      _show(e.message);
    } finally {
      if (mounted) setState(() => _assigningRandom = false);
    }
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isLast = currentIndex == pages.length - 1;
    final actionStyle = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(52),
      textStyle: theme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
      ),
    );
    return Scaffold(
      appBar: anPayAppBar(context, title: 'Thiết lập tài khoản'),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: AuthHeader(
                title: 'Khám phá AnPay',
                description: 'Vuốt ngang để xem các tính năng.',
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (index) => setState(() => currentIndex = index),
                itemBuilder: (context, index) {
                  final (icon, title, description) = pages[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    color: colors.primaryContainer,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 46,
                              backgroundColor: colors.primary,
                              foregroundColor: colors.onPrimary,
                              child: Icon(icon, size: 46),
                            ),
                            const SizedBox(height: 22),
                            Text(
                              title,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              description,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: colors.onPrimaryContainer,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            Semantics(
              label: 'Trang ${currentIndex + 1} trên ${pages.length}',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var index = 0; index < pages.length; index++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: index == currentIndex ? 22 : 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: index == currentIndex
                            ? colors.primary
                            : colors.outlineVariant,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    style: actionStyle,
                    onPressed: _assigningRandom ? null : _primaryAction,
                    child: Text(isLast ? 'Chọn số tài khoản' : 'Tiếp tục'),
                  ),
                  if (isLast) ...[
                    const SizedBox(height: 12),
                    FilledButton(
                      style: actionStyle,
                      onPressed: _assigningRandom
                          ? null
                          : _assignRandomAndFinish,
                      child: _assigningRandom
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Nhận số ngẫu nhiên'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
