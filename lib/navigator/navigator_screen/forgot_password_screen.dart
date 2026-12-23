import 'package:app_do_an/features/auth/data/phone_otp_models.dart';
import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/navigator/navigator_screen/otp_verify_screen.dart';
import 'package:app_do_an/navigator/navigator_widget/input_widget.dart';
import 'package:app_do_an/navigator/navigator_widget/auth_header.dart';
import 'package:app_do_an/navigator/service/notification_service.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

enum PasswordFlowMode { forgot, change }

class ForgotPasswordScreen extends StatefulWidget {
  final PasswordFlowMode mode;

  final bool isPhoneMode;
  final String initialIdentifier;

  const ForgotPasswordScreen({
    super.key,
    this.mode = PasswordFlowMode.forgot,
    this.isPhoneMode = false,
    this.initialIdentifier = '',
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _identifierController = TextEditingController(
    text: widget.initialIdentifier,
  );
  bool _loading = false;

  @override
  void dispose() {
    _identifierController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    AppLogger.action('FORGOT PASSWORD send OTP pressed');
    if (_loading) return;
    final input = _identifierController.text.trim();
    if (input.isEmpty) {
      _show(
        widget.isPhoneMode
            ? 'Nhập số điện thoại đã đăng ký.'
            : 'Nhập email đã đăng ký.',
      );
      return;
    }
    if (!widget.isPhoneMode && !input.contains('@')) {
      _show('Vui lòng nhập địa chỉ email hợp lệ.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
    });
    try {
      final identifier = widget.isPhoneMode
          ? normalizeVietnamesePhone(input)
          : input;
      final fcmToken = widget.isPhoneMode
          ? await NotificationService.currentFcmToken()
          : null;
      if (!mounted) return;
      if (widget.isPhoneMode && fcmToken == null) {
        _show(
          'Chưa lấy được mã thiết bị FCM. Hãy kiểm tra kết nối mạng và thử lại.',
        );
        return;
      }
      final demoOtp = await AppServices.auth.forgotPasswordRequest(
        identifier,
        fcmToken: fcmToken,
      );
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpVerifyScreen(
            demoOtp: demoOtp,
            identifier: identifier,
            mode: widget.mode,
            isPhoneMode: widget.isPhoneMode,
          ),
        ),
      );
    } on ApiException catch (e) {
      _show(e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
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
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.mode == PasswordFlowMode.forgot
              ? 'Khôi phục mật khẩu'
              : 'Xác thực tài khoản'.tr(),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Column(
          children: [
            AuthHeader(
              showBrand: false,
              title: 'Lấy lại quyền truy cập',
              description: widget.isPhoneMode
                  ? 'Nhập số điện thoại đã đăng ký AnPay để khôi phục mật khẩu.'
                  : 'Nhập email đã đăng ký để nhận mã xác minh.',
            ),
            const SizedBox(height: 24),
            buildInput(
              authLayout: true,
              icon: Icon(
                widget.isPhoneMode
                    ? Icons.phone_outlined
                    : Icons.email_outlined,
              ),
              hint: widget.isPhoneMode
                  ? 'Số điện thoại đăng ký'
                  : 'Email đăng ký',
              controller: _identifierController,
              keyboardType: widget.isPhoneMode
                  ? TextInputType.phone
                  : TextInputType.emailAddress,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loading ? null : () => _sendOtp(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5734B5),
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _loading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(
                      widget.isPhoneMode
                          ? 'Nhận mã qua thông báo AnPay'
                          : 'Gửi mã xác minh',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
            ),
            if (widget.mode == PasswordFlowMode.forgot)
              TextButton(
                onPressed: _loading ? null : () => Navigator.maybePop(context),
                child: const Text('Bạn nhớ mật khẩu? Đăng nhập'),
              ),
          ],
        ),
      ),
    );
  }
}
