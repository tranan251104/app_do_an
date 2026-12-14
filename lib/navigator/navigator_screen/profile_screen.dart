import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/network/api_exception.dart';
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
      context.go('/goal');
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
                    screenLabel: 'Thiết lập tài khoản',
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: _inputDeco('Họ và tên', Icons.person_outline),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _identifierController,
                    readOnly: true,
                    decoration: _inputDeco(
                      'Email hoặc số điện thoại',
                      Icons.alternate_email,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: colors.outlineVariant),
                    ),
                    tileColor: colors.surfaceContainerLowest,
                    leading: Icon(
                      Icons.calendar_today_outlined,
                      color: colors.primary,
                    ),
                    title: const Text('Ngày sinh'),
                    subtitle: Text(
                      date == null
                          ? 'Chọn ngày sinh'
                          : DateFormat('dd/MM/yyyy').format(date),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _pickDate,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    decoration: _inputDeco('Giới tính', Icons.person_outline),
                    initialValue: _selectedGender,
                    isExpanded: true,
                    items: [
                      for (final value in genders)
                        DropdownMenuItem(value: value, child: Text(value)),
                    ],
                    onChanged: (value) =>
                        setState(() => _selectedGender = value),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _addressController,
                    decoration: _inputDeco(
                      'Địa chỉ',
                      Icons.location_on_outlined,
                    ),
                  ),
                  const SizedBox(height: 16),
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

  InputDecoration _inputDeco(String label, IconData icon) {
    final colors = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: colors.outlineVariant),
    );
    return InputDecoration(
      prefixIcon: Icon(icon, color: colors.primary),
      labelText: label,
      filled: true,
      fillColor: colors.surfaceContainerLowest,
      border: border,
      enabledBorder: border,
    );
  }
}
