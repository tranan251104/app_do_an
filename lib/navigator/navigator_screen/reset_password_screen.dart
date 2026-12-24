import 'package:app_do_an/features/auth/password_policy.dart';
import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:flutter/material.dart';
import 'package:app_do_an/navigator/navigator_widget/anpay_app_bar.dart';
import 'package:app_do_an/navigator/navigator_widget/auth_header.dart';
import 'package:app_do_an/navigator/navigator_widget/input_widget.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String resetToken;

  const ResetPasswordScreen({super.key, required this.resetToken});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _passController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _passController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _resetPassword() async {
    AppLogger.action('RESET PASSWORD button pressed');
    final newPass = _passController.text;
    final error = PasswordPolicy.validate(newPass);
    if (error != null) {
      _show(error);
      return;
    }
    if (_confirmController.text != newPass) {
      _show('Mật khẩu nhập lại không khớp');
      return;
    }
    setState(() => _loading = true);
    try {
      await AppServices.auth.forgotPasswordReset(widget.resetToken, newPass);
      if (!mounted) return;
      _show('Đặt lại mật khẩu thành công');
      Navigator.popUntil(context, (route) => route.isFirst);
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
                const AuthHeader(
                  title: 'Tạo mật khẩu mới',
                  description: PasswordPolicy.changeHint,
                ),
                const SizedBox(height: 16),
                buildInput(
                  authLayout: true,
                  icon: const Icon(Icons.lock_outline),
                  controller: _passController,
                  obscure: true,
                  hint: 'Mật khẩu mới',
                ),
                buildInput(
                  authLayout: true,
                  icon: const Icon(Icons.lock_outline),
                  controller: _confirmController,
                  obscure: true,
                  hint: 'Nhập lại mật khẩu',
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 52),
                  ),
                  onPressed: _loading ? null : _resetPassword,
                  child: _loading
                      ? const CircularProgressIndicator()
                      : const Text('Lưu mật khẩu'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
