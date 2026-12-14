import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/navigator/navigator_screen/otp_verify_screen.dart';
import 'package:app_do_an/navigator/navigator_widget/input_widget.dart';
import 'package:app_do_an/navigator/navigator_widget/auth_header.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

enum PasswordFlowMode { forgot, change }

class ForgotPasswordScreen extends StatefulWidget {
  final PasswordFlowMode mode;

  const ForgotPasswordScreen({super.key, this.mode = PasswordFlowMode.forgot});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _identifierController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _identifierController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    AppLogger.action('FORGOT PASSWORD send OTP pressed');
    final identifier = _identifierController.text.trim();
    if (identifier.isEmpty) return;

    setState(() => _loading = true);
    try {
      await AppServices.auth.forgotPasswordRequest(identifier);
      if (!mounted) return;
      _show('OTP đã được gửi tới email'.tr());
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              OtpVerifyScreen(identifier: identifier, mode: widget.mode),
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
            const AuthHeader(
              showBrand: false,
              title: 'Lấy lại quyền truy cập',
              description: 'Nhập email đã liên kết để nhận mã xác minh.',
            ),
            const SizedBox(height: 24),
            buildInput(
              authLayout: true,
              icon: const Icon(Icons.email_outlined),
              hint: 'Email đăng ký',
              controller: _identifierController,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loading ? null : _sendOtp,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5734B5),
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _loading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text(
                      'Gửi mã xác minh',
                      style: TextStyle(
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
