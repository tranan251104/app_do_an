import 'package:app_do_an/core/vnd_input.dart';
import 'package:app_do_an/navigator/navigator_widget/vnd_field.dart';
import 'package:app_do_an/features/withdrawal/data/withdrawal_selection.dart';
import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/core/util/idempotency_key.dart';
import 'package:app_do_an/navigator/model/bank_catalog.dart';
import 'package:app_do_an/navigator/navigator_screen/tabbar_screen.dart';
import 'package:app_do_an/navigator/navigator_screen/transaction_receipt_screen.dart';
import 'package:app_do_an/navigator/navigator_widget/bank_picker.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_balance_card.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_transaction_review.dart';
import 'package:app_do_an/navigator/navigator_widget/transaction_action_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:app_do_an/features/smart_otp/presentation/smart_otp_flow.dart';

String _money(num amount) =>
    '${NumberFormat.decimalPattern('vi').format(amount)} đ';

class WithdrawalScreen extends StatefulWidget {
  const WithdrawalScreen({super.key, this.manageBanksOnly = false});

  final bool manageBanksOnly;
  @override
  State<WithdrawalScreen> createState() => _WithdrawalScreenState();
}

class _WithdrawalScreenState extends State<WithdrawalScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  List<Map<String, dynamic>> _banks = [];
  String? _selected;
  int _balance = 0;
  bool _balanceLoaded = false;
  String? _walletCode;
  bool _loading = true;
  bool _loadFailed = false;
  bool _busy = false;
  String? _pendingIdempotency;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final values = await Future.wait<dynamic>([
        AppServices.withdrawal.linkedBanks(),
        if (!widget.manageBanksOnly) AppServices.wallet.me(),
      ]);
      if (!mounted) return;
      final accounts = List<Map<String, dynamic>>.from(values[0] as List);
      final wallet = widget.manageBanksOnly
          ? const <String, dynamic>{}
          : Map<String, dynamic>.from(values[1] as Map);
      final code = wallet['walletCode']?.toString();
      final selected = widget.manageBanksOnly
          ? null
          : await WithdrawalSelection.restore(code, [
              for (final account in accounts)
                if (account['id'] != null) account['id'].toString(),
            ], current: code == _walletCode ? _selected : null);
      if (!mounted) return;
      setState(() {
        _loadFailed = false;
        _banks = accounts;
        _balance = (wallet['availableBalance'] as num?)?.toInt() ?? 0;
        _balanceLoaded = wallet['availableBalance'] is num;
        _walletCode = code;
        if (_selected != selected) _pendingIdempotency = null;
        _selected = selected;
      });
    } on ApiException catch (e) {
      _loadFailed = true;
      _snack(e.message);
    } catch (_) {
      _loadFailed = true;
      _snack('Không tải được danh sách tài khoản ngân hàng liên kết.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addBank() async {
    final created = await Navigator.of(context).push<_NewBankInput>(
      MaterialPageRoute(builder: (_) => const _LinkBankScreen()),
    );
    if (created == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final item = await AppServices.withdrawal.linkBank(
        bankBin: created.bank.bin,
        bankName: created.bank.name,
        accountNumber: created.number,
        accountName: created.owner,
      );
      if (!mounted) return;
      _selected = item['id']?.toString();
      _pendingIdempotency = null;
      if (_selected != null) {
        await WithdrawalSelection.remember(_walletCode, _selected!);
        if (!mounted) return;
      }
      await _load();
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => _LinkedBankResultScreen(
            bankName: item['bankName']?.toString() ?? created.bank.name,
            maskedNumber: item['accountNumberMasked']?.toString(),
          ),
        ),
      );
    } on ApiException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unlink(Map<String, dynamic> bank) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Bỏ liên kết?'),
        content: Text(
          'Bỏ ${bank['bankName']} ${bank['accountNumberMasked']} khỏi danh sách?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Bỏ liên kết'),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await AppServices.withdrawal.unlinkBank(bank['id'].toString());
      _pendingIdempotency = null;
      await _load();
    } on ApiException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _withdraw() async {
    if (_busy || _selected == null) return;
    final amount = parseVndInput(_amount.text);
    if (amount == null || amount < 10000 || amount > 50000000) {
      _snack('Số tiền rút phải từ 10.000đ đến 50.000.000đ.');
      return;
    }
    if (amount > _balance) {
      _snack('Số dư ví không đủ.');
      return;
    }
    final bankId = _selected!;
    final bank = _banks.firstWhere((e) => e['id']?.toString() == bankId);
    final note = _note.text;
    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => WalletTransactionReview(
          title: 'Xác nhận rút tiền',
          heading: 'Kiểm tra thông tin rút tiền',
          details: [
            (
              'Tài khoản nhận',
              '${bank['bankName']} • ${bank['accountNumberMasked']}',
            ),
            ('Số tiền rút', formatWalletAmount(amount)),
            if (note.trim().isNotEmpty) ('Ghi chú', note.trim()),
            ('Nguồn tiền', 'Ví AnPay'),
          ],
          notice:
              'Sau khi xác thực Smart OTP, AnPay sẽ trừ số dư ví mô phỏng. Ngân hàng không nhận tiền thật.',
        ),
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _busy = true);
    _pendingIdempotency ??= IdempotencyKey.generate();
    try {
      if (!await SmartOtpFlow.ensureActivated(context) || !mounted) return;
      final result = await AppServices.withdrawal.prepare(
        linkedBankAccountId: bankId,
        amount: amount,
        note: note,
        idempotencyKey: _pendingIdempotency,
      );
      if (!mounted) return;
      _pendingIdempotency = null;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => WithdrawalOtpScreen(prepared: result),
        ),
      );
      if (mounted) await _load();
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Không tạo được yêu cầu rút tiền. Kiểm tra mạng và thử lại.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _fieldDecoration(
    ThemeData theme,
    String label,
    IconData icon,
  ) {
    final colors = theme.colorScheme;
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(14));
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: colors.primary, size: 22),
      filled: true,
      fillColor: colors.surfaceContainerLowest,
      border: border,
      enabledBorder: border.copyWith(
        borderSide: BorderSide(color: colors.outlineVariant),
      ),
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: colors.primary, width: 2),
      ),
    );
  }

  Widget _bankActions(ThemeData theme, bool manageBanks) {
    final style = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      side: BorderSide(color: theme.colorScheme.primary.withValues(alpha: .35)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: theme.textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    );
    final add = OutlinedButton.icon(
      style: style,
      onPressed: _busy ? null : _addBank,
      icon: const Icon(Icons.add, size: 19),
      label: const Text('Thêm ngân hàng', textAlign: TextAlign.center),
    );
    if (manageBanks) return SizedBox(width: double.infinity, child: add);
    final manage = OutlinedButton.icon(
      style: style,
      onPressed: _busy ? null : _openLinkedBanks,
      icon: const Icon(Icons.account_balance_outlined, size: 19),
      label: const Text('Quản lý ngân hàng', textAlign: TextAlign.center),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <
            350 * MediaQuery.textScalerOf(context).scale(14) / 14) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [add, const SizedBox(height: 8), manage],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: add),
              const SizedBox(width: 10),
              Expanded(child: manage),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final manageBanks = widget.manageBanksOnly;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          manageBanks ? 'Tài khoản ngân hàng' : 'Rút tiền về ngân hàng',
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadFailed
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Chưa tải được thông tin tài khoản.'),
                  OutlinedButton(
                    onPressed: _load,
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  if (manageBanks) ...[
                    Text(
                      'Ngân hàng liên kết',
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Quản lý các tài khoản dùng để rút tiền mô phỏng.',
                    ),
                  ] else
                    WalletBalanceCard(
                      balance: _balanceLoaded ? _balance : null,
                      walletCode: _walletCode,
                    ),
                  const SizedBox(height: 12),
                  Card(
                    margin: EdgeInsets.zero,
                    elevation: 0,
                    color: theme.colorScheme.surfaceContainerLowest,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            manageBanks
                                ? 'Tài khoản đã liên kết'
                                : 'Tài khoản nhận',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (_banks.isEmpty)
                            const Text(
                              'Chưa có tài khoản liên kết. Hãy thêm ngân hàng trước khi rút tiền.',
                            ),
                          for (final bank in _banks)
                            if (manageBanks)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(
                                  Icons.account_balance_outlined,
                                ),
                                title: Text(
                                  bank['bankName']?.toString() ?? 'Ngân hàng',
                                ),
                                subtitle: Text(
                                  bank['accountNumberMasked']?.toString() ?? '',
                                ),
                                trailing: IconButton(
                                  tooltip: 'Bỏ liên kết',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: _busy ? null : () => _unlink(bank),
                                ),
                              )
                            else
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: _recipientLogo(bank),
                                enabled: !_busy,
                                selected: _selected == bank['id'].toString(),
                                trailing:
                                    _banks.length > 1 &&
                                        _selected == bank['id'].toString()
                                    ? const Icon(Icons.check_rounded)
                                    : null,
                                onTap: _busy
                                    ? null
                                    : () async {
                                        final id = bank['id'].toString();
                                        setState(() {
                                          _selected = id;
                                          _pendingIdempotency = null;
                                        });
                                        await WithdrawalSelection.remember(
                                          _walletCode,
                                          id,
                                        );
                                      },
                                title: Text(
                                  '${bank['bankName']} • ${bank['accountNumberMasked']}',
                                ),
                                subtitle: Text(
                                  bank['accountName']?.toString() ?? '',
                                ),
                              ),
                          const SizedBox(height: 14),
                          _bankActions(theme, manageBanks),
                        ],
                      ),
                    ),
                  ),
                  if (!manageBanks) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _amount,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: const [VndInputFormatter()],
                      style: vndFieldStyle,
                      decoration: vndDecoration(
                        context,
                        'Số tiền rút',
                        hint: '300.000',
                      ),
                      onChanged: (_) => _pendingIdempotency = null,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _note,
                      maxLength: 300,
                      minLines: 1,
                      maxLines: 3,
                      decoration: _fieldDecoration(
                        theme,
                        'Ghi chú (tùy chọn)',
                        Icons.edit_note_outlined,
                      ),
                      onChanged: (_) => _pendingIdempotency = null,
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'ĐỒ ÁN MÔ PHỎNG: tài khoản ngân hàng chỉ được bạn tự khai báo, '
                        'chưa xác minh chính chủ với ngân hàng. Khi OTP đúng, hệ thống '
                        'chỉ trừ tiền ảo trong ví AnPay, KHÔNG ghi Có vào ngân hàng thật.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.deepPurple,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _selected == null || _busy ? null : _withdraw,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52),
                      ),
                      child: _busy
                          ? const CircularProgressIndicator()
                          : const Text('Rút tiền'),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Future<void> _openLinkedBanks() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => const WithdrawalScreen(manageBanksOnly: true),
      ),
    );
    if (mounted) await _load();
  }

  Widget _recipientLogo(Map<String, dynamic> account) {
    final bank =
        bankByBin(account['bankBin']?.toString()) ??
        bankByName(account['bankName']?.toString());
    return bank == null
        ? const SizedBox.square(
            dimension: 44,
            child: Icon(Icons.account_balance_outlined),
          )
        : BankLogo(bank: bank, size: 44);
  }
}

class _LinkedBankResultScreen extends StatelessWidget {
  const _LinkedBankResultScreen({required this.bankName, this.maskedNumber});

  final String bankName;
  final String? maskedNumber;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Liên kết thành công'),
        centerTitle: true,
      ),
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
              'Đã liên kết ngân hàng',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 20),
            WalletTransactionDetails(
              details: [
                ('Ngân hàng', bankName),
                if (maskedNumber case final number?) ('Số tài khoản', number),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Hoàn tất'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewBankInput {
  final BankOption bank;
  final String number;
  final String owner;
  const _NewBankInput(this.bank, this.number, this.owner);
}

class _LinkBankScreen extends StatefulWidget {
  const _LinkBankScreen();
  @override
  State<_LinkBankScreen> createState() => _LinkBankScreenState();
}

class _LinkBankScreenState extends State<_LinkBankScreen> {
  final _form = GlobalKey<FormState>();
  final _number = TextEditingController();
  final _owner = TextEditingController();
  BankOption _selectedBank = bankCatalog.first;
  bool _confirmOwn = false;

  @override
  void dispose() {
    _number.dispose();
    _owner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Liên kết ngân hàng'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Thông tin ngân hàng',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () async {
                  final bank = await showBankPicker(
                    context,
                    title: 'Chọn ngân hàng liên kết',
                  );
                  if (mounted && bank != null) {
                    setState(() => _selectedBank = bank);
                  }
                },
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Ngân hàng',
                    filled: true,
                    fillColor: Colors.white,
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(8),
                      child: BankLogo(bank: _selectedBank, size: 36),
                    ),
                    suffixIcon: const Icon(Icons.keyboard_arrow_down),
                  ),
                  child: Text(
                    _selectedBank.name,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _number,
                decoration: const InputDecoration(
                  labelText: 'Số tài khoản ngân hàng',
                  filled: true,
                  fillColor: Colors.white,
                  prefixIcon: Icon(Icons.credit_card_outlined),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(20),
                ],
                validator: (v) =>
                    RegExp(r'^\d{6,20}$').hasMatch(v?.trim() ?? '')
                    ? null
                    : 'Nhập 6–20 chữ số',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _owner,
                maxLength: 160,
                decoration: const InputDecoration(
                  labelText: 'Tên chủ tài khoản',
                  filled: true,
                  fillColor: Colors.white,
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) => (v?.trim().isNotEmpty ?? false)
                    ? null
                    : 'Nhập tên chủ tài khoản',
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _confirmOwn,
                onChanged: (v) => setState(() => _confirmOwn = v == true),
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'Tôi xác nhận đây là tài khoản của tôi (chế độ demo).',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              const Text(
                'AnPay không xác minh thông tin với ngân hàng thật.',
                style: TextStyle(fontSize: 12, color: Colors.deepPurple),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: !_confirmOwn
                    ? null
                    : () {
                        if (!(_form.currentState?.validate() ?? false)) return;
                        Navigator.pop(
                          context,
                          _NewBankInput(
                            _selectedBank,
                            _number.text.trim(),
                            _owner.text.trim(),
                          ),
                        );
                      },
                child: const Text('Xác nhận liên kết'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WithdrawalOtpScreen extends StatefulWidget {
  final Map<String, dynamic> prepared;
  const WithdrawalOtpScreen({super.key, required this.prepared});
  @override
  State<WithdrawalOtpScreen> createState() => _WithdrawalOtpScreenState();
}

class _WithdrawalOtpScreenState extends State<WithdrawalOtpScreen> {
  bool _busy = false;
  Map<String, dynamic> get _data => widget.prepared;

  String get _txId => _data['transactionId'].toString();

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  void _finish(Map<String, dynamic> result) {
    if (result['status'] == 'COMPLETED') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => _WithdrawalResultScreen(data: result),
        ),
      );
    } else if (result['status'] == 'FAILED') {
      _message('Rút tiền mô phỏng thất bại; ví AnPay không bị trừ.');
    } else {
      _message('Trạng thái giao dịch: ${result['status']}');
    }
  }

  Future<void> _confirm() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final proof = await SmartOtpFlow.authorize(context, _txId);
      if (!mounted || proof == null) return;
      final result = await AppServices.withdrawal.confirm(_txId, proof);
      if (mounted) _finish(result);
    } on ApiException catch (e) {
      _message(e.message);
    } catch (_) {
      _message('Chưa xác định được kết quả. Hãy kiểm tra lịch sử giao dịch.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    if (_busy) return;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hủy yêu cầu rút tiền?'),
        content: const Text(
          'Yêu cầu chưa được xác nhận OTP, nên ví vẫn chưa bị trừ.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hủy yêu cầu'),
          ),
        ],
      ),
    );
    if (!mounted || accepted != true) return;
    setState(() => _busy = true);
    try {
      final result = await AppServices.withdrawal.cancel(_txId);
      if (!mounted) return;
      if (result['status'] == 'CANCELLED') {
        Navigator.pop(context);
      } else {
        _message('Trạng thái giao dịch: ${result['status']}');
      }
    } on ApiException catch (e) {
      _message(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Xác thực rút tiền'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Xác thực bằng Smart OTP', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          const Text(
            'Nhập PIN Smart OTP để xác thực yêu cầu rút tiền mô phỏng.',
          ),
          const SizedBox(height: 14),
          WalletTransactionDetails(
            details: [
              (
                'Số tiền rút',
                formatWalletAmount((_data['amount'] as num?) ?? 0),
              ),
              if (_data['bankName'] case final String bank) ('Ngân hàng', bank),
              if (_data['accountNumberMasked'] case final String number)
                ('Tài khoản nhận', number),
            ],
          ),
          const SizedBox(height: 24),
          TransactionActionRow(
            secondaryLabel: 'Hủy yêu cầu',
            onSecondary: _busy ? null : _cancel,
            onPrimary: _busy ? null : _confirm,
            primary: _busy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Xác thực rút tiền', textAlign: TextAlign.center),
          ),
          const SizedBox(height: 16),
          const Text(
            'Giao dịch chỉ trừ số dư ví mô phỏng. Ngân hàng không nhận tiền thật.',
            style: TextStyle(fontSize: 12, color: Colors.deepPurple),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _WithdrawalResultScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  const _WithdrawalResultScreen({required this.data});

  @override
  Widget build(BuildContext context) {
    final id = data['transactionId']?.toString();
    void goHome() {
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const TabbarScreen()),
        (_) => false,
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Kết quả rút tiền')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.check_circle, size: 82, color: Colors.green),
            const SizedBox(height: 12),
            const Text(
              'Rút tiền mô phỏng thành công',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              _money((data['amount'] as num?) ?? 0),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 27, color: Colors.deepPurple),
            ),
            const SizedBox(height: 20),
            WalletTransactionDetails(
              details: [
                ('Ngân hàng nhận', '${data['bankName']}'),
                (
                  'Tài khoản',
                  '${data['accountName']} • ${data['accountNumberMasked']}',
                ),
                ('Mã giao dịch', '${data['reference']}'),
                if (data['providerReference'] != null)
                  ('Mã mô phỏng', '${data['providerReference']}'),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Không có tiền thật nào được chuyển tới ngân hàng.',
              style: TextStyle(color: Colors.deepPurple),
            ),
            const SizedBox(height: 24),
            if (id != null && id.isNotEmpty)
              TransactionActionRow(
                secondaryLabel: 'Xem biên lai',
                secondaryIcon: Icons.receipt_long,
                onSecondary: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TransactionReceiptScreen(
                      transactionId: id,
                      data: {
                        'status': 'COMPLETED',
                        'type': 'WITHDRAWAL',
                        'direction': 'OUT',
                        'amount': data['amount'],
                        'counterpartyName': data['accountName'],
                        'bankName': data['bankName'],
                        'simulated': true,
                        'providerReference': data['providerReference'],
                      },
                    ),
                  ),
                ),
                onPrimary: goHome,
                primary: const Text(
                  'Về trang chủ',
                  textAlign: TextAlign.center,
                ),
              )
            else
              FilledButton(
                onPressed: goHome,
                child: const Text('Về trang chủ'),
              ),
          ],
        ),
      ),
    );
  }
}
