import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/navigator/fourth_screen/result_screen.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_balance_card.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_transaction_review.dart';
import 'package:app_do_an/navigator/navigator_widget/transaction_action_row.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:app_do_an/features/smart_otp/presentation/smart_otp_flow.dart';

class OtpConfirmScreen extends StatefulWidget {
  final String transferId;
  final String reference;
  final String receiverName;
  final String receiverWalletCode;
  final int amount;
  final DateTime? expiresAt;
  final bool external;
  final String? bankName;
  final String? otpChannel;

  const OtpConfirmScreen({
    super.key,
    required this.transferId,
    required this.reference,
    required this.receiverName,
    required this.receiverWalletCode,
    required this.amount,
    this.expiresAt,
    this.external = false,
    this.bankName,
    this.otpChannel,
  });

  @override
  State<OtpConfirmScreen> createState() => _OtpConfirmScreenState();
}

class _OtpConfirmScreenState extends State<OtpConfirmScreen> {
  bool _loading = false;
  bool _resending = false;

  String get _otpInstruction =>
      'Bấm Xác thực, nhập PIN Smart OTP trên thiết bị để ký giao dịch. '
      'PIN không được gửi tới Backend.';

  Future<void> _verifyOtp() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final proof = await SmartOtpFlow.authorize(context, widget.transferId);
      if (!mounted || proof == null) return;
      final result = widget.external
          ? await AppServices.transfer.confirmExternal(widget.transferId, proof)
          : await AppServices.transfer.confirm(widget.transferId, proof);
      final status = result['status']?.toString() ?? '';
      if (status != 'COMPLETED') {
        _show('Giao dịch chưa hoàn tất: $status');
        return;
      }
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => TransactionResultScreen(
            transactionId: widget.transferId,
            bankName: widget.external
                ? (result['bankName']?.toString() ??
                      widget.bankName ??
                      'Ngân hàng')
                : 'ANPAY',
            accountName: widget.external
                ? (result['accountName']?.toString() ?? widget.receiverName)
                : (result['receiverDisplayName']?.toString() ??
                      widget.receiverName),
            amount: (result['amount'] as num?)?.toInt() ?? widget.amount,
            time: DateFormat('HH:mm dd/MM/yyyy').format(DateTime.now()),
            isSimulation: widget.external,
            providerReference: result['providerReference']?.toString(),
          ),
        ),
      );
    } on ApiException catch (e) {
      _show(e.message);
    } catch (_) {
      _show(
        'Không xác nhận được giao dịch. Hãy kiểm tra trạng thái trước khi thử lại.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resendOtp() async {
    if (_resending) return;
    setState(() => _resending = true);
    try {
      if (widget.external) {
        await AppServices.transfer.resendExternalOtp(widget.transferId);
      } else {
        await AppServices.transfer.resendOtp(widget.transferId);
      }
      _show('Đã tạo lại yêu cầu xác thực Smart OTP.');
    } on ApiException catch (e) {
      _show(e.message);
    } finally {
      if (mounted) setState(() => _resending = false);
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
    final expiresAt = widget.expiresAt?.toLocal();
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          widget.external ? 'Xác thực chuyển khoản' : 'Xác thực giao dịch',
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Xác thực bằng Smart OTP',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(_otpInstruction),
            const SizedBox(height: 16),
            WalletTransactionDetails(
              details: [
                ('Người nhận', widget.receiverName),
                ('Tài khoản nhận', widget.receiverWalletCode),
                if (widget.external && widget.bankName != null)
                  ('Ngân hàng', widget.bankName!),
                ('Số tiền', formatWalletAmount(widget.amount)),
                if (widget.reference.isNotEmpty)
                  ('Mã giao dịch', widget.reference),
              ],
            ),
            if (widget.external) ...[
              const SizedBox(height: 12),
              const Text(
                'Đây là giao dịch mô phỏng. Ngân hàng không nhận tiền thật.',
              ),
            ],
            if (expiresAt != null) ...[
              const SizedBox(height: 12),
              Text(
                'Yêu cầu xác thực hết hạn lúc ${DateFormat('HH:mm:ss').format(expiresAt)}',
              ),
            ],
            const SizedBox(height: 24),
            TransactionActionRow(
              secondaryLabel: _resending ? 'Đang làm mới…' : 'Làm mới xác thực',
              onSecondary: _resending || _loading ? null : _resendOtp,
              onPrimary: _resending || _loading ? null : _verifyOtp,
              primary: _loading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      'Xác thực giao dịch',
                      textAlign: TextAlign.center,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
