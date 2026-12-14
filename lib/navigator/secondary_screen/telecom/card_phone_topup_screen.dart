import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_balance_card.dart';
import 'package:flutter/material.dart';
import 'package:app_do_an/navigator/model/payment_account.dart';
import 'package:app_do_an/navigator/fourth_screen/transfer_money_form_screen.dart';

class CardTopupScreen extends StatefulWidget {
  final int walletBalance;
  const CardTopupScreen({super.key, required this.walletBalance});

  @override
  State<CardTopupScreen> createState() => _CardTopupScreenState();
}

class _CardTopupScreenState extends State<CardTopupScreen> {
  String? _selectedProvider;
  int? _selectedAmount;
  int _quantity = 1;
  final List<int> amounts = [10000, 20000, 50000, 100000, 200000, 500000];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final denomination = _selectedAmount;
    final total = denomination == null ? null : denomination * _quantity;
    return Scaffold(
      appBar: AppBar(title: const Text("Mua thẻ cào"), centerTitle: true),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Chọn nhà mạng và mệnh giá',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Chọn nhà mạng",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    children: ["Viettel", "MobiFone", "VinaPhone"].map((p) {
                      final isSelected = _selectedProvider == p;
                      return ChoiceChip(
                        label: Text(p),
                        selected: isSelected,
                        onSelected: (_) {
                          AppLogger.action('CARD TOPUP provider selected', {
                            'provider': p,
                          });
                          setState(() => _selectedProvider = p);
                        },
                        selectedColor: colors.primary,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  DropdownButtonFormField<int>(
                    initialValue: _quantity,
                    decoration: const InputDecoration(
                      labelText: 'Số lượng thẻ',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (var quantity = 1; quantity <= 5; quantity++)
                        DropdownMenuItem(
                          value: quantity,
                          child: Text('$quantity thẻ'),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _quantity = value ?? 1),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Chọn mệnh giá",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          childAspectRatio: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                    itemCount: amounts.length,
                    itemBuilder: (context, index) {
                      final amt = amounts[index];
                      final isSelected = _selectedAmount == amt;
                      return InkWell(
                        onTap: () {
                          AppLogger.action('CARD TOPUP amount selected', {
                            'amount': amt,
                          });
                          setState(() => _selectedAmount = amt);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: isSelected
                                  ? colors.primary
                                  : Colors.grey.shade300,
                              width: 2,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            color: isSelected
                                ? colors.primaryContainer
                                : Colors.white,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            formatWalletAmount(amt),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isSelected ? colors.primary : Colors.black,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  if (total != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Tổng mệnh giá: ${formatWalletAmount(total)}',
                      style: theme.textTheme.titleMedium,
                    ),
                    if (total > widget.walletBalance)
                      Text(
                        'Số dư ví không đủ',
                        style: TextStyle(color: colors.error),
                      ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed:
                  (_selectedProvider != null &&
                      total != null &&
                      total <= widget.walletBalance)
                  ? () {
                      AppLogger.action('CARD TOPUP buy pressed', {
                        'provider': _selectedProvider,
                        'amount': _selectedAmount,
                      });
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TransferMoneyFormScreen(
                            account: PaymentAccount.fromService(
                              serviceName: "Mua mã thẻ",
                              provider: _selectedProvider!,
                              detail:
                                  "$_quantity thẻ • ${formatWalletAmount(denomination!)} / thẻ",
                              accountNumber: "CARD/$_selectedProvider",
                            ),
                            presetAmount: total,
                          ),
                        ),
                      );
                    }
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: colors.primary,
                minimumSize: const Size(double.infinity, 50),
              ),
              child: const Text(
                "Xem chi tiết",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
