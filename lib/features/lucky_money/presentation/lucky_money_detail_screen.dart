import 'package:app_do_an/navigator/navigator_widget/transaction_action_row.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../navigator/navigator_widget/wallet_transaction_review.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_services.dart';
import '../../../core/network/api_exception.dart';
import '../data/lucky_money_repository.dart';
import 'lucky_money_widgets.dart';
import '../../smart_otp/presentation/smart_otp_flow.dart';

class LuckyMoneyDetailScreen extends StatefulWidget {
  final String envelopeId;
  final LuckyMoneyRepository? repository;
  const LuckyMoneyDetailScreen({
    super.key,
    required this.envelopeId,
    this.repository,
  });

  @override
  State<LuckyMoneyDetailScreen> createState() => _LuckyMoneyDetailScreenState();
}

class _LuckyMoneyDetailScreenState extends State<LuckyMoneyDetailScreen> {
  LuckyMoneyRepository get _repo => widget.repository ?? AppServices.luckyMoney;
  LuckyEnvelope? _envelope;
  String? _error;
  bool _loading = true, _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final value = await _repo.get(widget.envelopeId);
      if (mounted) setState(() => _envelope = value);
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _message(Object error) => error is ApiException
      ? error.message
      : 'Không thể kết nối dịch vụ lì xì. Vui lòng thử lại.';

  Future<LuckyEnvelope?> _confirmWithSmartOtp() async {
    final proof = await SmartOtpFlow.authorize(context, widget.envelopeId);
    if (!mounted || proof == null) return null;
    return _repo.confirm(widget.envelopeId, proof);
  }

  Future<void> _act(String action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final value = switch (action) {
        'confirm' => await _confirmWithSmartOtp(),
        'resend' => await _repo.resend(widget.envelopeId),
        _ => await _repo.open(widget.envelopeId),
      };
      if (mounted && value != null) setState(() => _envelope = value);
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
      try {
        final state = await _repo.get(widget.envelopeId);
        if (mounted) setState(() => _envelope = state);
      } catch (_) {
        /* preserve original error */
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _backToList() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      context.go('/lucky-money');
    }
  }

  Future<void> _share(String message, BuildContext buttonContext) async {
    final box = buttonContext.findRenderObject();
    try {
      await Share.share(
        message,
        sharePositionOrigin: box is RenderBox
            ? box.localToGlobal(Offset.zero) & box.size
            : null,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không mở được bảng chia sẻ.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = _envelope;
    final theme = Theme.of(context);
    final expired = e?.status == 'EXPIRED';
    final received = e != null && !e.isSender && e.status == 'COMPLETED';
    final needsAuth = e != null && e.isSender && e.status == 'AUTH_REQUIRED';
    final title = expired
        ? 'Phong bao hết hạn'
        : needsAuth
        ? 'Xác thực giao dịch'
        : received
        ? 'Lì xì đã nhận'
        : e?.canOpen == true
        ? 'Phong bao của bạn'
        : 'Chi tiết phong bao';
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: _backToList),
        centerTitle: true,
        title: Text(title),
        actions: [
          IconButton(
            onPressed: _busy || _loading ? null : _load,
            tooltip: 'Cập nhật trạng thái',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _busy ? () async {} : _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  if (_error case final error?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        error,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  if (e == null)
                    FilledButton(onPressed: _load, child: const Text('Thử lại'))
                  else ...[
                    if (!needsAuth) ...[
                      EnvelopeCard(template: e.template, greeting: e.greeting),
                      const SizedBox(height: 16),
                    ],
                    Text(
                      expired
                          ? 'Phong bao này đã hết hạn.'
                          : needsAuth
                          ? 'Xác thực gửi lì xì'
                          : received
                          ? 'Bạn nhận được một món quà may mắn!'
                          : e.canOpen
                          ? 'Một điều may mắn đang chờ bạn.'
                          : e.isSender && e.status == 'WAITING_OPEN'
                          ? 'Đã gửi đến ${e.receiverName}'
                          : e.statusLabel,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    WalletTransactionDetails(
                      details: [
                        (
                          e.isSender ? 'Người nhận' : 'Người gửi',
                          e.isSender
                              ? '${e.receiverName} • ${e.receiverWalletCode}'
                              : '${e.senderName} • ${e.senderWalletCode}',
                        ),
                        ('Trạng thái', e.statusLabel),
                        if (e.amount case final amount?)
                          (
                            expired ? 'Số tiền hoàn lại' : 'Số tiền',
                            luckyAmount(amount),
                          ),
                        if (e.expiresAt case final date?)
                          if (expired || e.status == 'WAITING_OPEN')
                            (
                              expired ? 'Hết hạn lúc' : 'Hạn mở phong bao',
                              luckyDate(date),
                            ),
                        if (e.openedAt case final date?)
                          ('Thời gian nhận', luckyDate(date)),
                        if (e.isSender && e.createdAt != null)
                          ('Thời gian tạo', luckyDate(e.createdAt!)),
                        ('Mã phong bao', e.reference),
                      ],
                    ),
                    if (needsAuth) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Dùng PIN Smart OTP trên thiết bị để xác thực. Không chia sẻ mã xác thực với bất kỳ ai.',
                      ),
                      if (e.otpExpiresAt case final date?)
                        Text('Xác thực hết hạn: ${luckyDate(date)}'),
                      const SizedBox(height: 16),
                      TransactionActionRow(
                        secondaryLabel: 'Làm mới xác thực',
                        onSecondary: _busy ? null : () => _act('resend'),
                        onPrimary: _busy ? null : () => _act('confirm'),
                        primary: Text(
                          _busy ? 'Đang xác nhận…' : 'Gửi lì xì',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                    if (e.canOpen) ...[
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _busy ? null : () => _act('open'),
                        child: Text(_busy ? 'Đang mở…' : 'Mở phong bao'),
                      ),
                    ],
                    if (expired) ...[
                      const SizedBox(height: 16),
                      const Text('Số tiền đã được hoàn lại vào ví người gửi.'),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _backToList,
                        child: const Text('Về danh sách lì xì'),
                      ),
                    ],
                    if ((e.isSender &&
                            ['WAITING_OPEN', 'COMPLETED'].contains(e.status)) ||
                        received) ...[
                      const SizedBox(height: 16),
                      Builder(
                        builder: (context) => OutlinedButton.icon(
                          onPressed: _busy
                              ? null
                              : () => _share(
                                  received
                                      ? 'Cảm ơn ${e.senderName} đã gửi lì xì cho mình!'
                                      : e.greeting,
                                  context,
                                ),
                          icon: const Icon(Icons.share_outlined),
                          label: Text(
                            received ? 'Gửi lời cảm ơn' : 'Chia sẻ lời chúc',
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
    );
  }
}
