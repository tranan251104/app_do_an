import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/navigator/fourth_screen/transfer_money_form_screen.dart';
import 'package:app_do_an/navigator/model/payment_account.dart';
import 'package:app_do_an/navigator/service/scanner_service.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:app_do_an/navigator/navigator_widget/anpay_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';

class QRScanScreen extends StatefulWidget {
  final bool isTab;
  final bool isActive;
  final bool selectRecipientOnly;
  final bool showAppBar;

  const QRScanScreen({
    super.key,
    this.isTab = true,
    this.isActive = true,
    this.selectRecipientOnly = false,
    this.showAppBar = true,
  });

  @override
  State<QRScanScreen> createState() => _QRScanScreenState();
}

class _QRScanScreenState extends State<QRScanScreen>
    with WidgetsBindingObserver {
  MobileScannerController get _controller => ScannerService.instance;

  static bool _isGlobalProcessing = false;
  bool _isScanned = false;
  bool _isCooldown = false;
  bool _pickingImage = false;

  bool get _supportsGallery =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  Future<void> _openGallery() async {
    if (_pickingImage || _isScanned) return;
    setState(() => _pickingImage = true);
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Ảnh',
            extensions: ['png', 'jpg', 'jpeg'],
            uniformTypeIdentifiers: ['public.image'],
          ),
        ],
      );
      if (!mounted || !widget.isActive || file == null) return;
      final result = await _controller.analyzeImage(
        file.path,
        formats: [BarcodeFormat.qrCode],
      );
      if (!mounted || !widget.isActive) return;
      for (final barcode in result?.barcodes ?? const <Barcode>[]) {
        final code = barcode.rawValue;
        if (code != null && code.isNotEmpty) {
          await _handleScan(code);
          return;
        }
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không tìm thấy mã QR trong ảnh.')),
      );
    } catch (_) {
      if (mounted && widget.isActive) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không đọc được ảnh. Vui lòng thử ảnh khác.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.isActive) _startScanner();
  }

  @override
  void didUpdateWidget(QRScanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      widget.isActive ? _startScanner() : _stopScanner();
    }
  }

  Future<void> _startScanner() async {
    AppLogger.repo('QR_SCAN', 'Start scanner');
    if (widget.isActive) await ScannerService.start();
  }

  Future<void> _stopScanner() => ScannerService.stop();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopScanner();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.isActive) return;
    if (state == AppLifecycleState.resumed) {
      _startScanner();
    } else if (state == AppLifecycleState.paused) {
      _stopScanner();
    }
  }

  Future<void> _handleScan(String code) async {
    AppLogger.action('QR code scanned', {'codeLength': code.length});
    if (_isGlobalProcessing || _isScanned || _isCooldown || !mounted) return;

    _isGlobalProcessing = true;
    setState(() => _isScanned = true);

    try {
      if (code.startsWith('anpay://') ||
          code.contains('walletCode=') ||
          code.toUpperCase().startsWith('ANP')) {
        final resolved = await AppServices.qr.resolve(code);
        final canTransfer = resolved['canTransfer'] == true;
        if (!canTransfer) {
          throw const ApiException(
            code: 'WALLET_UNAVAILABLE',
            message: 'Ví người nhận hiện không thể nhận tiền',
          );
        }

        final account = PaymentAccount(
          accountNumber: resolved['walletCode']?.toString() ?? '',
          name: resolved['displayName']?.toString() ?? 'Người nhận AnPay',
          provider: 'ANPAY Internal',
        );
        if (!mounted) return;
        if (widget.selectRecipientOnly) {
          _isGlobalProcessing = false;
          Navigator.of(context).pop(account);
          return;
        }
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TransferMoneyFormScreen(account: account),
          ),
        );
        _resumeScanner();
        return;
      }

      if (code.startsWith('000201')) {
        _showResultDialog(
          'Đã nhận VietQR. Backend hiện chưa có API ngân hàng để xác minh tên chủ tài khoản, vì vậy AnPay không hiển thị tên giả và chưa cho phép chuyển tiền từ mã này.',
        );
        return;
      }

      if (code.startsWith('http')) {
        final uri = Uri.tryParse(code);
        if (uri != null && await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
        _resumeScanner();
        return;
      }

      _showResultDialog(code);
    } on ApiException catch (e) {
      _showResultDialog(e.message);
    } catch (e) {
      _showResultDialog('Không thể xử lý QR: $e');
    }
  }

  void _resumeScanner() {
    AppLogger.action('QR scanner resume pressed');
    _isGlobalProcessing = false;
    if (!mounted) return;
    setState(() {
      _isScanned = false;
      _isCooldown = true;
    });
    if (widget.isActive) _startScanner();
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _isCooldown = false);
    });
  }

  void _showResultDialog(String text) {
    if (!mounted) {
      _isGlobalProcessing = false;
      return;
    }
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Thông tin QR'),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _resumeScanner();
            },
            child: const Text('Quét tiếp'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isActive) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: widget.showAppBar
          ? anPayAppBar(
              context,
              title: widget.isTab ? 'Quét mã để thanh toán' : 'Quét mã QR',
              showBackButton: !widget.isTab,
            )
          : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Đưa mã QR vào khung để tiếp tục.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: FractionallySizedBox(
                  widthFactor: 0.72,
                  heightFactor: 0.68,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(
                          color: Colors.black,
                          child: MobileScanner(
                            controller: _controller,
                            fit: BoxFit.cover,
                            onDetect: (capture) {
                              if (_isGlobalProcessing ||
                                  _isScanned ||
                                  _isCooldown ||
                                  _pickingImage) {
                                return;
                              }
                              for (final barcode in capture.barcodes) {
                                if (barcode.rawValue case final code?) {
                                  _handleScan(code);
                                  break;
                                }
                              }
                            },
                            placeholderBuilder: (_, _) => const Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            ),
                            errorBuilder: (context, error, _) {
                              final denied =
                                  error.errorCode ==
                                  MobileScannerErrorCode.permissionDenied;
                              return ColoredBox(
                                color: theme.colorScheme.surfaceContainerLowest,
                                child: Center(
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      children: [
                                        Icon(
                                          Icons.no_photography_outlined,
                                          size: 32,
                                          color: theme.colorScheme.primary,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          denied
                                              ? 'Cho phép truy cập camera'
                                              : 'Không mở được camera',
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.titleMedium,
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          denied
                                              ? 'Bạn có thể bật quyền camera cho AnPay trong Cài đặt, rồi thử lại.'
                                              : 'Vui lòng thử mở lại trình quét mã.',
                                          textAlign: TextAlign.center,
                                        ),
                                        const SizedBox(height: 12),
                                        OutlinedButton(
                                          onPressed: _startScanner,
                                          child: const Text('Thử lại'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        ValueListenableBuilder(
                          valueListenable: _controller,
                          builder: (_, state, _) =>
                              state.isRunning && state.error == null
                              ? IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        if (_isScanned)
                          const ColoredBox(
                            color: Colors.black45,
                            child: Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_supportsGallery)
                OutlinedButton.icon(
                  onPressed: _pickingImage || _isScanned ? null : _openGallery,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Mở thư viện ảnh'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
