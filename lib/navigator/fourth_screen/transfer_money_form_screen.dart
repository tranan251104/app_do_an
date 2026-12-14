import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/navigator/fourth_screen/otp_confirm_screen.dart';
import 'package:app_do_an/features/smart_otp/presentation/smart_otp_flow.dart';
import 'package:app_do_an/navigator/model/bank_catalog.dart';
import 'package:app_do_an/navigator/model/payment_account.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_balance_card.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_transaction_review.dart';
import 'package:flutter/material.dart';

class TransferMoneyFormScreen extends StatefulWidget {
  final PaymentAccount account;
  final int? presetAmount;

  const TransferMoneyFormScreen({
    super.key,
    required this.account,
    this.presetAmount,
  });

  @override
  State<TransferMoneyFormScreen> createState() =>
      _TransferMoneyFormScreenState();
}

class _TransferMoneyFormScreenState extends State<TransferMoneyFormScreen> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  int _walletBalance = 0;
  bool _balanceLoaded = false;
  String? _walletCode;
  bool _isLoading = false;

  bool get _isInternalAnPay =>
      widget.account.accountNumber.toUpperCase().startsWith('ANP') ||
      widget.account.provider.toUpperCase().contains('ANPAY');

  bool get _isExternalBank => !_isInternalAnPay && !widget.account.isService;

  // Same Vietnamese phone formats supported by TransferRecipientResolver.java.
  bool get _isPhoneRecipient {
    if (!_isInternalAnPay) return false;
    final compact = widget.account.accountNumber.replaceAll(
      RegExp(r'[\s().-]'),
      '',
    );
    return RegExp(
      r'^(?:0[0-9]{9}|(?:\+84|84|0084)[0-9]{9})$',
    ).hasMatch(compact);
  }

  BankOption? get _bank =>
      bankByBin(widget.account.bankBin) ?? bankByName(widget.account.provider);

  String? get _bankBin => widget.account.bankBin ?? _bank?.bin;

  @override
  void initState() {
    super.initState();
    if (!widget.account.isService) _loadBalance();
    if (widget.presetAmount != null) {
      _amountController.text = widget.presetAmount.toString();
    }
    _amountController.addListener(_redraw);
  }

  @override
  void dispose() {
    _amountController.removeListener(_redraw);
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  Future<void> _loadBalance() async {
    AppLogger.repo('TRANSFER_UI', 'Loading wallet balance for transfer form');
    try {
      final wallet = await AppServices.wallet.me();
      if (!mounted) return;
      setState(() {
        _walletBalance = (wallet['availableBalance'] as num?)?.toInt() ?? 0;
        _balanceLoaded = wallet['availableBalance'] is num;
        _walletCode = wallet['walletCode']?.toString();
      });
      AppLogger.success('TRANSFER_UI', 'Wallet balance loaded', {
        'availableBalance': _walletBalance,
      });
    } on ApiException catch (e, stackTrace) {
      AppLogger.error(
        'TRANSFER_UI',
        'Wallet balance load failed',
        error: e,
        stackTrace: stackTrace,
      );
      _show(e.message);
    }
  }

  int _parseAmount() {
    final digits = _amountController.text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }

  String get _recipientReference => _isExternalBank
      ? '${widget.account.provider} • ${_maskAccount(widget.account.accountNumber)}'
      : '${_isPhoneRecipient ? 'Số điện thoại' : 'Ví AnPay'} • ${widget.account.accountNumber}';

  Future<void> _prepareTransfer() async {
    final amount = _parseAmount();
    AppLogger.action(
      _isExternalBank
          ? 'EXTERNAL_TRANSFER: CONTINUE button pressed'
          : 'TRANSFER: CONTINUE button pressed',
      {
        'recipient': AppLogger.mask(widget.account.accountNumber),
        'provider': widget.account.provider,
        'amount': amount,
      },
    );

    if (widget.account.isService) {
      AppLogger.warning(
        'TRANSFER_UI',
        'Transfer blocked: service payment is not supported here',
        {'provider': widget.account.provider},
      );
      _show('Thanh toán dịch vụ chưa được hỗ trợ ở màn chuyển tiền này.');
      return;
    }

    if (amount < 10000) {
      AppLogger.warning(
        'TRANSFER_UI',
        'Transfer blocked: amount below minimum',
        {'amount': amount},
      );
      _show('Số tiền tối thiểu là 10.000₫');
      return;
    }

    if (amount > _walletBalance) {
      AppLogger.warning(
        'TRANSFER_UI',
        'Transfer blocked: insufficient balance',
        {'amount': amount, 'availableBalance': _walletBalance},
      );
      _show('Số dư không đủ');
      return;
    }

    if (_isExternalBank && (_bankBin == null || _bankBin!.isEmpty)) {
      AppLogger.warning(
        'EXTERNAL_TRANSFER_UI',
        'Transfer blocked: bank BIN missing',
        {'bank': widget.account.provider},
      );
      _show('Ngân hàng này chưa có mã BIN để mô phỏng chuyển tiền.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final note = _noteController.text.trim();
      final confirmed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => WalletTransactionReview(
            title: _isExternalBank
                ? 'Xác nhận chuyển khoản'
                : 'Xác nhận chuyển tiền',
            heading: 'Kiểm tra thông tin',
            details: [
              ('Người nhận', widget.account.name),
              ('Tài khoản nhận', _recipientReference),
              ('Số tiền chuyển', formatWalletAmount(amount)),
              if (note.isNotEmpty) ('Nội dung', note),
              ('Nguồn tiền', 'Ví AnPay'),
            ],
            notice: _isExternalBank
                ? 'Đây là chuyển khoản mô phỏng. Ngân hàng không nhận tiền thật.'
                : 'Kiểm tra người nhận và số tiền trước khi xác thực giao dịch.',
          ),
        ),
      );
      if (!mounted || confirmed != true) return;
      if (_isExternalBank) {
        if (!await SmartOtpFlow.ensureActivated(context) || !mounted) return;
        await _prepareExternal(amount);
      } else {
        if (!await SmartOtpFlow.ensureActivated(context) || !mounted) return;
        await _prepareInternal(amount);
      }
    } on ApiException catch (e, stackTrace) {
      AppLogger.error(
        _isExternalBank ? 'EXTERNAL_TRANSFER_UI' : 'TRANSFER_UI',
        'Prepare transfer failed',
        error: e,
        stackTrace: stackTrace,
        data: {'code': e.code, 'status': e.statusCode},
      );
      _show(e.message);
    } catch (e, stackTrace) {
      AppLogger.error(
        _isExternalBank ? 'EXTERNAL_TRANSFER_UI' : 'TRANSFER_UI',
        'Prepare transfer failed unexpectedly',
        error: e,
        stackTrace: stackTrace,
      );
      _show('Không thể chuẩn bị giao dịch: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _prepareInternal(int amount) async {
    AppLogger.repo('TRANSFER_UI', 'Preparing internal AnPay transfer', {
      'amount': amount,
      'recipient': AppLogger.mask(widget.account.accountNumber),
    });

    final prepared = await AppServices.transfer.prepare(
      walletCode: _isPhoneRecipient ? null : widget.account.accountNumber,
      recipientPhone: _isPhoneRecipient ? widget.account.accountNumber : null,
      amount: amount,
      note: _noteController.text,
    );

    AppLogger.success(
      'TRANSFER_UI',
      'Internal transfer prepared; opening OTP screen',
      {'transactionId': AppLogger.mask(prepared['transactionId']?.toString())},
    );

    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OtpConfirmScreen(
          transferId: prepared['transactionId'].toString(),
          reference: prepared['reference']?.toString() ?? '',
          receiverName:
              prepared['receiverDisplayName']?.toString() ??
              widget.account.name,
          receiverWalletCode:
              prepared['receiverWalletCode']?.toString() ??
              widget.account.accountNumber,
          amount: (prepared['amount'] as num?)?.toInt() ?? amount,
          expiresAt: DateTime.tryParse(prepared['expiresAt']?.toString() ?? ''),
          otpChannel: prepared['otpChannel']?.toString(),
        ),
      ),
    );
    await _loadBalance();
  }

  Future<void> _prepareExternal(int amount) async {
    AppLogger.repo(
      'EXTERNAL_TRANSFER_UI',
      'Preparing simulated bank transfer',
      {
        'amount': amount,
        'bank': widget.account.provider,
        'bankBin': _bankBin,
        'account': AppLogger.mask(widget.account.accountNumber),
      },
    );

    final prepared = await AppServices.transfer.prepareExternal(
      bankBin: _bankBin!,
      bankName: widget.account.provider,
      accountNumber: widget.account.accountNumber,
      accountName: widget.account.name,
      amount: amount,
      note: _noteController.text,
    );

    AppLogger.success(
      'EXTERNAL_TRANSFER_UI',
      'Simulated bank transfer prepared; opening OTP screen',
      {
        'transactionId': AppLogger.mask(prepared['transactionId']?.toString()),
        'bank': prepared['bankName']?.toString(),
        'status': prepared['status']?.toString(),
      },
    );

    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OtpConfirmScreen(
          transferId: prepared['transactionId'].toString(),
          reference: prepared['reference']?.toString() ?? '',
          receiverName:
              prepared['accountName']?.toString() ?? widget.account.name,
          receiverWalletCode:
              prepared['accountNumberMasked']?.toString() ??
              _maskAccount(widget.account.accountNumber),
          amount: (prepared['amount'] as num?)?.toInt() ?? amount,
          expiresAt: DateTime.tryParse(prepared['expiresAt']?.toString() ?? ''),
          external: true,
          bankName: prepared['bankName']?.toString() ?? widget.account.provider,
          otpChannel: prepared['otpChannel']?.toString(),
        ),
      ),
    );
    await _loadBalance();
  }

  String _maskAccount(String value) {
    if (value.length <= 4) return '****';
    return '****${value.substring(value.length - 4)}';
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.account.isService) {
      final account = widget.account;
      final detail = account.detail;
      final amount = widget.presetAmount;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Chi tiết dịch vụ'),
          centerTitle: true,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                account.name,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              WalletTransactionDetails(
                details: [
                  ('Nhà cung cấp', account.provider),
                  if (detail != null && detail.isNotEmpty)
                    ('Thông tin', detail),
                  if (amount != null)
                    ('Số tiền tham khảo', formatWalletAmount(amount)),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Dịch vụ này chưa hỗ trợ thanh toán bằng ví. Số dư ví chưa thay đổi.',
              ),
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Quay lại'),
              ),
            ],
          ),
        ),
      );
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: colors.outlineVariant),
    );

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          widget.account.isService
              ? 'Thanh toán'
              : _isExternalBank
              ? 'Thông tin chuyển khoản'
              : 'Thông tin chuyển tiền',
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            WalletBalanceCard(
              balance: _balanceLoaded ? _walletBalance : null,
              walletCode: _walletCode,
            ),
            const SizedBox(height: 16),
            Text('Người nhận', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              elevation: 0,
              margin: EdgeInsets.zero,
              color: colors.surfaceContainerLowest,
              child: ListTile(
                leading: _recipientLogo(),
                title: Text(widget.account.name),
                subtitle: Text(_recipientReference),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _amountController,
              enabled: !_isLoading,
              keyboardType: TextInputType.number,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w800,
              ),
              decoration: InputDecoration(
                labelText: 'Số tiền chuyển',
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
                for (final amount in const [100000, 200000, 500000])
                  ChoiceChip(
                    selected: _parseAmount() == amount,
                    label: Text(formatWalletAmount(amount)),
                    onSelected: _isLoading
                        ? null
                        : (_) => _amountController.text = amount.toString(),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _noteController,
              enabled: !_isLoading,
              decoration: InputDecoration(
                labelText: 'Nội dung chuyển tiền (tùy chọn)',
                filled: true,
                fillColor: colors.surfaceContainerLowest,
                border: border,
                enabledBorder: border,
              ),
            ),
            if (_isExternalBank) ...[
              const SizedBox(height: 12),
              const Text(
                'Giao dịch mô phỏng. Ngân hàng nhận sẽ không nhận tiền thật.',
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _amountController.text.isNotEmpty && !_isLoading
                  ? _prepareTransfer
                  : null,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              child: _isLoading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Tiếp tục'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recipientLogo() {
    if (_isExternalBank && (_bank?.logoUrl.isNotEmpty ?? false)) {
      return Container(
        width: 52,
        height: 52,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Image.network(
          _bank!.logoUrl,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) =>
              const Icon(Icons.account_balance, color: Colors.deepPurple),
        ),
      );
    }

    return CircleAvatar(
      backgroundColor: Colors.deepPurpleAccent.shade100,
      child: Text(
        widget.account.name.isEmpty
            ? 'A'
            : widget.account.name[0].toUpperCase(),
        style: const TextStyle(color: Colors.white),
      ),
    );
  }
}
