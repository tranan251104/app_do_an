import 'dart:math';

import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/navigator/navigator_widget/anpay_app_bar.dart';
import 'package:app_do_an/navigator/navigator_widget/auth_header.dart';
import 'package:app_do_an/navigator/service/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

enum _WalletAction { claim, random, completed }

class WalletNumberScreen extends StatefulWidget {
  final bool finishToLogin;

  const WalletNumberScreen({super.key, this.finishToLogin = true});

  @override
  State<WalletNumberScreen> createState() => _WalletNumberScreenState();
}

class _WalletNumberScreenState extends State<WalletNumberScreen> {
  final _controller = TextEditingController();
  bool _checking = false;
  _WalletAction? _submitting;
  bool? _available;
  String? _checkedCode;
  String? _message;

  static const _preferredNumbers = <String>[
    '686868686',
    '888888888',
    '123456789',
    '686886868',
    '111122222',
    '246824688',
  ];
  final _suggestions = <String>[];
  final _unavailableNumbers = <String>{};
  final _randomNumbers = Random();
  bool _loadingSuggestions = false;
  bool _suggestionsFailed = false;

  @override
  void initState() {
    super.initState();
    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    if (_loadingSuggestions || !mounted) return;
    setState(() {
      _loadingSuggestions = true;
      _suggestionsFailed = false;
    });
    final tried = {..._suggestions, ..._unavailableNumbers};
    final preferred = _preferredNumbers.where(tried.add).toList();
    try {
      for (var batch = 0; batch < 4; batch++) {
        final count = _preferredNumbers.length - _suggestions.length;
        if (count <= 0) break;
        final candidates = <String>[];
        while (candidates.length < count && candidates.length < 3) {
          if (preferred.isNotEmpty) {
            candidates.add(preferred.removeAt(0));
          } else {
            final digits = (100000000 + _randomNumbers.nextInt(900000000))
                .toString();
            if (tried.add(digits)) candidates.add(digits);
          }
        }
        final results = await Future.wait(
          candidates.map(AppServices.wallet.checkAccountNumber),
        );
        if (!mounted) return;
        setState(() {
          for (final (index, digits) in candidates.indexed) {
            if (results[index]['available'] == true) {
              if (!_unavailableNumbers.contains(digits)) {
                _suggestions.add(digits);
              }
            } else if (results[index]['available'] == false) {
              _unavailableNumbers.add(digits);
            }
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _suggestionsFailed = true);
    } finally {
      if (mounted) setState(() => _loadingSuggestions = false);
    }
  }

  void _hideUnavailableSuggestion(String digits) {
    _unavailableNumbers.add(digits);
    if (mounted && _suggestions.contains(digits)) {
      setState(() => _suggestions.remove(digits));
      _loadSuggestions();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final digits = _controller.text.trim();
    if (digits.length != 9) {
      setState(() {
        _available = null;
        _checkedCode = null;
        _message = 'Vui lòng nhập đúng 9 chữ số.';
      });
      return;
    }

    AppLogger.action('WALLET_NUMBER check pressed', {
      'candidate': 'ANP***${digits.substring(6)}',
    });
    setState(() {
      _checking = true;
      _message = null;
    });
    try {
      final data = await AppServices.wallet.checkAccountNumber(digits);
      if (!mounted) return;
      setState(() {
        final available = data['available'];
        _available = available is bool ? available : null;
        _checkedCode = data['walletCode']?.toString();
        _message = _available == true
            ? 'Số tài khoản này đang khả dụng.'
            : _available == false
            ? 'Số tài khoản này đã có người sử dụng.'
            : 'Chưa kiểm tra được số tài khoản. Vui lòng thử lại.';
      });
      if (_available == false) _hideUnavailableSuggestion(digits);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _available = null;
        _checkedCode = null;
        _message = e.message;
      });
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _claim() async {
    final digits = _controller.text.trim();
    if (_available != true || _checkedCode == null || digits.length != 9) {
      await _check();
      if (!mounted || _available != true) return;
    }

    AppLogger.action('WALLET_NUMBER claim pressed', {
      'candidate': 'ANP***${digits.substring(6)}',
    });
    setState(() => _submitting = _WalletAction.claim);
    try {
      final wallet = await AppServices.wallet.claimAccountNumber(digits);
      if (!mounted) return;
      await _finish(wallet['walletCode']?.toString() ?? 'ANP$digits');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _available = e.code == 'WALLET_NUMBER_TAKEN' ? false : _available;
        _message = e.message;
      });
      if (e.code == 'WALLET_NUMBER_TAKEN') _hideUnavailableSuggestion(digits);
    } finally {
      if (mounted) setState(() => _submitting = null);
    }
  }

  Future<void> _random() async {
    AppLogger.action('WALLET_NUMBER random pressed');
    setState(() => _submitting = _WalletAction.random);
    try {
      final wallet = await AppServices.wallet.assignRandomAccountNumber();
      if (!mounted) return;
      await _finish(wallet['walletCode']?.toString() ?? '');
    } on ApiException catch (e) {
      _show(e.message);
    } finally {
      if (mounted) setState(() => _submitting = null);
    }
  }

  Future<void> _finish(String walletCode) async {
    setState(() => _submitting = _WalletAction.completed);
    AppLogger.success('WALLET_NUMBER_UI', 'Account number setup completed', {
      'walletCode': walletCode.length >= 6
          ? '${walletCode.substring(0, 3)}***${walletCode.substring(walletCode.length - 3)}'
          : '***',
    });

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        constraints: const BoxConstraints(maxWidth: 400),
        scrollable: true,
        icon: const Icon(Icons.check_circle, color: Colors.green, size: 54),
        title: const Text('Tạo số tài khoản thành công'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Số tài khoản AnPay của bạn là:'),
            const SizedBox(height: 12),
            SelectableText(
              walletCode,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: Colors.deepPurple,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Bạn có thể dùng số này để nhận tiền từ các ví AnPay khác.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Tiếp tục'),
            ),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (widget.finishToLogin) {
      // Registration used a temporary authenticated session only to finish
      // onboarding. The product rule requires a fresh login before entering
      // the main app.
      await NotificationService.unregisterCurrentDevice();
      await AppServices.auth.logout();
      if (!mounted) return;
      context.go('/welcome');
    } else {
      context.go('/smart-otp/onboarding?next=main');
    }
  }

  void _selectSuggestion(String digits) {
    _controller.text = digits;
    setState(() {
      _available = null;
      _checkedCode = null;
      _message = null;
    });
    _check();
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final busy = _checking || _submitting != null;
    final theme = Theme.of(context);
    final actionStyle = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(52),
      textStyle: theme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
      ),
    );
    final progress = SizedBox.square(
      dimension: 20,
      child: CircularProgressIndicator(
        color: theme.colorScheme.onSurfaceVariant,
        strokeWidth: 2,
      ),
    );
    return Scaffold(
      appBar: anPayAppBar(context, title: 'Thiết lập ví'),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  const AuthHeader(
                    title: 'Tạo mã ví AnPay',
                    description: 'Dùng mã ví cá nhân để nhận và chuyển tiền.',
                  ),
                  const SizedBox(height: 26),
                  const Text(
                    'Chọn số đẹp',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Nhập 9 chữ số bạn muốn. Hệ thống sẽ kiểm tra chống trùng trước khi đăng ký.',
                    style: TextStyle(color: Colors.black54, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _controller,
                    enabled: !busy,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(9),
                    ],
                    onChanged: (_) {
                      if (_available != null || _message != null) {
                        setState(() {
                          _available = null;
                          _checkedCode = null;
                          _message = null;
                        });
                      }
                    },
                    decoration: InputDecoration(
                      prefixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: busy ? null : _check,
                            tooltip: 'Kiểm tra mã ví',
                            icon: _checking
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.search),
                          ),
                          Text(
                            'ANP',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ),
                      hintText: '686868686',
                      counterText: '',
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          _available == true
                              ? Icons.check_circle
                              : _available == false
                              ? Icons.cancel
                              : Icons.info_outline,
                          color: _available == true
                              ? Colors.green
                              : _available == false
                              ? Colors.red
                              : Colors.orange,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_message!)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (_suggestions.isNotEmpty)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text('Số gợi ý còn trống'),
                    ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _suggestions
                        .map(
                          (digits) => ActionChip(
                            label: Text('ANP$digits'),
                            onPressed: busy
                                ? null
                                : () => _selectSuggestion(digits),
                          ),
                        )
                        .toList(),
                  ),
                  if (_loadingSuggestions)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text('Đang kiểm tra số gợi ý…'),
                    )
                  else if (_suggestionsFailed ||
                      _suggestions.length < _preferredNumbers.length)
                    TextButton(
                      onPressed: busy ? null : _loadSuggestions,
                      child: Text(
                        _suggestions.isEmpty
                            ? 'Tải số gợi ý'
                            : 'Tìm thêm số gợi ý',
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    style: actionStyle,
                    onPressed: busy ? null : _claim,
                    child: _submitting == _WalletAction.claim
                        ? progress
                        : const Text('Đăng ký số này'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    style: actionStyle,
                    onPressed: busy ? null : _random,
                    child: _submitting == _WalletAction.random
                        ? progress
                        : const Text('Nhận số ngẫu nhiên'),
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
