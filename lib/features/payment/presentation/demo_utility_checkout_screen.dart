import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/core/util/idempotency_key.dart';
import 'package:app_do_an/features/smart_otp/presentation/smart_otp_flow.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_balance_card.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_transaction_review.dart';
import 'package:flutter/material.dart';

class DemoUtilityCheckoutScreen extends StatefulWidget {
  const DemoUtilityCheckoutScreen({
    super.key,
    required this.service,
    required this.provider,
    this.detail,
    this.amount = 0,
    this.promotionId,
  });

  final String service;
  final String provider;
  final String? detail;
  final int amount;
  final String? promotionId;

  @override
  State<DemoUtilityCheckoutScreen> createState() =>
      _DemoUtilityCheckoutScreenState();
}

class _DemoUtilityCheckoutScreenState extends State<DemoUtilityCheckoutScreen> {
  String _idempotencyKey = IdempotencyKey.generate();
  Map<String, dynamic>? _quote;
  Map<String, dynamic>? _receipt;
  String? _transactionId;
  String? _error;
  bool _busy = true;

  Map<String, dynamic> get _order => {
    'service': widget.service,
    'provider': widget.provider,
    'amount': widget.amount,
    if (widget.promotionId != null) 'promotionId': widget.promotionId,
  };

  @override
  void initState() {
    super.initState();
    _loadQuote();
  }

  void _startRequest() {
    setState(() {
      _busy = true;
      _error = null;
    });
  }

  void _recordError(Object error) {
    if (!mounted) return;
    setState(() {
      _error = error is ApiException
          ? error.message
          : 'Không thể xử lý thanh toán demo. Vui lòng thử lại.';
    });
  }

  void _finishRequest() {
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _loadQuote() async {
    _startRequest();
    try {
      final quote = await AppServices.payment.quoteUtilityDemo(_order);
      if (mounted) setState(() => _quote = quote);
    } catch (error) {
      _recordError(error);
    } finally {
      _finishRequest();
    }
  }

  Future<void> _pay({bool renew = false}) async {
    _startRequest();
    try {
      if (!await SmartOtpFlow.ensureActivated(context) || !mounted) return;
      final prepared = await AppServices.payment.prepareUtilityDemo(
        _order,
        _idempotencyKey,
      );
      if (!mounted) return;
      if (prepared['status'] == 'COMPLETED') {
        setState(() => _receipt = prepared);
        return;
      }
      if (prepared['status'] == 'FAILED') {
        setState(() {
          _transactionId = null;
          _idempotencyKey = IdempotencyKey.generate();
          _error = 'Yêu cầu đã thất bại. Ví chưa bị trừ tiền. Hãy xác nhận lại để tạo yêu cầu mới.';
        });
        return;
      }
      final reviewedQuote = _quote!;
      final preparedQuote = Map<String, dynamic>.from(prepared['quote'] as Map);
      final id = prepared['transactionId'] as String;
      setState(() {
        _transactionId = id;
        _quote = preparedQuote;
      });
      if (preparedQuote.entries.any(
        (item) => reviewedQuote[item.key] != item.value,
      )) {
        setState(() => _error = 'Số tiền đã thay đổi. Vui lòng kiểm tra lại.');
        return;
      }

      if (renew) {
        final response = await AppServices.payment.renewUtilityDemo(id);
        if (!mounted) return;
        if (response['status'] == 'COMPLETED') {
          setState(() => _receipt = response);
          return;
        }
      }
      final proof = await SmartOtpFlow.authorize(context, id);
      if (proof == null || !mounted) return;
      final receipt = await AppServices.payment.confirmUtilityDemo(id, proof);
      if (!mounted) return;
      if (receipt['status'] != 'COMPLETED') {
        throw StateError('Unexpected demo payment state');
      }
      setState(() => _receipt = receipt);
    } catch (error) {
      _recordError(error);
    } finally {
      _finishRequest();
    }
  }

  String _money(Object? value) => formatWalletAmount((value as num).toInt());

  @override
  Widget build(BuildContext context) {
    final receipt = _receipt;
    final quote = receipt == null
        ? _quote
        : Map<String, dynamic>.from(receipt['quote'] as Map);
    final detail = widget.detail;
    return PopScope(
      canPop: !_busy || _quote == null,
      child: Scaffold(
        appBar: AppBar(
          title: Text(receipt == null ? 'Thanh toán demo' : 'Biên lai demo'),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                receipt == null ? widget.service : 'Thanh toán demo thành công',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              WalletTransactionDetails(
                details: [
                  if (receipt != null) ('Dịch vụ', widget.service),
                  ('Nhà cung cấp', widget.provider),
                  if (detail != null && detail.isNotEmpty)
                    ('Thông tin', detail),
                  if (quote != null) ...[
                    ('Tạm tính', _money(quote['subtotal'])),
                    if (quote['discount'] != 0)
                      ('Giảm giá', _money(quote['discount'])),
                    (
                      receipt == null ? 'Tổng thanh toán' : 'Đã thanh toán',
                      _money(quote['total']),
                    ),
                    if (quote['cashback'] != 0)
                      (
                        receipt == null ? 'Hoàn tiền dự kiến' : 'Đã hoàn tiền',
                        _money(quote['cashback']),
                      ),
                  ],
                  if (receipt != null) ...[
                    ('Mã giao dịch', receipt['reference'].toString()),
                    (
                      'Số dư ví demo sau giao dịch',
                      _money(receipt['balanceAfter']),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Giao dịch sử dụng số dư ví thử nghiệm và không gửi đơn hàng đến nhà cung cấp.',
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              if (_busy)
                const Center(child: CircularProgressIndicator())
              else if (receipt != null)
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Hoàn tất'),
                )
              else if (quote == null)
                FilledButton(
                  onPressed: _loadQuote,
                  child: const Text('Thử lại'),
                )
              else ...[
                FilledButton(
                  onPressed: _pay,
                  child: const Text('Xác nhận thanh toán'),
                ),
                if (_transactionId != null)
                  TextButton(
                    onPressed: () => _pay(renew: true),
                    child: const Text('Làm mới xác nhận Smart OTP'),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
