import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/navigator/navigator_widget/auth_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({super.key});

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  bool _isEditing = false;
  bool _loading = true;
  bool _saving = false;
  bool _phoneVerified = false;

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _dobController = TextEditingController();
  final _genderController = TextEditingController();
  final _addressController = TextEditingController();
  late final Future<String?> _walletCode = _loadWalletCode();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<String?> _loadWalletCode() async {
    try {
      final wallet = await AppServices.wallet.me();
      return wallet['walletCode']?.toString();
    } on ApiException {
      return null;
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _nameController,
      _emailController,
      _phoneController,
      _dobController,
      _genderController,
      _addressController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadProfile() async {
    AppLogger.repo('PROFILE_UI', 'Load personal info');
    try {
      final data = await AppServices.user.me();
      final date = DateTime.tryParse(data['dateOfBirth']?.toString() ?? '');
      if (!mounted) return;
      setState(() {
        _nameController.text = data['fullName']?.toString() ?? '';
        _emailController.text = data['email']?.toString() ?? '';
        _phoneController.text = data['phone']?.toString() ?? '';
        _phoneVerified = data['phoneVerified'] == true;
        _dobController.text = date == null
            ? ''
            : DateFormat('dd/MM/yyyy').format(date);
        _genderController.text = data['gender']?.toString() ?? '';
        _addressController.text = data['address']?.toString() ?? '';
      });
    } on ApiException catch (e) {
      _show(e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (_saving) return;
    AppLogger.action('PERSONAL INFO save pressed');
    DateTime? dob;
    final rawDob = _dobController.text.trim();
    if (rawDob.isNotEmpty) {
      try {
        dob = DateFormat('dd/MM/yyyy').parseStrict(rawDob);
      } catch (_) {
        _show('Ngày sinh phải có dạng dd/MM/yyyy');
        return;
      }
    }

    setState(() => _saving = true);
    try {
      await AppServices.user.update(
        fullName: _nameController.text.trim(),
        dateOfBirth: dob,
        gender: _genderController.text.trim().isEmpty
            ? null
            : _genderController.text.trim(),
        address: _addressController.text.trim().isEmpty
            ? null
            : _addressController.text.trim(),
      );
      if (!mounted) return;
      setState(() => _isEditing = false);
      _show('Thông tin đã được lưu');
    } on ApiException catch (e) {
      _show(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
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
    final details = [
      _field('Họ và tên', Icons.person_outline, _nameController),
      if (_emailController.text.trim().isNotEmpty)
        _field('Email', Icons.mail_outline, _emailController, locked: true),
      if (_phoneController.text.trim().isNotEmpty)
        _field(
          'Số điện thoại',
          Icons.phone_outlined,
          _phoneController,
          locked: true,
          verified: _phoneVerified,
        ),
      _field(
        'Ngày sinh',
        Icons.calendar_today_outlined,
        _dobController,
        hint: 'dd/MM/yyyy',
      ),
      _field('Giới tính', Icons.wc_outlined, _genderController),
      _field(
        'Địa chỉ',
        Icons.location_on_outlined,
        _addressController,
        multiline: true,
      ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Chỉnh sửa hồ sơ' : 'Hồ sơ cá nhân'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      children: [
                        _walletCard(theme),
                        Card(
                          margin: EdgeInsets.zero,
                          elevation: 0,
                          color: colors.surfaceContainerLowest,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            children: [
                              for (final (index, detail)
                                  in details.indexed) ...[
                                if (index > 0)
                                  Divider(
                                    height: 1,
                                    indent: 52,
                                    endIndent: 16,
                                    color: colors.surfaceContainerHigh,
                                  ),
                                detail,
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: FilledButton(
                      style: authButtonStyle,
                      onPressed: _saving
                          ? null
                          : _isEditing
                          ? _saveProfile
                          : () => setState(() => _isEditing = true),
                      child: Text(
                        _saving
                            ? 'Đang lưu…'
                            : _isEditing
                            ? 'Lưu thay đổi'
                            : 'Chỉnh sửa thông tin',
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _walletCard(ThemeData theme) {
    final colors = theme.colorScheme;
    return FutureBuilder<String?>(
      future: _walletCode,
      builder: (context, snapshot) {
        final code = snapshot.data;
        if (code == null || code.isEmpty) {
          return const SizedBox.shrink();
        }
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          elevation: 0,
          color: colors.primaryContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
            leading: CircleAvatar(
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              child: const Icon(Icons.account_balance_wallet_outlined),
            ),
            title: Text(
              'Mã ví AnPay',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.onPrimaryContainer,
              ),
            ),
            subtitle: SelectableText(
              code,
              style: theme.textTheme.titleMedium?.copyWith(
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.w800,
              ),
            ),
            trailing: IconButton(
              tooltip: 'Sao chép mã ví',
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: code));
                if (mounted) _show('Đã sao chép mã ví');
              },
              icon: Icon(Icons.copy_outlined, color: colors.primary, size: 21),
            ),
          ),
        );
      },
    );
  }

  Widget _field(
    String label,
    IconData icon,
    TextEditingController controller, {
    bool locked = false,
    bool verified = false,
    bool multiline = false,
    String? hint,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final editing = _isEditing && !locked;
    final value = controller.text.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Icon(icon, size: 21, color: colors.primary),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: editing ? 6 : 3),
                if (editing)
                  Semantics(
                    label: label,
                    child: TextField(
                      controller: controller,
                      readOnly: _saving,
                      maxLines: multiline ? null : 1,
                      decoration: InputDecoration(
                        hintText: hint ?? 'Chưa cập nhật',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                    ),
                  )
                else
                  SelectableText(
                    value.isEmpty ? 'Chưa cập nhật' : value,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: value.isEmpty
                          ? colors.onSurfaceVariant
                          : colors.onSurface,
                    ),
                  ),
              ],
            ),
          ),
          if (verified)
            const Tooltip(
              message: 'Đã xác minh',
              child: Icon(Icons.verified, size: 20, color: Colors.green),
            )
          else if (_isEditing && locked)
            Icon(Icons.lock_outline, size: 18, color: colors.onSurfaceVariant),
        ],
      ),
    );
  }
}
