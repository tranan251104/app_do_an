import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

String formatWalletAmount(num amount) =>
    '${NumberFormat.decimalPattern('vi').format(amount)} ₫';

class WalletBalanceCard extends StatelessWidget {
  const WalletBalanceCard({
    super.key,
    required this.balance,
    this.walletCode,
    this.hideBalance = false,
    this.onToggleBalance,
  });

  final num? balance;
  final String? walletCode;
  final bool hideBalance;
  final VoidCallback? onToggleBalance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final code = walletCode;
    final amount = balance;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SỐ DƯ VÍ ANPAY',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.onPrimary,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    hideBalance
                        ? '•••••• ₫'
                        : amount == null
                        ? '—'
                        : formatWalletAmount(amount),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: colors.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (onToggleBalance != null)
                  IconButton(
                    tooltip: hideBalance ? 'Hiện số dư' : 'Ẩn số dư',
                    onPressed: onToggleBalance,
                    color: colors.onPrimary,
                    icon: Icon(
                      hideBalance
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
              ],
            ),
            if (code != null && code.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Ví chính • $code',
                style: TextStyle(color: colors.onPrimary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
