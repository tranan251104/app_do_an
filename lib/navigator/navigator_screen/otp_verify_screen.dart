import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/navigator/navigator_screen/forgot_password_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/reset_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app_do_an/navigator/navigator_widget/anpay_app_bar.dart';
import 'package:app_do_an/navigator/navigator_widget/auth_header.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

class OtpVerifyScreen extends StatefulWidget {
  final String identifier;
  final bool isPhoneMode;
  final String? demoOtp;
  final PasswordFlowMode mode;

  const OtpVerifyScreen({
    super.key,
    required this.identifier,
    this.isPhoneMode = false,
    this.demoOtp,
    this.mode = PasswordFlowMode.forgot,
  });

  @override
  State<OtpVerifyScreen> createState() => _OtpVerifyScreenState();
}

class _OtpVerifyScreenState extends State<OtpVerifyScreen> {
  String _enteredOtp = '';
  bool _loading = false;

  Future<void> _verifyOtp() async {
    AppLogger.action('AUTH OTP verify button pressed', {
      'otpLength': _enteredOtp.length,
    });
    if (_loading || _enteredOtp.length != 6) return;
    setState(() => _loading = true);
    try {
      if (widget.mode != PasswordFlowMode.forgot) {
        throw const ApiException(
          code: 'UNSUPPORTED_FLOW',
          message:
              'Đổi mật khẩu không cần OTP. Hãy nhập mật khẩu hiện tại trong mục Đổi mật khẩu.',
        );
      }
      final resetToken = await AppServices.auth.forgotPasswordVerify(
        widget.identifier,
        _enteredOtp,
      );
      if (!mounted) return;
      if (resetToken.trim().isEmpty) {
        _show('Không nhận được phiên đặt lại mật khẩu. Vui lòng thử lại.');
        return;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResetPasswordScreen(resetToken: resetToken),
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
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: anPayAppBar(context, title: 'Khôi phục mật khẩu'),
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthHeader(
                  title: 'Xác minh mã khôi phục',
                  description: widget.isPhoneMode
                      ? widget.demoOtp == null
                            ? 'Mở thông báo AnPay trên thiết bị này để lấy mã khôi phục 6 số. Nếu chưa thấy mã, hãy kiểm tra quyền thông báo của ứng dụng.'
                            : 'Nhập mã bên dưới để khôi phục mật khẩu cho số điện thoại có đuôi ${widget.identifier.substring(widget.identifier.length - 4)}.'
                      : 'Kiểm tra hộp thư ${widget.identifier} để lấy mã khôi phục.',
                ),
                if (widget.isPhoneMode && widget.demoOtp != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        const Text('MÃ KHÔI PHỤC DEMO'),
                        const SizedBox(height: 6),
                        Text(
                          widget.demoOtp!,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                letterSpacing: 5,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const Text(
                          'Mã mô phỏng, không gửi qua SMS.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                PinCodeTextField(
                  appContext: context,
                  backgroundColor: Colors.transparent,
                  cursorColor: Theme.of(context).colorScheme.primary,
                  length: 6,
                  autoFocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (value) => setState(() => _enteredOtp = value),
                  pinTheme: PinTheme(
                    shape: PinCodeFieldShape.box,
                    activeColor: const Color(0xFF5734B5),
                    selectedColor: const Color(0xFF5734B5),
                    inactiveColor: const Color(0xFFD6CEE8),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 32),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 52),
                  ),
                  onPressed: _enteredOtp.length == 6 && !_loading
                      ? _verifyOtp
                      : null,
                  child: _loading
                      ? const CircularProgressIndicator()
                      : const Text('Xác nhận mã'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
