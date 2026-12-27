import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/navigator/fourth_screen/transfer_money_form_screen.dart';
import 'package:app_do_an/navigator/model/payment_account.dart';
import 'package:app_do_an/navigator/third_screen/bank_account_screen.dart';
import 'package:app_do_an/navigator/qr/qr_scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:app_do_an/features/lucky_money/presentation/lucky_money_screen.dart';
import 'package:app_do_an/navigator/secondary_screen/withdrawal_screen.dart';

class TransferMoneyScreen extends StatefulWidget {
  const TransferMoneyScreen({super.key});

  @override
  State<TransferMoneyScreen> createState() => _TransferMoneyScreenState();
}

class _TransferMoneyScreenState extends State<TransferMoneyScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  List<PaymentAccount>? _recentRecipients;
  bool _recentFailed = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadRecentRecipients();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadRecentRecipients() async {
    try {
      final result = await AppServices.transaction.list(
        type: 'INTERNAL_TRANSFER',
        direction: 'OUT',
        status: 'COMPLETED',
      );
      if (!mounted) return;
      final recipients = <String, PaymentAccount>{};
      for (final transaction in result.items) {
        final code = transaction['counterpartyAccount']
            ?.toString()
            .trim()
            .toUpperCase();
        if (code == null || !RegExp(r'^ANP[0-9]{9}$').hasMatch(code)) continue;
        recipients.putIfAbsent(
          code,
          () => PaymentAccount(
            accountNumber: code,
            name:
                transaction['counterpartyName']?.toString() ??
                'Người nhận AnPay',
            provider: 'ANPAY Internal',
          ),
        );
      }
      setState(() {
        _recentRecipients = recipients.values.take(5).toList();
        _recentFailed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _recentFailed = true);
    }
  }

  Future<void> _openAnPayTransfer({bool dialog = false}) async {
    AppLogger.action('TRANSFER: open AnPay transfer flow');

    final route = dialog
        ? showModalBottomSheet<PaymentAccount>(
            isScrollControlled: true,
            useSafeArea: true,
            showDragHandle: true,
            backgroundColor: Theme.of(context).colorScheme.surface,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            context: context,
            builder: (_) => const _AnPayRecipientPicker(dialog: true),
          )
        : Navigator.of(context).push<PaymentAccount>(
            MaterialPageRoute(
              builder: (_) => _AnPayRecipientPicker(
                recentRecipients: _recentRecipients ?? const [],
              ),
            ),
          );

    final recipientInput = await route;
    if (!mounted || recipientInput == null) {
      AppLogger.warning('TRANSFER_UI', 'AnPay transfer dialog cancelled');
      return;
    }

    // Let Sheet/TextField finish deactivation before pushing a new route.
    // Pushing immediately while the dialog's inherited dependencies are still
    // being removed can trigger "_dependents.isEmpty" / wrong build scope.
    await WidgetsBinding.instance.endOfFrame;

    if (!mounted) return;

    AppLogger.action('TRANSFER: recipient entered', {
      'recipient': AppLogger.mask(recipientInput.accountNumber),
    });

    await _openAccount(recipientInput);
  }

  Future<void> _openAccount(PaymentAccount account) async {
    await _open(TransferMoneyFormScreen(account: account));
    if (mounted) await _loadRecentRecipients();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Chuyển tiền'), centerTitle: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Chọn nơi bạn muốn chuyển tiền đến.',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _actionButton(
                  context,
                  Icons.account_balance_wallet_outlined,
                  'Ví AnPay',
                  _openAnPayTransfer,
                ),
                const SizedBox(width: 10),
                _actionButton(
                  context,
                  Icons.qr_code_scanner,
                  'Quét QR',
                  () => _open(const QRScanScreen(isTab: false)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _actionButton(
                  context,
                  Icons.account_balance_outlined,
                  'Ngân hàng',
                  () => _open(const BankAccountScreen()),
                ),
                const SizedBox(width: 10),
                _actionButton(
                  context,
                  Icons.card_giftcard,
                  'Lì xì',
                  () => _open(const LuckyMoneyScreen()),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => _open(const WithdrawalScreen()),
              icon: const Icon(Icons.south_outlined),
              label: const Text('Rút tiền về ngân hàng'),
            ),
            const SizedBox(height: 10),
            Card(
              margin: EdgeInsets.zero,
              elevation: 0,
              color: colors.surfaceContainerLowest,
              child: Column(
                children: [
                  TabBar(
                    controller: _tabController,
                    tabs: const [
                      Tab(text: 'Người nhận gần đây'),
                      Tab(text: 'Mục yêu thích'),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: AnimatedBuilder(
                      animation: _tabController,
                      builder: (context, child) => _tabController.index == 0
                          ? _recentRecipientList()
                          : _emptyState(
                              'Chưa có mục yêu thích',
                              'Xem danh sách người thụ hưởng trong mục Ngân hàng.',
                            ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _openAnPayTransfer(dialog: true),
                    icon: const Icon(Icons.add),
                    label: const Text('Nhập mã ví AnPay'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recentRecipientList() {
    final recipients = _recentRecipients;
    if (_recentFailed) {
      return TextButton(
        onPressed: _loadRecentRecipients,
        child: const Text('Không tải được người nhận gần đây. Thử lại'),
      );
    }
    if (recipients == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (recipients.isEmpty) {
      return _emptyState(
        'Chưa có người nhận gần đây',
        'Nhập mã ví AnPay để chuyển tiền.',
      );
    }
    return Column(
      children: [
        for (final account in recipients)
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(account.name),
            subtitle: Text(account.accountNumber),
            titleAlignment: ListTileTitleAlignment.center,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openAccount(account),
          ),
      ],
    );
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Widget _actionButton(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: () {
          AppLogger.action('TRANSFER menu pressed', {'label': label});
          onTap();
        },
        icon: Icon(icon, size: 22),
        label: Text(label, textAlign: TextAlign.center),
        style: OutlinedButton.styleFrom(
          backgroundColor: colors.surfaceContainerLowest,
          side: BorderSide(color: colors.outlineVariant),
          minimumSize: const Size(0, 60),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  Widget _emptyState(String title, String subtitle) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.receipt_long, size: 60, color: Colors.grey),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnPayRecipientPicker extends StatefulWidget {
  const _AnPayRecipientPicker({
    this.dialog = false,
    this.recentRecipients = const [],
  });

  final bool dialog;
  final List<PaymentAccount> recentRecipients;

  @override
  State<_AnPayRecipientPicker> createState() => _AnPayRecipientPickerState();
}

class _AnPayRecipientPickerState extends State<_AnPayRecipientPicker> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String? _validationError;

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim().toUpperCase();
    final match = RegExp(r'^(?:ANP)?([0-9]{9})$').firstMatch(value);
    if (match == null) {
      setState(() => _validationError = 'Mã ví gồm ANP và 9 chữ số.');
      _focusNode.requestFocus();
      return;
    }

    // Remove focus first so the editable text/keyboard can cleanly detach
    // before the dialog route is popped.
    _focusNode.unfocus();
    Navigator.of(context).pop(
      PaymentAccount(
        accountNumber: 'ANP${match.group(1)}',
        name: 'Người nhận AnPay',
        provider: 'ANPAY Internal',
      ),
    );
  }

  void _cancel() {
    _focusNode.unfocus();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final input = TextField(
      controller: _controller,
      focusNode: _focusNode,
      autofocus: widget.dialog,
      autocorrect: false,
      enableSuggestions: false,
      textCapitalization: TextCapitalization.characters,
      textInputAction: TextInputAction.done,
      onTapOutside: (_) => _focusNode.unfocus(),
      decoration: InputDecoration(
        hintText: 'ANP123456789',
        prefixIcon: Icon(
          Icons.account_balance_wallet_outlined,
          color: colors.primary,
        ),
        errorText: _validationError,
        filled: true,
        fillColor: colors.surfaceContainerLowest,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onChanged: (_) {
        if (_validationError != null) setState(() => _validationError = null);
      },
      onSubmitted: (_) => _submit(),
    );
    final label = Text('Mã ví người nhận', style: theme.textTheme.titleSmall);
    final hint = Text(
      'Nhập mã ví đầy đủ hoặc 9 số sau ANP.',
      style: theme.textTheme.bodySmall?.copyWith(
        color: colors.onSurfaceVariant,
      ),
    );
    final continueButton = FilledButton(
      onPressed: _submit,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: const Text('Tiếp tục'),
    );

    if (widget.dialog) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Chuyển đến ví AnPay',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Đóng',
                      onPressed: _cancel,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                label,
                const SizedBox(height: 8),
                input,
                const SizedBox(height: 8),
                hint,
                const SizedBox(height: 20),
                continueButton,
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chuyển đến ví AnPay'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            label,
            const SizedBox(height: 12),
            input,
            const SizedBox(height: 8),
            hint,
            const SizedBox(height: 16),
            continueButton,
            const SizedBox(height: 24),
            Text('Gần đây', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (widget.recentRecipients.isEmpty)
              const Text('Chưa có người nhận gần đây.')
            else
              Card(
                margin: EdgeInsets.zero,
                elevation: 0,
                color: colors.surfaceContainerLowest,
                child: Column(
                  children: [
                    for (final account in widget.recentRecipients)
                      ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.person_outline),
                        ),
                        title: Text(account.name),
                        subtitle: Text(account.accountNumber),
                        titleAlignment: ListTileTitleAlignment.center,
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).pop(account),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
