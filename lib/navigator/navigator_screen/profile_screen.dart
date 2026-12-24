import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/navigator/navigator_widget/anpay_app_bar.dart';
import 'package:app_do_an/navigator/navigator_widget/auth_header.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _selectedGender;
  DateTime? _selectedDate;
  final _nameController = TextEditingController();
  final _identifierController = TextEditingController();
  final _addressController = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    AppLogger.repo('PROFILE_UI', 'Loading profile data');
    try {
      final data = await AppServices.user.me();
      if (!mounted) return;
      setState(() {
        _nameController.text = data['fullName']?.toString() ?? '';
        final email = data['email']?.toString() ?? '';
        final phone = data['phone']?.toString() ?? '';
        _identifierController.text = email.isNotEmpty ? email : phone;
        _addressController.text = data['address']?.toString() ?? '';
        final gender = data['gender']?.toString() ?? '';
        _selectedGender = gender.isEmpty ? null : gender;
        _selectedDate = DateTime.tryParse(
          data['dateOfBirth']?.toString() ?? '',
        );
      });
    } on ApiException catch (e) {
      _show(e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveProfile() async {
    AppLogger.action('PROFILE save button pressed');
    setState(() => _loading = true);
    try {
      await AppServices.user.update(
        fullName: _nameController.text.trim(),
        dateOfBirth: _selectedDate,
        gender: _selectedGender,
        address: _addressController.text.trim().isEmpty
            ? null
            : _addressController.text.trim(),
      );
      if (!mounted) return;
      await context.push<void>('/goal');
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
  void dispose() {
    _nameController.dispose();
    _identifierController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final first = DateTime(1900);
    final previous = _selectedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate:
          previous == null ||
              previous.isBefore(first) ||
              previous.isAfter(today)
          ? DateTime(2000)
          : previous,
      firstDate: first,
      lastDate: today,
    );
    if (mounted && picked != null) setState(() => _selectedDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final genders = {
      'Nam',
      'Nữ',
      'Khác',
      if (_selectedGender case final gender?) gender,
    };
    final date = _selectedDate;

    return Scaffold(
      appBar: anPayAppBar(context, title: 'Thiết lập tài khoản'),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  const AuthHeader(
                    title: 'Cập nhật hồ sơ cá nhân',
                    description:
                        'Hoàn thiện thông tin tài khoản AnPay của bạn.',
                  ),
                  const SizedBox(height: 24),
                  _ProfileField(
                    label: 'Họ và tên',
                    child: TextField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: _inputDeco(hint: 'Nhập họ và tên'),
                    ),
                  ),
                  _ProfileField(
                    label: 'Email hoặc số điện thoại',
                    child: TextField(
                      controller: _identifierController,
                      readOnly: true,
                      decoration: _inputDeco(
                        fillColor: colors.surfaceContainerLow,
                        suffixIcon: const Icon(Icons.lock_outline, size: 18),
                      ),
                    ),
                  ),
                  _ProfileField(
                    label: 'Ngày sinh',
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: colors.outlineVariant),
                      ),
                      tileColor: colors.surfaceContainerLowest,
                      title: Text(
                        date == null
                            ? 'Chọn ngày sinh'
                            : DateFormat('dd/MM/yyyy').format(date),
                      ),
                      trailing: Icon(
                        Icons.calendar_today_outlined,
                        size: 20,
                        color: colors.primary,
                      ),
                      onTap: _pickDate,
                    ),
                  ),
                  _ProfileField(
                    label: 'Giới tính',
                    child: DropdownButtonFormField<String>(
                      decoration: _inputDeco(),
                      hint: const Text('Chọn giới tính'),
                      initialValue: _selectedGender,
                      isExpanded: true,
                      items: [
                        for (final value in genders)
                          DropdownMenuItem(value: value, child: Text(value)),
                      ],
                      onChanged: (value) =>
                          setState(() => _selectedGender = value),
                    ),
                  ),
                  _ProfileField(
                    label: 'Địa chỉ',
                    child: TextField(
                      controller: _addressController,
                      decoration: _inputDeco(hint: 'Nhập địa chỉ'),
                    ),
                  ),
                  ListTile(
                    tileColor: colors.primaryContainer,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    leading: Icon(
                      Icons.info_outline,
                      color: colors.onPrimaryContainer,
                    ),
                    title: const Text('CMND/CCCD'),
                    subtitle: const Text(
                      'AnPay chưa hỗ trợ lưu thông tin CMND/CCCD.',
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _saveProfile,
                    child: const Text('Tiếp tục'),
                  ),
                ],
              ),
      ),
    );
  }

  InputDecoration _inputDeco({
    String? hint,
    Color? fillColor,
    Widget? suffixIcon,
  }) {
    final colors = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: colors.outlineVariant),
    );
    return InputDecoration(
      hintText: hint,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      filled: true,
      fillColor: fillColor ?? colors.surfaceContainerLowest,
      border: border,
      enabledBorder: border,
    );
  }
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 6),
          Semantics(label: label, child: child),
        ],
      ),
    );
  }
}
