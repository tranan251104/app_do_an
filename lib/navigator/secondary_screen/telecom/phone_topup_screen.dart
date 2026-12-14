import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_balance_card.dart';
import 'package:flutter/material.dart';
import 'package:app_do_an/navigator/model/payment_account.dart';
import 'package:app_do_an/navigator/fourth_screen/transfer_money_form_screen.dart';

class PhoneTopupScreen extends StatefulWidget {
  final int walletBalance;

  const PhoneTopupScreen({super.key, required this.walletBalance});

  @override
  State<PhoneTopupScreen> createState() => _PhoneTopupScreenState();
}

class _PhoneTopupScreenState extends State<PhoneTopupScreen> {
  final _phoneController = TextEditingController();
  final _amountController = TextEditingController();

  int? _selectedAmount;
  String? _provider;

  final List<int> amounts = [10000, 20000, 50000, 100000, 200000];

  bool get isFormValid {
    final cleanVal = _amountController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final entered = int.tryParse(cleanVal) ?? 0;
    if (entered > widget.walletBalance) return false;
    final phone = _phoneController.text.replaceAll(RegExp(r'[\s.-]'), '');
    return RegExp(r'^(?:0|\+84|84)\d{9}$').hasMatch(phone) && entered > 0;
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text("Nạp điện thoại"), centerTitle: true),
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nạp tiền cho thuê bao',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Số điện thoại",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: "Nhập số điện thoại",
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    "Chọn mệnh giá",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: amounts.map((amount) {
                      final isSelected = _selectedAmount == amount;
                      return ChoiceChip(
                        label: Text(formatWalletAmount(amount)),
                        selected: isSelected,
                        onSelected: (_) {
                          AppLogger.action('PHONE TOPUP amount selected', {
                            'amount': amount,
                          });
                          setState(() {
                            _selectedAmount = amount;
                            _amountController.text = amount.toString();
                          });
                        },
                        selectedColor: colors.primary,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    "Hoặc nhập số tiền khác",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: "Nhập số tiền (VNĐ)",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      errorText:
                          (_amountController.text.isNotEmpty &&
                              int.tryParse(
                                    _amountController.text.replaceAll(
                                      RegExp(r'[^0-9]'),
                                      '',
                                    ),
                                  ) !=
                                  null &&
                              int.parse(
                                    _amountController.text.replaceAll(
                                      RegExp(r'[^0-9]'),
                                      '',
                                    ),
                                  ) >
                                  widget.walletBalance)
                          ? "❌ Số dư ví không đủ"
                          : null,
                    ),
                    onChanged: (value) {
                      setState(() {
                        _selectedAmount = null;
                      });
                    },
                  ),

                  const SizedBox(height: 12),
                  Text(
                    "Số dư ví hiện tại: ${formatWalletAmount(widget.walletBalance)}",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _provider,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Nhà mạng (tùy chọn)',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final provider in const [
                        'Viettel',
                        'MobiFone',
                        'VinaPhone',
                      ])
                        DropdownMenuItem(
                          value: provider,
                          child: Text(provider),
                        ),
                    ],
                    onChanged: (value) => setState(() => _provider = value),
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: isFormValid
                    ? () {
                        AppLogger.action('PHONE TOPUP continue pressed', {
                          'phone': AppLogger.mask(_phoneController.text),
                        });
                        final cleanVal = _amountController.text.replaceAll(
                          RegExp(r'[^0-9]'),
                          '',
                        );
                        final amount = int.parse(cleanVal);

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TransferMoneyFormScreen(
                              account: PaymentAccount.fromService(
                                serviceName: "Nạp tiền điện thoại",
                                provider: _provider ?? "Điện thoại",
                                detail: _phoneController.text.trim(),
                                accountNumber: "TOPUP/${_phoneController.text}",
                              ),
                              presetAmount: amount,
                            ),
                          ),
                        );
                      }
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  "Tiếp tục",
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
