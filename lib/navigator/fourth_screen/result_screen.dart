import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/navigator/navigator_screen/tabbar_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_balance_card.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_transaction_review.dart';
import 'package:app_do_an/navigator/navigator_screen/transaction_receipt_screen.dart';

class TransactionResultScreen extends StatelessWidget {
  final String bankName;
  final String accountName;
  final int amount;
  final String time;
  final bool isServiceTransaction;
  final bool isSimulation;
  final String? providerReference;
  final String transactionId;

  const TransactionResultScreen({
    super.key,
    required this.bankName,
    required this.accountName,
    required this.amount,
    required this.time,
    required this.transactionId,
    this.isServiceTransaction = false,
    this.isSimulation = false,
    this.providerReference,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = isSimulation
        ? 'Chuyển khoản mô phỏng thành công'
        : isServiceTransaction
        ? 'Thanh toán thành công'
        : 'Chuyển tiền thành công';
    final reference = providerReference;
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          isSimulation ? 'Kết quả chuyển khoản' : 'Kết quả giao dịch',
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 56,
              color: Colors.green.shade700,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              formatWalletAmount(amount),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 20),
            WalletTransactionDetails(
              details: [
                (isServiceTransaction ? 'Dịch vụ' : 'Người nhận', accountName),
                if (!isServiceTransaction && bankName.trim().isNotEmpty)
                  (isSimulation ? 'Ngân hàng nhận' : 'Nơi nhận', bankName),
                ('Thời gian', time),
                if (reference != null && reference.trim().isNotEmpty)
                  ('Mã mô phỏng', reference),
              ],
            ),
            if (isSimulation) ...[
              const SizedBox(height: 12),
              const Text(
                'Số dư ví AnPay đã được ghi nhận. Ngân hàng không nhận tiền thật.',
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TransactionReceiptScreen(
                      transactionId: transactionId,
                      data: {
                        'status': 'COMPLETED',
                        'direction': 'OUT',
                        'amount': amount,
                        'counterpartyName': accountName,
                        'bankName': bankName,
                        'displayTime': time,
                        'simulated': isSimulation,
                        if (reference != null) 'providerReference': reference,
                      },
                    ),
                  ),
                ),
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('Xem biên nhận'),
              ),
              const SizedBox(height: 8),
              FilledButton.tonal(
                onPressed: () {
                  AppLogger.action('TRANSACTION RESULT home pressed', {
                    'amount': amount,
                    'simulation': isSimulation,
                  });
                  Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const TabbarScreen()),
                    (_) => false,
                  );
                },
                child: const Text('Về trang chủ'),
              ),
              const SizedBox(height: 8),
              FilledButton.tonal(
                onPressed: () =>
                    context.go('/tabbar/transfer', extra: transactionId),
                child: const Text('Tiếp tục chuyển tiền'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
