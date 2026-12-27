import 'dart:ui' as ui;
import 'package:app_do_an/navigator/navigator_widget/image_export_actions.dart';

import 'package:app_do_an/core/logging/app_logger.dart';
import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/navigator/qr/qr_scan_screen.dart';
import 'package:app_do_an/navigator/navigator_widget/anpay_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';

class QrMainScreen extends StatefulWidget {
  final bool isTab;
  final bool isActive;

  const QrMainScreen({super.key, this.isTab = false, this.isActive = true});

  @override
  State<QrMainScreen> createState() => QrMainScreenState();
}

class QrMainScreenState extends State<QrMainScreen> {
  int _currentIndex = 0;
  String _displayName = 'Đang tải...';
  String _walletCode = '';
  String _uri = '';
  bool _loading = true;
  bool _sharing = false;
  bool _saving = false;
  final _qrCardKey = GlobalKey();
  String? _readyUri;

  void _onQrRendered(String uri) {
    if (_readyUri == uri) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _uri == uri && _readyUri != uri) {
        setState(() => _readyUri = uri);
      }
    });
  }

  Future<void> _saveQr() async {
    if (_saving || _uri.isEmpty || _readyUri != _uri) return;
    setState(() => _saving = true);
    try {
      final boundary =
          _qrCardKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final ByteData? bytes;
      try {
        bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
      if (bytes == null) throw StateError('Could not render QR card');
      await Gal.putImageBytes(
        Uint8List.sublistView(bytes),
        name: 'AnPay-QR-${DateTime.now().millisecondsSinceEpoch}',
      );
      _notify('Đã lưu khung QR vào thư viện ảnh.');
    } on GalException catch (error) {
      _notify(switch (error.type) {
        GalExceptionType.permissionDenied =>
          'Hãy cho phép AnPay lưu ảnh trong phần cài đặt của thiết bị.',
        GalExceptionType.notEnoughSpace =>
          'Thiết bị không đủ dung lượng để lưu ảnh.',
        _ => 'Không lưu được ảnh QR. Vui lòng thử lại.',
      });
    } catch (_) {
      _notify('Không lưu được ảnh QR. Vui lòng thử lại.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _notify(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Uri get _qrImageUri => Uri.https('api.qrserver.com', '/v1/create-qr-code/', {
    'size': '250x250',
    'data': _uri,
  });

  Future<void> _shareQr() async {
    if (_sharing || _uri.isEmpty) return;
    setState(() => _sharing = true);
    try {
      final uri = _qrImageUri;
      final bytes = await NetworkAssetBundle(uri).load(uri.toString());
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      await Share.shareXFiles(
        [
          XFile.fromData(
            bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
            mimeType: 'image/png',
            name: 'AnPay-QR.png',
          ),
        ],
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không chia sẻ được ảnh QR. Vui lòng thử lại.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _loadQr();
  }

  Future<void> _loadQr() async {
    AppLogger.repo('QR_UI', 'Loading my QR');
    try {
      final data = await AppServices.qr.mine();
      if (!mounted) return;
      setState(() {
        _displayName = data['displayName']?.toString() ?? 'N/A';
        _walletCode = data['walletCode']?.toString() ?? '';
        _uri = data['uri']?.toString() ?? '';
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _copyToClipboard(String text) {
    AppLogger.action('QR copy wallet code pressed', {
      'value': AppLogger.mask(text),
    });
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Đã sao chép mã ví AnPay')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: anPayAppBar(
        context,
        title: _currentIndex == 0 ? 'QR nhận tiền' : 'Quét mã QR',
        showBackButton: !widget.isTab,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                  value: 0,
                  label: Text('Nhận tiền'),
                  icon: Icon(Icons.qr_code_rounded),
                ),
                ButtonSegment(
                  value: 1,
                  label: Text('Quét mã'),
                  icon: Icon(Icons.qr_code_scanner_rounded),
                ),
              ],
              selected: {_currentIndex},
              onSelectionChanged: (selected) =>
                  setState(() => _currentIndex = selected.single),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: [
                _loading
                    ? const Center(child: CircularProgressIndicator())
                    : RefreshIndicator(
                        onRefresh: _loadQr,
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Text(
                              'Chia sẻ mã QR để nhận tiền vào ví AnPay.',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 12),
                            RepaintBoundary(
                              key: _qrCardKey,
                              child: Card(
                                margin: EdgeInsets.zero,
                                elevation: 0,
                                color: Theme.of(
                                  context,
                                ).colorScheme.surfaceContainerLowest,
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    children: [
                                      Text(
                                        'ANPAY',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 22,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                        ),
                                      ),
                                      const SizedBox(height: 24),
                                      if (_uri.isNotEmpty)
                                        Container(
                                          width: 260,
                                          height: 260,
                                          padding: const EdgeInsets.all(10),
                                          color: Colors.white,
                                          child: Image.network(
                                            _qrImageUri.toString(),
                                            frameBuilder: (_, child, frame, _) {
                                              if (frame != null) {
                                                _onQrRendered(_uri);
                                              }
                                              return child;
                                            },
                                            errorBuilder: (_, _, _) =>
                                                const Center(
                                                  child: Text(
                                                    'Không tải được ảnh QR.',
                                                    textAlign: TextAlign.center,
                                                  ),
                                                ),
                                          ),
                                        ),
                                      const SizedBox(height: 20),
                                      Text(
                                        _displayName.toUpperCase(),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      SelectableText(
                                        _walletCode,
                                        style: const TextStyle(fontSize: 18),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextButton.icon(
                              onPressed: _walletCode.isEmpty
                                  ? null
                                  : () => _copyToClipboard(_walletCode),
                              icon: const Icon(Icons.copy),
                              label: const Text('Sao chép mã ví'),
                            ),
                            const SizedBox(height: 16),
                            ImageExportActions(
                              showSave:
                                  !kIsWeb &&
                                  (defaultTargetPlatform ==
                                          TargetPlatform.android ||
                                      defaultTargetPlatform ==
                                          TargetPlatform.iOS),
                              onSave:
                                  _saving ||
                                      _sharing ||
                                      _readyUri != _uri ||
                                      _uri.isEmpty
                                  ? null
                                  : _saveQr,
                              saveLabel: _saving ? 'Đang lưu…' : 'Lưu QR',
                              onShare: _uri.isEmpty || _sharing || _saving
                                  ? null
                                  : _shareQr,
                              shareLabel: _sharing
                                  ? 'Đang chuẩn bị…'
                                  : 'Chia sẻ mã QR',
                            ),
                          ],
                        ),
                      ),
                QRScanScreen(showAppBar: false, isActive: _currentIndex == 1),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
