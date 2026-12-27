import 'package:app_do_an/core/vnd_input.dart';
import 'package:app_do_an/navigator/navigator_widget/vnd_field.dart';
import 'package:app_do_an/features/payment/presentation/demo_utility_checkout_screen.dart';

import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/navigator/navigator_widget/provider_logo.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class TollServiceScreen extends StatefulWidget {
  const TollServiceScreen({super.key});

  @override
  State<TollServiceScreen> createState() => _TollServiceScreenState();
}

class _TollServiceScreenState extends State<TollServiceScreen> {
  String? _provider;
  String? _accountCode;
  String? _vehiclePlate;
  int _demoBalance = 0;
  final List<_EtcDemoTransaction> _topupHistory = [];

  bool get _hasLinkedAccount =>
      _provider != null && _accountCode != null && _vehiclePlate != null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Thu phí không dừng')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          _buildHeroCard(),
          const SizedBox(height: 18),
          const Text(
            'Dịch vụ chính',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _PrimaryActionCard(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Nạp tiền ETC',
                  subtitle: 'Nạp vào tài khoản thu phí',
                  onTap: _openTopup,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PrimaryActionCard(
                  icon: Icons.manage_accounts_outlined,
                  title: 'Quản lý',
                  subtitle: 'Liên kết và quản lý tài khoản',
                  onTap: _openAccountManager,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Tiện ích ETC',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.directions_car_outlined,
            title: 'Phương tiện',
            subtitle: _hasLinkedAccount
                ? 'Quản lý biển số $_vehiclePlate'
                : 'Quản lý phương tiện sử dụng ETC',
            onTap: _showVehicles,
          ),
          _UtilityTile(
            icon: Icons.route_outlined,
            title: 'Lịch sử qua trạm',
            subtitle: 'Tra cứu các lượt xe qua trạm thu phí',
            onTap: _showTollHistory,
          ),
          _UtilityTile(
            icon: Icons.receipt_long_outlined,
            title: 'Lịch sử nạp tiền',
            subtitle: _topupHistory.isEmpty
                ? 'Tra cứu các lần nạp tiền cho tài khoản ETC'
                : '${_topupHistory.length} giao dịch demo trong phiên này',
            onTap: _showTopupHistory,
          ),
          _UtilityTile(
            icon: Icons.support_agent_outlined,
            title: 'Hỗ trợ ETC',
            subtitle: 'Thông tin hỗ trợ và giải đáp dịch vụ',
            onTap: _showSupport,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.amber.shade200),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Nạp ETC sử dụng số dư ví thử nghiệm và Smart OTP. Không chuyển tiền đến VETC hoặc ePass.',
                    style: TextStyle(fontSize: 13, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard() {
    final money = NumberFormat.decimalPattern('vi');
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white24,
                child: Icon(Icons.toll, color: Colors.white, size: 28),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tài khoản ETC',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Quản lý và nạp tiền ngay trên AnPay',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_hasLinkedAccount) ...[
            Text(
              '$_provider • $_vehiclePlate',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Mã tài khoản: $_accountCode',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 14),
            const Text(
              'Số dư ETC demo',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 2),
            Text(
              '${money.format(_demoBalance)}đ',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ] else ...[
            const Text(
              'Chưa liên kết tài khoản ETC',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Liên kết VETC hoặc ePass để quản lý thuận tiện hơn.',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openTopup() async {
    AppLogger.action('ETC demo topup opened', {
      'linkedAccount': _hasLinkedAccount,
      'provider': _provider,
    });

    final transaction = await Navigator.push<_EtcDemoTransaction>(
      context,
      MaterialPageRoute(
        builder: (_) => _EtcTopupFlowScreen(
          initialProvider: _provider,
          initialAccountCode: _accountCode,
          initialVehiclePlate: _vehiclePlate,
        ),
      ),
    );

    if (!mounted || transaction == null) return;

    setState(() {
      _provider = transaction.provider;
      _accountCode = transaction.accountCode;
      _vehiclePlate = transaction.vehiclePlate;
      _demoBalance += transaction.amount;
      _topupHistory.insert(0, transaction);
    });

    AppLogger.success('ETC_UI', 'Demo ETC topup completed', {
      'provider': transaction.provider,
      'amount': transaction.amount,
      'transactionId': transaction.transactionId,
    });
  }

  Future<void> _openAccountManager() async {
    final result = await showModalBottomSheet<_EtcAccountResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _EtcAccountManagerSheet(
        initialProvider: _provider,
        initialAccountCode: _accountCode,
        initialVehiclePlate: _vehiclePlate,
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      _provider = result.provider;
      _accountCode = result.accountCode;
      _vehiclePlate = result.vehiclePlate;
    });

    AppLogger.success('ETC_UI', 'Demo ETC account linked', {
      'provider': result.provider,
      'vehiclePlate': result.vehiclePlate,
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã lưu liên kết ETC trong phiên demo này.'),
      ),
    );
  }

  void _showVehicles() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Phương tiện ETC',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              if (_hasLinkedAccount)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.primaryContainer,
                        child: Icon(
                          Icons.directions_car,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _vehiclePlate!,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text('$_provider • Tài khoản $_accountCode'),
                          ],
                        ),
                      ),
                      const Chip(label: Text('Đã liên kết')),
                    ],
                  ),
                )
              else
                const _EmptyDemoState(
                  icon: Icons.directions_car_outlined,
                  title: 'Chưa có phương tiện',
                  message: 'Hãy liên kết tài khoản ETC ở mục Quản lý.',
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTollHistory() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final rows = _hasLinkedAccount
            ? const [
                ('Trạm Pháp Vân - Cầu Giẽ', '28/08/2026 • 08:42', 35000),
                ('Trạm Hà Nội - Hải Phòng', '26/08/2026 • 17:15', 45000),
                ('Trạm Cầu Giẽ - Ninh Bình', '24/08/2026 • 10:08', 30000),
              ]
            : const <(String, String, int)>[];
        final money = NumberFormat.decimalPattern('vi');
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Lịch sử qua trạm',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'Dữ liệu mẫu phục vụ demo giao diện.',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
                const SizedBox(height: 14),
                if (rows.isEmpty)
                  const _EmptyDemoState(
                    icon: Icons.route_outlined,
                    title: 'Chưa có dữ liệu',
                    message: 'Liên kết ETC để xem lịch sử qua trạm demo.',
                  )
                else
                  ...rows.map(
                    (row) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.primaryContainer,
                        child: Icon(
                          Icons.toll,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      title: Text(
                        row.$1,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(row.$2),
                      trailing: Text(
                        '-${money.format(row.$3)}đ',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showTopupHistory() {
    final money = NumberFormat.decimalPattern('vi');
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Lịch sử nạp tiền',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                'Danh sách này chỉ hiển thị lần nạp trong phiên. Xem lịch sử ví để tra cứu giao dịch cũ.',
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 14),
              if (_topupHistory.isEmpty)
                const _EmptyDemoState(
                  icon: Icons.receipt_long_outlined,
                  title: 'Chưa có giao dịch nạp',
                  message: 'Thực hiện một giao dịch nạp ETC để xem tại đây.',
                )
              else
                ..._topupHistory.map(
                  (tx) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: Colors.green.shade50,
                      child: const Icon(Icons.check, color: Colors.green),
                    ),
                    title: Text(
                      '+${money.format(tx.amount)}đ',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${tx.provider} • ${tx.vehiclePlate}\n${DateFormat('dd/MM/yyyy • HH:mm').format(tx.createdAt)}',
                    ),
                    isThreeLine: true,
                    trailing: Text(
                      tx.transactionId.substring(tx.transactionId.length - 6),
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSupport() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Hỗ trợ ETC',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              const _SupportTile(
                icon: Icons.help_outline,
                title: 'Câu hỏi thường gặp',
                subtitle: 'Nạp tiền, liên kết tài khoản, lỗi giao dịch',
              ),
              const _SupportTile(
                icon: Icons.headset_mic_outlined,
                title: 'CSKH AnPay',
                subtitle: 'Demo hotline: 1900 0000',
              ),
              const _SupportTile(
                icon: Icons.email_outlined,
                title: 'Gửi yêu cầu hỗ trợ',
                subtitle: 'Tạo yêu cầu xử lý giao dịch ETC',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EtcTopupFlowScreen extends StatefulWidget {
  final String? initialProvider;
  final String? initialAccountCode;
  final String? initialVehiclePlate;

  const _EtcTopupFlowScreen({
    this.initialProvider,
    this.initialAccountCode,
    this.initialVehiclePlate,
  });

  @override
  State<_EtcTopupFlowScreen> createState() => _EtcTopupFlowScreenState();
}

class _EtcTopupFlowScreenState extends State<_EtcTopupFlowScreen> {
  late String _provider;
  late final TextEditingController _accountController;
  late final TextEditingController _plateController;
  late final TextEditingController _amountController;
  int _amount = 0;

  static const List<int> _quickAmounts = [100000, 200000, 500000, 1000000];

  @override
  void initState() {
    super.initState();
    _provider = widget.initialProvider ?? 'VETC';
    _accountController = TextEditingController(text: widget.initialAccountCode);
    _plateController = TextEditingController(text: widget.initialVehiclePlate);
    _amountController = TextEditingController();
  }

  @override
  void dispose() {
    _accountController.dispose();
    _plateController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  int get _parsedAmount =>
      int.tryParse(
        _amountController.text.replaceAll('.', '').replaceAll(',', ''),
      ) ??
      0;

  void _setAmount(int amount) {
    setState(() {
      _amount = amount;
      _amountController.text = formatVndInput(amount);
    });
  }

  Future<void> _continueToCheckout() async {
    final account = _accountController.text.trim();
    final plate = _plateController.text.trim().toUpperCase();
    final amount = _parsedAmount;

    if (account.isEmpty || plate.isEmpty) {
      _showMessage('Vui lòng nhập tài khoản ETC và biển số xe.');
      return;
    }
    if (amount < 10000) {
      _showMessage('Số tiền nạp tối thiểu là 10.000đ.');
      return;
    }

    if (amount > 50000000) {
      _showMessage('Số tiền nạp tối đa là 50.000.000đ.');
      return;
    }

    String? reference;
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => DemoUtilityCheckoutScreen(
          service: 'Nạp tiền ETC',
          provider: _provider,
          detail: 'Tài khoản $account • Biển số $plate',
          amount: amount,
          onCompleted: (value) => reference = value,
        ),
      ),
    );
    if (!mounted || reference == null) return;
    Navigator.pop(
      context,
      _EtcDemoTransaction(
        provider: _provider,
        accountCode: account,
        vehiclePlate: plate,
        amount: amount,
        transactionId: reference!,
        createdAt: DateTime.now(),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _confirmExit() async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Hủy giao dịch?'),
            content: const Text(
              'Thông tin giao dịch ETC đang nhập sẽ không được lưu.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('TIẾP TỤC'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('HỦY GIAO DỊCH'),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldExit = await _confirmExit();
        if (shouldExit && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Nạp tiền ETC')),
        body: SafeArea(child: _buildInputStep()),
      ),
    );
  }

  Widget _buildInputStep() {
    final formatter = NumberFormat.decimalPattern('vi');
    return ListView(
      key: const ValueKey('input'),
      padding: const EdgeInsets.all(16),
      children: [
        const _DemoBanner(
          text:
              'Thông tin ETC chỉ dùng để mô phỏng. Vui lòng kiểm tra tài khoản và biển số trước khi thanh toán.',
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Thông tin tài khoản ETC',
          child: Column(
            children: [
              ProviderDropdown(
                label: 'Nhà cung cấp',
                providers: const ['VETC', 'ePass'],
                value: _provider,
                onSelected: (value) => setState(() => _provider = value),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _accountController,
                decoration: const InputDecoration(
                  labelText: 'Mã tài khoản ETC / số điện thoại',
                  hintText: 'Ví dụ: 0912345678',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _plateController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Biển số xe',
                  hintText: 'Ví dụ: 30A-123.45',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.directions_car_outlined),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Số tiền nạp',
          child: Column(
            children: [
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: const [VndInputFormatter()],
                onChanged: (value) {
                  setState(() => _amount = _parsedAmount);
                },
                style: vndFieldStyle,
                decoration: vndDecoration(context, 'Nhập số tiền'),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _quickAmounts.map((amount) {
                    return ChoiceChip(
                      selectedColor: Theme.of(context).colorScheme.primary,
                      checkmarkColor: Theme.of(context).colorScheme.onPrimary,
                      labelStyle: TextStyle(
                        color: _amount == amount
                            ? Theme.of(context).colorScheme.onPrimary
                            : Theme.of(context).colorScheme.onSurface,
                      ),
                      label: Text('${formatter.format(amount)}đ'),
                      selected: _amount == amount,
                      onSelected: (_) => _setAmount(amount),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Nguồn tiền',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Icon(
                Icons.account_balance_wallet_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            title: const Text(
              'Ví AnPay',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text('Sử dụng số dư ví thử nghiệm'),
            trailing: Icon(
              Icons.check_circle,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _continueToCheckout,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            child: const Text('Tiếp tục'),
          ),
        ),
      ],
    );
  }
}

class _PrimaryActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _PrimaryActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 150),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                child: Icon(
                  icon,
                  color: Theme.of(context).colorScheme.primary,
                  size: 27,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 2,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.25,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UtilityTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _UtilityTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(icon, color: Theme.of(context).colorScheme.primary),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(subtitle, style: const TextStyle(fontSize: 12.5)),
        ),
        titleAlignment: ListTileTitleAlignment.center,
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _EtcAccountManagerSheet extends StatefulWidget {
  final String? initialProvider;
  final String? initialAccountCode;
  final String? initialVehiclePlate;

  const _EtcAccountManagerSheet({
    this.initialProvider,
    this.initialAccountCode,
    this.initialVehiclePlate,
  });

  @override
  State<_EtcAccountManagerSheet> createState() =>
      _EtcAccountManagerSheetState();
}

class _EtcAccountManagerSheetState extends State<_EtcAccountManagerSheet> {
  late String _provider;
  late final TextEditingController _accountController;
  late final TextEditingController _plateController;

  @override
  void initState() {
    super.initState();
    _provider = widget.initialProvider ?? 'VETC';
    _accountController = TextEditingController(text: widget.initialAccountCode);
    _plateController = TextEditingController(text: widget.initialVehiclePlate);
  }

  @override
  void dispose() {
    _accountController.dispose();
    _plateController.dispose();
    super.dispose();
  }

  void _save() {
    final account = _accountController.text.trim();
    final plate = _plateController.text.trim().toUpperCase();

    if (account.isEmpty || plate.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập đủ tài khoản và biển số.')),
      );
      return;
    }

    Navigator.pop(
      context,
      _EtcAccountResult(
        provider: _provider,
        accountCode: account,
        vehiclePlate: plate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quản lý tài khoản ETC',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Liên kết thông tin ETC để sử dụng nhanh ở các lần sau.',
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 18),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _provider,
              decoration: const InputDecoration(
                labelText: 'Nhà cung cấp',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'VETC', child: ProviderLabel('VETC')),
                DropdownMenuItem(value: 'ePass', child: ProviderLabel('ePass')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _provider = value);
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _accountController,
              decoration: const InputDecoration(
                labelText: 'Mã tài khoản ETC / số điện thoại',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _plateController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Biển số xe',
                hintText: 'Ví dụ: 30A-123.45',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.directions_car_outlined),
              ),
            ),
            const SizedBox(height: 12),
            const _DemoBanner(
              text:
                  'Demo: thao tác liên kết chỉ lưu trong bộ nhớ khi ứng dụng đang chạy.',
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  widget.initialAccountCode == null
                      ? 'LIÊN KẾT'
                      : 'LƯU THAY ĐỔI',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _DemoBanner extends StatelessWidget {
  final String text;

  const _DemoBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.science_outlined, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12.5, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyDemoState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _EmptyDemoState({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Column(
          children: [
            Icon(icon, size: 46, color: Colors.grey.shade400),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupportTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _SupportTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        child: Icon(icon, color: Theme.of(context).colorScheme.primary),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle),
      titleAlignment: ListTileTitleAlignment.center,
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$title đang ở chế độ demo.')));
      },
    );
  }
}

class _EtcAccountResult {
  final String provider;
  final String accountCode;
  final String vehiclePlate;

  const _EtcAccountResult({
    required this.provider,
    required this.accountCode,
    required this.vehiclePlate,
  });
}

class _EtcDemoTransaction {
  final String provider;
  final String accountCode;
  final String vehiclePlate;
  final int amount;
  final String transactionId;
  final DateTime createdAt;

  const _EtcDemoTransaction({
    required this.provider,
    required this.accountCode,
    required this.vehiclePlate,
    required this.amount,
    required this.transactionId,
    required this.createdAt,
  });
}
