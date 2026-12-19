import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:app_do_an/features/payment/presentation/demo_utility_checkout_screen.dart';

class GenericBillScreen extends StatefulWidget {
  final String title;
  final String inputLabel;
  final String hintText;
  final String serviceType; // 'electric', 'water', 'internet'...
  final List<String> providers;

  const GenericBillScreen({
    super.key,
    required this.title,
    required this.inputLabel,
    required this.hintText,
    required this.serviceType,
    required this.providers,
  });

  @override
  State<GenericBillScreen> createState() => _GenericBillScreenState();
}

class _GenericBillScreenState extends State<GenericBillScreen> {
  final _idController = TextEditingController();
  String? _selectedProvider;
  String _customerId = '';

  @override
  void initState() {
    super.initState();
    _selectedProvider = widget.providers.firstOrNull;
  }

  @override
  void dispose() {
    _idController.dispose();
    super.dispose();
  }

  void _openLookup() {
    final provider = _selectedProvider;
    if (provider == null || _customerId.isEmpty) return;
    AppLogger.action('BILL lookup pressed', {
      'service': widget.serviceType,
      'provider': provider,
      'customerId': AppLogger.mask(_customerId),
    });
    final amount = switch (widget.serviceType) {
      'electric' => 175000,
      'water' => 85000,
      'internet' || 'tv' => 120000,
      _ => 100000,
    };
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => DemoUtilityCheckoutScreen(
          service: widget.title,
          provider: provider,
          detail: 'Hóa đơn mẫu · ${AppLogger.mask(_customerId)}',
          amount: amount,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: colors.outlineVariant),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Tra cứu hóa đơn'), centerTitle: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            Text(
              'Nhập thông tin hóa đơn',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(widget.title, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              initialValue: _selectedProvider,
              isExpanded: true,
              items: [
                for (final provider in widget.providers)
                  DropdownMenuItem(
                    value: provider,
                    child: Text(provider, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => _selectedProvider = value),
              decoration: InputDecoration(
                labelText: 'Nhà cung cấp',
                filled: true,
                fillColor: colors.surfaceContainerLowest,
                border: border,
                enabledBorder: border,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _idController,
              textInputAction: TextInputAction.done,
              onChanged: (value) => setState(() => _customerId = value.trim()),
              onSubmitted: (_) => _openLookup(),
              decoration: InputDecoration(
                labelText: widget.inputLabel,
                hintText: widget.hintText,
                filled: true,
                fillColor: colors.surfaceContainerLowest,
                border: border,
                enabledBorder: border,
              ),
            ),
            const SizedBox(height: 14),
            ListTile(
              tileColor: colors.primaryContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              leading: const Icon(Icons.info_outline),
              title: const Text(
                'Mã khách hàng thường có trên hóa đơn kỳ gần nhất.',
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _selectedProvider == null || _customerId.isEmpty
                  ? null
                  : _openLookup,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              child: const Text('Tra cứu hóa đơn'),
            ),
          ],
        ),
      ),
    );
  }
}
