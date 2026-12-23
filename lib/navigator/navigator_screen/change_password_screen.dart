import 'package:app_do_an/features/auth/password_policy.dart';
import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/navigator/navigator_widget/input_widget.dart';
import 'package:flutter/material.dart';

class ChangePasswordScreen extends StatefulWidget {
  final String email;

  const ChangePasswordScreen({super.key, this.email = ''});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _oldPassController = TextEditingController();
  final _newPassController = TextEditingController();
  final _confirmPassController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _oldPassController.dispose();
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    AppLogger.action('CHANGE PASSWORD button pressed');
    if (_loading) return;
    if (_oldPassController.text.isEmpty) {
      _show('Nhập mật khẩu hiện tại');
      return;
    }
    final error = PasswordPolicy.validate(
      _newPassController.text,
      currentPassword: _oldPassController.text,
    );
    if (error != null) {
      _show(error);
      return;
    }
    if (_confirmPassController.text != _newPassController.text) {
      _show('Mật khẩu nhập lại không khớp');
      return;
    }
    setState(() => _loading = true);
    try {
      await AppServices.auth.changePassword(
        _oldPassController.text,
        _newPassController.text,
      );
      if (!mounted) return;
      _show('Đổi mật khẩu thành công');
      Navigator.pop(context);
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
      appBar: AppBar(title: const Text('Đổi mật khẩu'), centerTitle: true),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Cập nhật mật khẩu',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            buildInput(
              authLayout: true,
              icon: const Icon(Icons.lock_outline),
              controller: _oldPassController,
              obscure: true,
              hint: 'Mật khẩu hiện tại',
            ),
            const SizedBox(height: 12),
            buildInput(
              authLayout: true,
              icon: const Icon(Icons.lock_outline),
              controller: _newPassController,
              obscure: true,
              hint: 'Mật khẩu mới',
            ),
            buildInput(
              authLayout: true,
              icon: const Icon(Icons.lock_outline),
              controller: _confirmPassController,
              obscure: true,
              hint: 'Nhập lại mật khẩu mới',
            ),
            const SizedBox(height: 8),
            const Text(PasswordPolicy.changeHint),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _loading ? null : _changePassword,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              child: _loading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Lưu mật khẩu'),
            ),
          ],
        ),
      ),
    );
  }
}
