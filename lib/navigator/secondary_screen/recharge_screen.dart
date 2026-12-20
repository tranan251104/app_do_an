import 'package:app_do_an/core/vnd_input.dart';
import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/navigator/payment_gateway/anpay_gateway_webview.dart';
import 'package:app_do_an/navigator/navigator_tabbar/schedule_tabbar.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_balance_card.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_transaction_review.dart';
import 'package:flutter/material.dart';

class RechargeScreen extends StatefulWidget {
  const RechargeScreen({super.key});

  @override
  State<RechargeScreen> createState() => _RechargeScreenState();
}

class _RechargeScreenState extends State<RechargeScreen> {
  final TextEditingController _controller = TextEditingController();
  int _amount = 0;
  int? _walletBalance;
  String? _walletCode;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadBalance();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<bool> _loadBalance() async {
    AppLogger.repo('TOPUP_UI', 'Loading wallet balance');
    try {
      final wallet = await AppServices.wallet.me();
      if (!mounted) return false;
      setState(() {
        _walletBalance = (wallet['availableBalance'] as num?)?.toInt();
        _walletCode = wallet['walletCode']?.toString();
      });
      AppLogger.success('TOPUP_UI', 'Wallet balance loaded', {
        'availableBalance': _walletBalance,
      });
      return _walletBalance != null;
    } on ApiException catch (e, stackTrace) {
      AppLogger.error(
        'TOPUP_UI',
        'Loading wallet balance failed',
        error: e,
        stackTrace: stackTrace,
        data: {'code': e.code, 'status': e.statusCode},
      );
      _show(e.message);
      return false;
    }
  }

  void _setQuickAmount(int value) {
    AppLogger.action('TOPUP quick amount pressed', {'amount': value});
    setState(() {
      _amount = value;
      _controller.text = formatVndInput(value);
    });
  }

  Future<void> _handleRecharge() async {
    AppLogger.action('TOPUP: CONFIRM button pressed', {'amount': _amount});

    if (_amount < 10000 || _isLoading) {
      AppLogger.warning('TOPUP_UI', 'Topup ignored by validation/loading', {
        'amount': _amount,
        'loading': _isLoading,
      });
      return;
    }

    setState(() => _isLoading = true);
    final amount = _amount;

    try {
      final confirmed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => WalletTransactionReview(
            title: 'Thanh toán nạp tiền',
            heading: 'Kiểm tra thông tin nạp tiền',
            details: [
              ('Số tiền nạp', formatWalletAmount(amount)),
              ('Phương thức', 'Cổng thanh toán AnPay'),
            ],
            notice: 'Chọn ngân hàng trên cổng thanh toán mô phỏng để tiếp tục.',
            action: 'Thanh toán ${formatWalletAmount(amount)}',
          ),
        ),
      );
      if (!mounted || confirmed != true) return;
      AppLogger.repo('TOPUP_UI', 'Creating ANPAY gateway payment intent', {
        'amount': amount,
      });

      final intent = await AppServices.payment.createAnPayGatewayTopup(amount);
      final paymentUrl = intent['checkoutUrl']?.toString() ?? '';
      final paymentIntentId = intent['paymentIntentId']?.toString() ?? '';
      final backendAmount = (intent['amount'] as num?)?.toInt();
      final status = intent['status']?.toString();

      if (paymentUrl.isEmpty || paymentIntentId.isEmpty) {
        throw const ApiException(
          code: 'PAYMENT_LINK_MISSING',
          message: 'Backend không trả về liên kết thanh toán hợp lệ',
        );
      }

      if (backendAmount != null && backendAmount != amount) {
        AppLogger.warning(
          'TOPUP_UI',
          'Backend amount differs from requested amount',
          {'requestedAmount': amount, 'backendAmount': backendAmount},
        );
      }

      AppLogger.success(
        'TOPUP_UI',
        'ANPAY payment intent created; opening gateway',
        {
          'paymentIntentId': AppLogger.mask(paymentIntentId),
          'amount': backendAmount ?? _amount,
          'status': status,
          'checkoutHost': Uri.tryParse(paymentUrl)?.host,
        },
      );

      if (!mounted) return;

      final paid = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => AnPayGatewayWebView(
            paymentUrl: paymentUrl,
            paymentIntentId: paymentIntentId,
          ),
        ),
      );

      AppLogger.repo('TOPUP_UI', 'ANPAY gateway closed', {
        'paid': paid,
        'paymentIntentId': AppLogger.mask(paymentIntentId),
      });

      // The backend is the source of truth. Always refresh the wallet after
      // returning from checkout instead of changing the balance in Flutter.
      final refreshed = await _loadBalance();
      if (!mounted) return;

      if (paid == true) {
        AppLogger.success(
          'TOPUP_UI',
          'Topup completed and wallet balance refreshed',
          {
            'paymentIntentId': AppLogger.mask(paymentIntentId),
            'availableBalance': _walletBalance,
          },
        );
        final returnHome = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => _RechargeResultScreen(
              amount: backendAmount ?? amount,
              balance: refreshed ? _walletBalance : null,
            ),
          ),
        );
        if (returnHome == true &&
            mounted &&
            ModalRoute.of(context)?.isCurrent == true) {
          Navigator.of(context).pop();
        }
      }
    } on ApiException catch (e, stackTrace) {
      AppLogger.error(
        'TOPUP_UI',
        'Topup failed',
        error: e,
        stackTrace: stackTrace,
        data: {'code': e.code, 'status': e.statusCode},
      );
      _show(e.message);
    } catch (e, stackTrace) {
      AppLogger.error(
        'TOPUP_UI',
        'Topup failed unexpectedly',
        error: e,
        stackTrace: stackTrace,
      );
      _show('Không thể tạo giao dịch nạp tiền: $e');
    } finally {
      if (mounted && _isLoading) setState(() => _isLoading = false);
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
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: colors.outlineVariant),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Nạp tiền vào ví'), centerTitle: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            Text('Nạp tiền từ ngân hàng', style: theme.textTheme.titleLarge),
            const SizedBox(height: 14),
            WalletBalanceCard(balance: _walletBalance, walletCode: _walletCode),
            const SizedBox(height: 24),
            TextField(
              controller: _controller,
              enabled: !_isLoading,
              keyboardType: TextInputType.number,
              inputFormatters: const [VndInputFormatter()],
              onChanged: (value) =>
                  setState(() => _amount = parseVndInput(value) ?? 0),
              style: theme.textTheme.headlineSmall?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w800,
              ),
              decoration: InputDecoration(
                labelText: 'Số tiền muốn nạp',
                hintText: '0',
                suffixText: '₫',
                filled: true,
                fillColor: colors.surfaceContainerLowest,
                border: border,
                enabledBorder: border,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final value in const [100000, 200000, 500000])
                  ChoiceChip(
                    selected: _amount == value,
                    label: Text(formatWalletAmount(value)),
                    onSelected: _isLoading
                        ? null
                        : (_) => _setQuickAmount(value),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            ListTile(
              tileColor: colors.primaryContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              leading: const Icon(Icons.info_outline),
              title: const Text('Nạp tối thiểu 10.000 ₫'),
              subtitle: const Text(
                'Chọn ngân hàng trên cổng thanh toán AnPay.',
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _amount >= 10000 && !_isLoading
                  ? _handleRecharge
                  : null,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              child: _isLoading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Tiếp tục thanh toán'),
            ),
          ],
        ),
      ),
    );
  }
}

class _RechargeResultScreen extends StatelessWidget {
  const _RechargeResultScreen({required this.amount, required this.balance});

  final int amount;
  final int? balance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final walletBalance = balance;
    return Scaffold(
      appBar: AppBar(title: const Text('Kết quả nạp tiền'), centerTitle: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Icon(
              Icons.check_circle_outline,
              color: Colors.green.shade700,
              size: 56,
            ),
            const SizedBox(height: 12),
            Text(
              'Nạp tiền thành công',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 20),
            WalletTransactionDetails(
              details: [
                ('Số tiền nạp', formatWalletAmount(amount)),
                if (walletBalance != null)
                  ('Số dư sau nạp', formatWalletAmount(walletBalance)),
                ('Nguồn tiền', 'Cổng thanh toán AnPay'),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ScheduleTabbar(showBackButton: true),
                ),
              ),
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('Xem lịch sử giao dịch'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Về trang chủ'),
            ),
          ],
        ),
      ),
    );
  }
}
