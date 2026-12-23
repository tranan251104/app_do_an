import 'package:app_do_an/core/logging/app_logger.dart';
import 'dart:math';
import 'package:app_do_an/navigator/navigator_widget/wallet_balance_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app_do_an/navigator/model/payment_account.dart';
import 'package:app_do_an/navigator/fourth_screen/transfer_money_form_screen.dart';

class LotteryScreen extends StatefulWidget {
  final int walletBalance;

  const LotteryScreen({super.key, required this.walletBalance});

  @override
  State<LotteryScreen> createState() => _LotteryScreenState();
}

class _LotteryScreenState extends State<LotteryScreen> {
  final int ticketPrice = 10000;
  static const types = ['Xổ số truyền thống', 'Vietlott 6/55'];
  String lotteryType = types.first;
  int ticketCount = 1; // số lượng vé mặc định = 1

  /// Danh sách controllers cho mỗi vé
  late List<List<TextEditingController>> _controllers;

  @override
  void initState() {
    super.initState();
    _initControllers();
  }

  void _initControllers() {
    _controllers = List.generate(
      ticketCount,
      (_) => List.generate(6, (_) => TextEditingController()),
    );
  }

  /// Random số cho tất cả vé
  void _randomNumbers() {
    AppLogger.action('LOTTERY random numbers pressed');
    final random = Random();
    for (var ticket in _controllers) {
      for (int i = 0; i < 6; i++) {
        ticket[i].text = random.nextInt(10).toString();
      }
    }
    setState(() {});
  }

  /// Xử lý mua vé
  void _buyTicket() {
    AppLogger.action('LOTTERY buy ticket pressed');
    final totalPrice = ticketPrice * ticketCount;

    // Kiểm tra từng vé đủ 6 số chưa
    for (int t = 0; t < ticketCount; t++) {
      final numbers = _controllers[t].map((c) => c.text).toList();
      if (numbers.any((n) => n.isEmpty)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("⚠️ Vé ${t + 1} chưa nhập đủ 6 số")),
        );
        return;
      }
    }

    // Gom toàn bộ vé thành 1 string
    final ticketDetails = _controllers
        .map((ticket) {
          return ticket.map((c) => c.text).join();
        })
        .join(" | ");

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TransferMoneyFormScreen(
          account: PaymentAccount.fromService(
            serviceName: "Mua vé số",
            provider: lotteryType,
            detail: "Các vé: $ticketDetails",
            accountNumber: "LOTTO/$lotteryType/$ticketDetails",
          ),
          presetAmount: totalPrice,
        ),
      ),
    );
  }

  @override
  void dispose() {
    for (var ticket in _controllers) {
      for (var c in ticket) {
        c.dispose();
      }
    }
    super.dispose();
  }

  void _setCount(int value) {
    if (value == ticketCount) return;
    final removed = value < ticketCount
        ? _controllers.sublist(value)
        : const <List<TextEditingController>>[];
    setState(() {
      _controllers = [
        ..._controllers.take(value),
        for (var index = ticketCount; index < value; index++)
          List.generate(6, (_) => TextEditingController()),
      ];
      ticketCount = value;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final ticket in removed) {
        for (final controller in ticket) {
          controller.dispose();
        }
      }
    });
  }

  Widget _option(
    String label,
    bool selected,
    VoidCallback choose, {
    IconData? icon,
  }) {
    final c = Theme.of(context).colorScheme;
    final ink = selected ? c.primary : c.onSurfaceVariant;
    return Expanded(
      child: Semantics(
        selected: selected,
        child: OutlinedButton(
          onPressed: choose,
          style: OutlinedButton.styleFrom(
            foregroundColor: ink,
            backgroundColor: selected
                ? c.primaryContainer.withValues(alpha: .48)
                : c.surface,
            side: BorderSide(
              color: selected ? c.primary : c.outlineVariant,
              width: selected ? 1.6 : 1,
            ),
            minimumSize: const Size(0, 48),
            padding: EdgeInsets.symmetric(
              horizontal: 3,
              vertical: icon == null ? 8 : 12,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(selected ? Icons.check_circle_rounded : icon, size: 24),
                const SizedBox(height: 6),
              ],
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final heading = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    const size = Size.fromHeight(50);
    return Scaffold(
      appBar: AppBar(title: const Text('Mua vé số'), centerTitle: true),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(16),
                children: [
                  Text('Loại vé', style: heading),
                  const SizedBox(height: 10),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final type in types) ...[
                          if (type != types.first) const SizedBox(width: 10),
                          _option(
                            type,
                            lotteryType == type,
                            () => setState(() => lotteryType = type),
                            icon: type == types.first
                                ? Icons.confirmation_number_outlined
                                : Icons.casino_outlined,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Text('Số lượng vé', style: heading),
                      Text(
                        '${formatWalletAmount(ticketPrice)} / vé',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: c.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (int n = 1; n <= 5; n++) ...[
                        if (n > 1) const SizedBox(width: 8),
                        _option('$n', ticketCount == n, () => _setCount(n)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text('Dãy số trên vé', style: heading),
                  const SizedBox(height: 4),
                  Text(
                    'Nhập 6 chữ số cho mỗi vé hoặc chọn nhanh.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: c.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (int t = 0; t < ticketCount; t++)
                    Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 0,
                      color: c.surfaceContainerLowest,
                      shape: shape.copyWith(
                        side: BorderSide(color: c.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.confirmation_number_outlined,
                                  color: c.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text('Vé ${t + 1}', style: heading),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                for (int i = 0; i < 6; i++) ...[
                                  if (i > 0) const SizedBox(width: 6),
                                  Expanded(
                                    child: TextField(
                                      controller: _controllers[t][i],
                                      keyboardType: TextInputType.number,
                                      onTapOutside: (_) =>
                                          FocusScope.of(context).unfocus(),
                                      onChanged: (v) {
                                        if (v.isEmpty) return;
                                        if (i < 5) {
                                          FocusScope.of(context).nextFocus();
                                        } else {
                                          FocusScope.of(context).unfocus();
                                        }
                                      },
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                        LengthLimitingTextInputFormatter(1),
                                      ],
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: c.primary,
                                          ),
                                      decoration: InputDecoration(
                                        filled: true,
                                        fillColor: c.surfaceContainerLow,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              vertical: 11,
                                            ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          borderSide: BorderSide(
                                            color: c.outlineVariant,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          borderSide: BorderSide(
                                            color: c.primary,
                                            width: 2,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: _randomNumbers,
                    icon: const Icon(Icons.casino_outlined),
                    label: const Text('Chọn nhanh'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: size,
                      shape: shape,
                      side: BorderSide(color: c.primary),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: BoxDecoration(
                color: c.surfaceContainerLowest,
                border: Border(top: BorderSide(color: c.outlineVariant)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Tổng tiền ($ticketCount vé)',
                        style: theme.textTheme.bodyLarge,
                      ),
                      Text(
                        formatWalletAmount(ticketPrice * ticketCount),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: c.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: _buyTicket,
                    style: FilledButton.styleFrom(
                      minimumSize: size,
                      shape: shape,
                    ),
                    child: const Text('Xem vé'),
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
