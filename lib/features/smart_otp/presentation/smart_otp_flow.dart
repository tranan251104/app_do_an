import 'dart:async';
import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'package:app_do_an/core/app_services.dart';
import 'package:app_do_an/navigator/navigator_widget/auth_actions.dart';
import 'package:app_do_an/navigator/navigator_widget/transaction_action_row.dart';
import 'package:app_do_an/navigator/navigator_widget/auth_header.dart';
import 'package:app_do_an/navigator/navigator_widget/auth_app_bar.dart';
import 'package:app_do_an/navigator/service/notification_service.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:app_do_an/features/smart_otp/data/smart_otp_activation_push.dart';
import 'package:app_do_an/features/smart_otp/data/smart_otp_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

const _smartOtpInk = Color(0xFF5734B5);

ButtonStyle _actionStyle(BuildContext context) => ButtonStyle(
  minimumSize: const WidgetStatePropertyAll(Size(0, 52)),
  shape: const WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
  ),
  textStyle: WidgetStatePropertyAll(
    Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
  ),
);

ButtonStyle _cancelStyle(BuildContext context) {
  final colors = Theme.of(context).colorScheme;
  return _actionStyle(context).merge(
    FilledButton.styleFrom(
      backgroundColor: colors.error,
      foregroundColor: colors.onError,
    ),
  );
}

Future<String> _codeFromSignature(String signature) async {
  final hash = await Sha256().hash(base64Decode(signature));
  final bytes = hash.bytes;
  final number =
      ((bytes[0] << 24) | (bytes[1] << 16) | (bytes[2] << 8) | bytes[3]) &
      0xffffffff;
  return (number % 1000000).toString().padLeft(6, '0');
}

/// A shared, two-step Smart OTP confirmation screen for every money movement.
/// 1) Unlock the device transaction key with the 6-digit PIN.
/// 2) Display the 6-digit, transaction-bound code and let the user approve.
/// PIN stays on the device. Backend verifies the Ed25519 signature AND code.
class SmartOtpFlow {
  SmartOtpFlow._();

  static Future<bool> ensureActivated(BuildContext context) async {
    try {
      final status = await AppServices.smartOtp.status();
      final active = status['active'] == true;
      if (active) {
        final local = await AppServices.smartOtpKeyStore.hasLocalDevice(
          status['deviceId'].toString(),
        );
        if (local) return true;
        if (await AppServices.smartOtpKeyStore.recoverConfirmedDevice(
          status['deviceId'].toString(),
        )) {
          return true;
        }
        if (context.mounted) {
          _toast(
            context,
            'Thiết bị đã kích hoạt trên tài khoản nhưng không có khóa cục bộ. '
            'Vào Cá nhân → Quản lý Smart OTP → Thu hồi thiết bị cũ rồi kích hoạt lại.',
          );
        }
        return false;
      }
      if (!context.mounted) return false;
      final signedEnrollment = SmartOtpRepository.supportsSignedEnrollment(
        status,
      );
      if (!signedEnrollment) {
        final me = await AppServices.user.me();
        if ((me['email']?.toString().trim() ?? '').isEmpty) {
          final registered = await NotificationService.registerCurrentDevice(
            source: 'smart_otp_activation',
          );
          if (!registered) {
            if (context.mounted) {
              _toast(
                context,
                'Cần đăng ký thiết bị để nhận OTP kích hoạt Smart OTP.',
              );
            }
            return false;
          }
        }
      }
      if (!context.mounted) return false;
      final result = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) =>
              SmartOtpSetupScreen(signedEnrollment: signedEnrollment),
        ),
      );
      return result == true;
    } on ApiException catch (e) {
      if (context.mounted) _toast(context, e.message);
      return false;
    } catch (_) {
      if (context.mounted) {
        _toast(context, 'Không kết nối được hệ thống Smart OTP.');
      }
      return false;
    }
  }

  /// Returns the SAME proof contract used by all transfer / withdrawal APIs.
  /// No backend change is needed to show the six-digit OTP as a second step.
  static Future<Map<String, String>?> authorize(
    BuildContext context,
    String transactionId,
  ) async {
    try {
      final auth = await AppServices.smartOtp.authorization(transactionId);
      if (!context.mounted) return null;

      final deviceId = auth['deviceId']?.toString() ?? '';
      final message = auth['message']?.toString() ?? '';
      final expiresAt = DateTime.tryParse(
        auth['expiresAt']?.toString() ?? '',
      )?.toLocal();
      if (deviceId.isEmpty || message.isEmpty || expiresAt == null) {
        throw StateError('Yêu cầu xác thực Smart OTP chưa đầy đủ.');
      }
      if (!expiresAt.isAfter(DateTime.now())) {
        _toast(context, 'Yêu cầu xác thực đã hết hạn. Hãy tạo lại giao dịch.');
        return null;
      }

      // Step 1: show an MB-like PIN sheet; perform signing INSIDE that sheet.
      // Failed PIN stays on the sheet so the user can retry without re-fetching.
      final signature = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _SmartOtpPinSheet(
          deviceId: deviceId,
          message: message,
          authorization: auth,
        ),
      );
      if (signature == null || !context.mounted) return null;
      if (!expiresAt.isAfter(DateTime.now())) {
        _toast(context, 'Smart OTP đã hết hạn. Hãy tạo lại yêu cầu xác thực.');
        return null;
      }

      // The backend independently derives the same six digits from the signature.
      // These are NOT six random digits generated by the Flutter UI.
      final code = await _codeFromSignature(signature);
      if (!context.mounted) return null;

      // Step 2: show the generated code and a real server-based countdown.
      // Pressing 'Xác thực' automatically submits the proof to the existing
      // service/controller caller; users do NOT type the code manually.
      final approved = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _SmartOtpCodeSheet(
          code: code,
          authorization: auth,
          expiresAt: expiresAt,
        ),
      );
      if (approved != true || !context.mounted) return null;
      if (!expiresAt.isAfter(DateTime.now())) {
        _toast(context, 'Mã Smart OTP hết hạn. Hãy tạo lại yêu cầu xác thực.');
        return null;
      }

      return {
        'deviceId': deviceId,
        'signature': signature,
        'smartOtpCode': code,
      };
    } on ApiException catch (e) {
      if (context.mounted) _toast(context, e.message);
      return null;
    } catch (e) {
      if (context.mounted) {
        _toast(
          context,
          e is StateError ? e.message.toString() : 'Không thể tạo Smart OTP.',
        );
      }
      return null;
    }
  }

  static void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

/// Step 1 — six empty circles, numeric keyboard, auto-advance on 6 digits.
class _SmartOtpPinSheet extends StatefulWidget {
  const _SmartOtpPinSheet({
    required this.deviceId,
    required this.message,
    required this.authorization,
  });
  final String deviceId;
  final String message;
  final Map<String, dynamic> authorization;

  @override
  State<_SmartOtpPinSheet> createState() => _SmartOtpPinSheetState();
}

class _SmartOtpPinSheetState extends State<_SmartOtpPinSheet> {
  final TextEditingController _pin = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _working = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _pin.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _sign() async {
    if (_working || _pin.text.length != 6) return;
    final pin = _pin.text;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final signature = await AppServices.smartOtpKeyStore.sign(
        widget.deviceId,
        widget.message,
        pin,
      );
      if (mounted) {
        _focus.unfocus();
        Navigator.of(context).pop(signature);
      }
    } catch (e) {
      if (!mounted) return;
      _pin.clear();
      setState(() {
        _error = e is StateError
            ? e.message.toString()
            : 'Không thể xác thực PIN.';
      });
      _focus.requestFocus();
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount = NumberFormat.decimalPattern(
      'vi',
    ).format(widget.authorization['amount'] ?? 0);
    return _SmartOtpInputPanel(
      title: 'Xác thực Smart OTP',
      description: 'Nhập mã PIN Smart OTP để tạo mã xác thực giao dịch',
      children: [
        const SizedBox(height: 14),
        Text(
          '$amount VNĐ',
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: _smartOtpInk,
          ),
        ),
        const SizedBox(height: 24),
        _SmartOtpDigitsField(
          controller: _pin,
          focusNode: _focus,
          label: 'PIN Smart OTP',
          obscureText: true,
          enabled: !_working,
          onChanged: (value) {
            if (_error != null) setState(() => _error = null);
            if (value.length == 6) _sign();
          },
          onSubmitted: (_) => _sign(),
        ),
        if (_error != null) _SmartOtpInputError(_error!),
        if (_working) ...[
          const SizedBox(height: 14),
          const CircularProgressIndicator(strokeWidth: 2),
          const SizedBox(height: 8),
          const Text('Đang tạo Smart OTP...'),
        ],
        const SizedBox(height: 8),
        TextButton(
          onPressed: _working ? null : () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
      ],
    );
  }
}

/// Step 2 — six-digit code, actual challenge expiry and one-tap confirmation.
class _SmartOtpCodeSheet extends StatefulWidget {
  const _SmartOtpCodeSheet({
    required this.code,
    required this.expiresAt,
    this.authorization,
    this.onApprove,
    this.working = false,
    this.error,
    this.isEnrollmentPage = false,
    this.isOnboarding = false,
  });
  final String code;
  final DateTime expiresAt;
  final Map<String, dynamic>? authorization;
  final VoidCallback? onApprove;
  final bool working;
  final String? error;
  final bool isEnrollmentPage;
  final bool isOnboarding;

  @override
  State<_SmartOtpCodeSheet> createState() => _SmartOtpCodeSheetState();
}

class _SmartOtpCodeSheetState extends State<_SmartOtpCodeSheet> {
  Timer? _ticker;
  int _remainingSeconds = 0;

  @override
  void initState() {
    super.initState();
    _updateRemaining();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) _updateRemaining();
    });
  }

  void _updateRemaining() {
    final ms = widget.expiresAt.difference(DateTime.now()).inMilliseconds;
    final seconds = ms <= 0 ? 0 : (ms + 999) ~/ 1000;
    if (mounted) setState(() => _remainingSeconds = seconds);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _approve() {
    if (_remainingSeconds <= 0 || !widget.expiresAt.isAfter(DateTime.now())) {
      return;
    }
    final onApprove = widget.onApprove;
    if (onApprove == null) {
      Navigator.of(context).pop(true);
    } else {
      onApprove();
    }
  }

  @override
  Widget build(BuildContext context) {
    const ink = _smartOtpInk;
    final expired = _remainingSeconds <= 0;
    final mm = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final ss = (_remainingSeconds % 60).toString().padLeft(2, '0');
    final authorization = widget.authorization;
    final onCancel = widget.working
        ? null
        : () => Navigator.of(context).pop(false);
    return _SmartOtpInputPanel(
      pageTitle: widget.isEnrollmentPage ? 'Mã kích hoạt' : null,
      isOnboarding: widget.isOnboarding,
      title: widget.isEnrollmentPage
          ? 'Liên kết thiết bị'
          : 'Xác thực Smart OTP',
      description: widget.isEnrollmentPage
          ? 'Smart OTP đã tạo mã trên điện thoại này. Xác nhận để hoàn tất kích hoạt.'
          : authorization == null
          ? 'Mã xác thực kích hoạt'
          : 'Mã xác thực giao dịch',
      actions: [
        if (!widget.isEnrollmentPage && authorization != null)
          TransactionActionRow(
            onPrimary: expired || widget.working ? null : _approve,
            primary: Text(
              widget.working ? 'Đang xác thực…' : 'Xác thực',
              textAlign: TextAlign.center,
            ),
            onSecondary: onCancel,
            secondaryLabel: 'Hủy giao dịch',
          )
        else ...[
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              style: _actionStyle(context),
              onPressed: expired || widget.working ? null : _approve,
              child: Text(
                widget.working
                    ? 'Đang xác thực…'
                    : widget.isEnrollmentPage
                    ? 'Xác nhận thiết bị'
                    : 'Xác thực',
              ),
            ),
          ),
          if (widget.isEnrollmentPage) ...[
            const SizedBox(height: 12),
            FilledButton(
              style: _cancelStyle(context),
              onPressed: onCancel,
              child: const Text('Hủy'),
            ),
          ] else
            TextButton(onPressed: onCancel, child: const Text('Hủy')),
        ],
      ],
      children: [
        const SizedBox(height: 16),
        _SmartOtpCodeBoxes(code: widget.code),
        if (authorization != null) ...[
          const SizedBox(height: 12),
          ListTile(
            tileColor: Theme.of(context).colorScheme.primaryContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            leading: const Icon(Icons.info_outline),
            title: const Text('Giao dịch được bảo vệ bằng Smart OTP.'),
            subtitle: const Text('Không chia sẻ mã xác thực với bất kỳ ai.'),
          ),
        ],
        const SizedBox(height: 20),
        Text(
          expired ? 'Mã đã hết hạn' : 'Mã có hiệu lực trong $mm:$ss',
          style: TextStyle(
            fontSize: 16,
            color: expired ? Colors.red : ink,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (authorization != null) ...[
          const SizedBox(height: 14),
          Text(
            'Số tiền: ${NumberFormat.decimalPattern('vi').format(authorization['amount'] ?? 0)} VNĐ',
            style: const TextStyle(fontSize: 15, color: Color(0xFF626B7B)),
          ),
          Text(
            '${authorization['recipient'] ?? ''}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: Color(0xFF626B7B)),
          ),
        ],
        const SizedBox(height: 20),
        Text(
          expired
              ? 'Vui lòng quay lại và tạo lại yêu cầu xác thực.'
              : widget.isEnrollmentPage
              ? 'Không chia sẻ mã xác thực với bất kỳ ai.'
              : 'Bấm Xác thực để gửi mã.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, color: Color(0xFF626B7B)),
        ),
        if (widget.error != null) _SmartOtpInputError(widget.error!),
      ],
    );
  }
}

class _SmartOtpHandle extends StatelessWidget {
  const _SmartOtpHandle();
  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      height: 5,
      width: 55,
      decoration: BoxDecoration(
        color: const Color(0xFF9AA9BC),
        borderRadius: BorderRadius.circular(5),
      ),
    ),
  );
}

class _SmartOtpInputPanel extends StatelessWidget {
  const _SmartOtpInputPanel({
    required this.title,
    required this.description,
    required this.children,
    this.pageTitle,
    this.isOnboarding = false,
    this.actions = const [],
  });

  final String title;
  final String description;
  final List<Widget> children;
  final String? pageTitle;
  final bool isOnboarding;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    if (pageTitle case final label?) {
      return Scaffold(
        appBar: isOnboarding
            ? authAppBar(context, title: label)
            : AppBar(title: Text(label), automaticallyImplyLeading: false),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.all(24),
                    sliver: SliverList.list(
                      children: [
                        AuthHeader(title: title, description: description),
                        ...children,
                      ],
                    ),
                  ),
                  if (actions.isNotEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: actions,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = MediaQuery.sizeOf(context).height - keyboardHeight;
    final headingSpacing = availableHeight < 370 ? 12.0 : 24.0;
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF8F9FE),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(bottom: keyboardHeight),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _SmartOtpHandle(),
                SizedBox(height: headingSpacing),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    color: _smartOtpInk,
                  ),
                ),
                SizedBox(height: headingSpacing),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: Color(0xFF5B6270),
                  ),
                ),
                ...children,
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  ...actions,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SmartOtpCodeBoxes extends StatelessWidget {
  const _SmartOtpCodeBoxes({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: List.generate(
        6,
        (index) => Expanded(
          child: Container(
            height: 64,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(9),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                index < code.length ? code[index] : '–',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: colors.onPrimaryContainer,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SmartOtpDigitsField extends StatelessWidget {
  const _SmartOtpDigitsField({
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.obscureText,
    required this.enabled,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final bool obscureText;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: obscureText ? 62 : 64,
      child: Stack(
        children: [
          Center(
            child: ExcludeSemantics(
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, child) => !obscureText
                    ? _SmartOtpCodeBoxes(code: value.text)
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(6, (index) {
                          final filled = index < value.text.length;
                          return Flexible(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              child: Container(
                                constraints: const BoxConstraints(
                                  maxWidth: 43,
                                  maxHeight: 43,
                                ),
                                child: AspectRatio(
                                  aspectRatio: 1,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: filled
                                          ? const Color(0xFFE6EDFF)
                                          : Colors.white,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: filled
                                            ? _smartOtpInk
                                            : const Color(0xFFB5C2DF),
                                        width: 1.6,
                                      ),
                                    ),
                                    child: filled
                                        ? const Center(
                                            child: CircleAvatar(
                                              radius: 5,
                                              backgroundColor: _smartOtpInk,
                                            ),
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
              ),
            ),
          ),
          // The native field drives the keyboard and accessibility for the six digits.
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              alwaysIncludeSemantics: true,
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                enabled: enabled,
                autofocus: obscureText,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                obscureText: obscureText,
                enableSuggestions: false,
                autocorrect: false,
                enableInteractiveSelection: !obscureText,
                autofillHints: obscureText
                    ? null
                    : const [AutofillHints.oneTimeCode],
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: label,
                  counterText: '',
                  border: InputBorder.none,
                ),
                onChanged: onChanged,
                onSubmitted: onSubmitted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SmartOtpInputError extends StatelessWidget {
  const _SmartOtpInputError(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Semantics(
      liveRegion: true,
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Color(0xFFC62828)),
      ),
    ),
  );
}

typedef _Enrollment = ({
  String deviceId,
  String? channel,
  String? message,
  DateTime? expiresAt,
});

class SmartOtpSetupScreen extends StatefulWidget {
  const SmartOtpSetupScreen({
    super.key,
    this.mandatory = false,
    this.signedEnrollment = false,
    this.onActivated,
    this.previousDeviceId,
    this.onLogout,
  });
  final bool mandatory;
  final bool signedEnrollment;
  final VoidCallback? onActivated;
  final String? previousDeviceId;
  final VoidCallback? onLogout;
  @override
  State<SmartOtpSetupScreen> createState() => _SmartOtpSetupScreenState();
}

class _SmartOtpSetupScreenState extends State<SmartOtpSetupScreen> {
  _Enrollment? _pending;
  String? _error;
  bool _busy = true;
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    _recoverPending();
  }

  Future<void> _recoverPending() async {
    try {
      final record = await AppServices.smartOtpKeyStore.pending();
      final deviceId = record?['deviceId'] as String?;
      if (mounted && deviceId != null) {
        _pending = (
          deviceId: deviceId,
          channel: record?['enrollmentChannel'] as String?,
          message: record?['enrollmentMessage'] as String?,
          expiresAt: DateTime.tryParse(
            record?['enrollmentExpiresAt'] as String? ?? '',
          ),
        );
      }
    } catch (_) {
      if (mounted) _error = 'Không thể kiểm tra mã kích hoạt đang chờ.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<_Enrollment> _enroll(String pin) async {
    final publicKey = await AppServices.smartOtpKeyStore.createPending(pin);
    final result = widget.signedEnrollment
        ? await AppServices.smartOtp.beginSignedEnrollment(publicKey)
        : await AppServices.smartOtp.beginEnrollment(publicKey);
    final deviceId = result['deviceId']?.toString() ?? '';
    if (deviceId.isEmpty) throw StateError('Chưa nhận được mã thiết bị.');
    final enrollment = (
      deviceId: deviceId,
      channel: result['channel'] as String?,
      message: result['message'] as String?,
      expiresAt: DateTime.tryParse(result['expiresAt'] as String? ?? ''),
    );
    if (widget.signedEnrollment &&
        ((enrollment.message?.isEmpty ?? true) ||
            enrollment.expiresAt == null)) {
      throw StateError('Chưa nhận được thử thách kích hoạt Smart OTP.');
    }
    await AppServices.smartOtpKeyStore.bindPending(
      deviceId,
      channel: enrollment.channel,
      message: enrollment.message,
      expiresAt: enrollment.expiresAt,
    );
    if (mounted) setState(() => _pending = enrollment);
    return enrollment;
  }

  Future<void> _confirm(String code, {String? signature}) async {
    final deviceId = _pending!.deviceId;
    if (signature == null) {
      await AppServices.smartOtp.confirmEnrollment(deviceId, code);
    } else {
      await AppServices.smartOtp.confirmSignedEnrollment(
        deviceId: deviceId,
        signature: signature,
        code: code,
      );
    }
    await AppServices.smartOtpKeyStore.activate(deviceId);
    SmartOtpActivationPush.clear(deviceId: deviceId);
  }

  Future<void> _openEnrollment() async {
    if (_busy || _sheetOpen) return;
    _sheetOpen = true;
    final activated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _SmartOtpEnrollmentSheet(
          mandatory: widget.mandatory,
          enrollment: _pending,
          signedEnrollment: widget.signedEnrollment,
          onEnroll: _enroll,
          onConfirm: _confirm,
        ),
      ),
    );
    _sheetOpen = false;
    if (!mounted || activated != true) return;
    _finishActivation();
  }

  void _finishActivation() {
    final onActivated = widget.onActivated;
    if (onActivated != null) {
      onActivated();
    } else {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _restartEnrollment() async {
    final id = _pending?.deviceId;
    if (_busy || _sheetOpen || id == null || id.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final store = AppServices.smartOtpKeyStore;
      final status = await AppServices.smartOtp.status();
      if (!mounted) return;
      // Confirmation may have succeeded even if the response never arrived.
      if (status['deviceId'] == id && status['active'] == true) {
        if (!await store.hasLocalDevice(id) &&
            !await store.recoverConfirmedDevice(id)) {
          throw StateError('Không thể khôi phục thiết bị.');
        }
        SmartOtpActivationPush.clear(deviceId: id);
        if (mounted) _finishActivation();
        return;
      }
      if (status['active'] is! bool ||
          (status['active'] == true && status['deviceId'] == null) ||
          id == widget.previousDeviceId ||
          (await store.pending())?['deviceId'] != id) {
        throw StateError('Trạng thái thiết bị không khớp.');
      }
      if (!mounted) return;
      await AppServices.smartOtp.revoke(id);
      if ((await store.pending())?['deviceId'] == id) {
        await store.clearPending();
      }
      SmartOtpActivationPush.clear(deviceId: id);
      if (mounted) _pending = null;
    } on ApiException catch (e) {
      if (mounted) _error = e.message;
    } catch (_) {
      if (mounted) _error = 'Không thể bắt đầu lại. Vui lòng thử lại.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final awaitingCode = _pending != null;
    final signedPending = _pending?.message != null;
    final replacing = widget.previousDeviceId != null;
    final title = replacing ? 'Kích hoạt lại Smart OTP' : 'Thiết lập Smart OTP';
    return PopScope(
      canPop: !widget.mandatory,
      child: Scaffold(
        appBar: widget.mandatory
            ? authAppBar(context, title: 'Smart OTP')
            : AppBar(title: const Text('Kích hoạt Smart OTP')),
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                sliver: SliverList.list(
                  children: [
                    AuthHeader(
                      title: awaitingCode ? 'Xác minh thiết bị' : title,
                      description: signedPending
                          ? 'Nhập PIN để tiếp tục kích hoạt thiết bị.'
                          : awaitingCode
                          ? 'Nhập mã xác minh để hoàn tất kích hoạt thiết bị.'
                          : 'Tạo PIN 6 số để xác nhận giao dịch trên điện thoại này.',
                    ),
                    if (replacing) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Đăng ký Smart OTP cũ sẽ được thay thế khi bạn kích hoạt thiết bị này.',
                      ),
                    ],
                    if (_error != null) _SmartOtpInputError(_error!),
                  ],
                ),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton(
                        onPressed: _busy ? null : _openEnrollment,
                        style: _actionStyle(context),
                        child: Text(
                          _busy
                              ? 'Đang xử lý…'
                              : signedPending
                              ? 'Tiếp tục kích hoạt'
                              : awaitingCode
                              ? 'Nhập mã kích hoạt'
                              : replacing
                              ? 'Bắt đầu kích hoạt lại'
                              : 'Tạo PIN 6 số',
                        ),
                      ),
                      if (awaitingCode) ...[
                        const SizedBox(height: 12),
                        TextButton(
                          style: _actionStyle(context),
                          onPressed: _busy ? null : _restartEnrollment,
                          child: Text(
                            signedPending
                                ? 'Bắt đầu lại'
                                : 'Bắt đầu lại nếu mã đã hết hạn',
                          ),
                        ),
                      ],
                      if (widget.mandatory) ...[
                        const SizedBox(height: 12),
                        OutlinedButton(
                          style: _actionStyle(context),
                          onPressed: _busy ? null : widget.onActivated,
                          child: const Text('Kiểm tra lại thiết bị'),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          style: _cancelStyle(context),
                          onPressed: _busy ? null : widget.onLogout,
                          child: const Text('Đăng xuất'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _EnrollmentStep { pin, repeatPin, unlock, code, signedCode }

class _SmartOtpEnrollmentSheet extends StatefulWidget {
  final bool mandatory;
  const _SmartOtpEnrollmentSheet({
    required this.mandatory,
    required this.enrollment,
    required this.signedEnrollment,
    required this.onEnroll,
    required this.onConfirm,
  });

  final _Enrollment? enrollment;
  final bool signedEnrollment;
  final Future<_Enrollment> Function(String pin) onEnroll;
  final Future<void> Function(String code, {String? signature}) onConfirm;

  @override
  State<_SmartOtpEnrollmentSheet> createState() =>
      _SmartOtpEnrollmentSheetState();
}

class _SmartOtpEnrollmentSheetState extends State<_SmartOtpEnrollmentSheet> {
  final _digits = TextEditingController();
  final _focus = FocusNode();
  late _Enrollment? _enrollment = widget.enrollment;
  late var _step = _enrollment == null
      ? _EnrollmentStep.pin
      : _enrollment?.message == null
      ? _EnrollmentStep.code
      : _EnrollmentStep.unlock;
  String? _signature;
  String? _signedCode;
  String? _firstPin;
  String? _error;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    SmartOtpActivationPush.latest.addListener(_fillFromPush);
    _fillFromPush();
  }

  @override
  void dispose() {
    SmartOtpActivationPush.latest.removeListener(_fillFromPush);
    _digits.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _fillFromPush() {
    final activation = SmartOtpActivationPush.latest.value;
    if (_step != _EnrollmentStep.code ||
        _working ||
        _enrollment?.channel == 'EMAIL' ||
        activation == null ||
        activation.deviceId != _enrollment?.deviceId ||
        activation.code == _digits.text) {
      return;
    }
    _fillCode(activation.code);
  }

  Future<void> _pasteCode() async {
    ClipboardData? clipboard;
    try {
      clipboard = await Clipboard.getData(Clipboard.kTextPlain);
    } on PlatformException {
      if (mounted) setState(() => _error = 'Chưa thể dán mã. Hãy thử lại.');
      return;
    }
    if (!mounted || _working) return;
    final codes = RegExp(
      r'\b[0-9]{6}\b',
    ).allMatches(clipboard?.text ?? '').map((match) => match.group(0)!).toSet();
    if (codes.length != 1) {
      setState(() => _error = 'Hãy sao chép mã kích hoạt gồm 6 chữ số.');
      return;
    }
    _fillCode(codes.single);
  }

  void _fillCode(String code) {
    _focus.unfocus();
    _digits.value = TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
    setState(() => _error = null);
  }

  Future<void> _submit() async {
    final digits = _digits.text;
    if (_working ||
        (_step != _EnrollmentStep.signedCode && digits.length != 6)) {
      return;
    }
    if (_step == _EnrollmentStep.pin) {
      _digits.clear();
      setState(() {
        _firstPin = digits;
        _step = _EnrollmentStep.repeatPin;
      });
      _focus.requestFocus();
      return;
    }
    if (_step == _EnrollmentStep.repeatPin && digits != _firstPin) {
      _digits.clear();
      setState(() => _error = 'Hai mã PIN chưa khớp. Vui lòng nhập lại.');
      _focus.requestFocus();
      return;
    }

    _focus.unfocus();
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      if (_step == _EnrollmentStep.code ||
          _step == _EnrollmentStep.signedCode) {
        await widget.onConfirm(_signedCode ?? digits, signature: _signature);
        if (mounted) Navigator.of(context).pop(true);
        return;
      }
      final enrollment = _enrollment ?? await widget.onEnroll(digits);
      if (!mounted) return;
      _digits.clear();
      setState(() {
        _firstPin = null;
        _enrollment = enrollment;
        _step = enrollment.message == null
            ? _EnrollmentStep.code
            : _EnrollmentStep.unlock;
      });
      final message = enrollment.message;
      if (message == null) return;
      if (enrollment.expiresAt?.isAfter(DateTime.now()) != true) {
        throw StateError('Yêu cầu kích hoạt đã hết hạn. Hãy bắt đầu lại.');
      }
      final signature = await AppServices.smartOtpKeyStore.signPending(
        enrollment.deviceId,
        message,
        digits,
      );
      final code = await _codeFromSignature(signature);
      if (mounted) {
        setState(() {
          _signature = signature;
          _signedCode = code;
          _step = _EnrollmentStep.signedCode;
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on StateError catch (error) {
      if (mounted) setState(() => _error = error.message.toString());
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Không thể kích hoạt Smart OTP. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _working = false);
        if (_step == _EnrollmentStep.code) {
          if (_digits.text.isEmpty) _fillFromPush();
        } else if (_step != _EnrollmentStep.signedCode) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && ModalRoute.of(context)?.isCurrent == true) {
              _focus.requestFocus();
            }
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_step == _EnrollmentStep.signedCode) {
      return PopScope(
        canPop: false,
        child: _SmartOtpCodeSheet(
          code: _signedCode!,
          isEnrollmentPage: true,
          isOnboarding: widget.mandatory,
          expiresAt: _enrollment!.expiresAt!,
          onApprove: _submit,
          working: _working,
          error: _error,
        ),
      );
    }
    final isCodeStep = _step == _EnrollmentStep.code;
    final (title, description, actionLabel) = switch (_step) {
      _EnrollmentStep.pin => (
        'Tạo PIN 6 số',
        'Dùng PIN này để xác nhận giao dịch. Không chia sẻ với bất kỳ ai.',
        'Tiếp tục',
      ),
      _EnrollmentStep.repeatPin => (
        'Nhập lại mã PIN',
        'Nhập lại 6 chữ số bạn vừa chọn để xác nhận.',
        widget.signedEnrollment ? 'Kích hoạt Smart OTP' : 'Gửi mã kích hoạt',
      ),
      _EnrollmentStep.unlock || _EnrollmentStep.signedCode => (
        'Nhập PIN Smart OTP',
        'Dùng mã PIN vừa tạo để mở khóa và tạo mã xác thực.',
        'Tiếp tục',
      ),
      _EnrollmentStep.code => (
        'Liên kết thiết bị',
        _digits.text.length == 6
            ? 'Bấm Xác thực để gửi mã kích hoạt.'
            : switch (_enrollment?.channel) {
                'EMAIL' => 'Sao chép mã 6 số từ email rồi bấm Dán mã.',
                'FCM_DEMO' => 'Mã sẽ tự hiện khi nhận được thông báo AnPay.',
                _ =>
                  'Mã từ thông báo AnPay sẽ tự hiện. Bạn cũng có thể dán mã từ email.',
              },
        'Xác nhận thiết bị',
      ),
    };
    return PopScope(
      canPop: !widget.mandatory && !_working && !isCodeStep,
      child: _SmartOtpInputPanel(
        title: title,
        description: description,
        isOnboarding: widget.mandatory,
        pageTitle: switch (_step) {
          _EnrollmentStep.pin => 'Tạo mã PIN Smart OTP',
          _EnrollmentStep.repeatPin => 'Xác nhận mã PIN',
          _EnrollmentStep.code => 'Mã kích hoạt',
          _ => 'Kích hoạt Smart OTP',
        },
        actions: [
          FilledButton(
            onPressed: _working || _digits.text.length != 6 ? null : _submit,
            style: _actionStyle(context),
            child: Text(_working ? 'Đang xử lý…' : actionLabel),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: _step == _EnrollmentStep.repeatPin
                ? FilledButton.styleFrom(
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.secondaryContainer,
                    foregroundColor: Theme.of(
                      context,
                    ).colorScheme.onSecondaryContainer,
                  ).merge(_actionStyle(context))
                : _cancelStyle(context),
            onPressed: _working
                ? null
                : () {
                    if (_step == _EnrollmentStep.repeatPin) {
                      _digits.clear();
                      setState(() {
                        _firstPin = null;
                        _error = null;
                        _step = _EnrollmentStep.pin;
                      });
                      _focus.requestFocus();
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
            child: Text(
              _step == _EnrollmentStep.repeatPin ? 'Quay lại tạo PIN' : 'Hủy',
            ),
          ),
        ],
        children: [
          const SizedBox(height: 16),
          _SmartOtpDigitsField(
            controller: _digits,
            focusNode: _focus,
            label: title,
            obscureText: !isCodeStep,
            enabled: !_working,
            onChanged: (digits) {
              if (digits.length == 6) _focus.unfocus();
              setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          ),
          if (isCodeStep && (_digits.text.length < 6 || _error != null))
            TextButton.icon(
              onPressed: _working ? null : _pasteCode,
              icon: const Icon(Icons.content_paste, size: 18),
              label: const Text('Dán mã'),
            ),
          if (_error != null) _SmartOtpInputError(_error!),
        ],
      ),
    );
  }
}

/// Device management: authentication is required; revocation disables future
/// signatures, but recovery should require stronger re-auth outside of demos.
class SmartOtpManagementScreen extends StatefulWidget {
  const SmartOtpManagementScreen({super.key});
  @override
  State<SmartOtpManagementScreen> createState() =>
      _SmartOtpManagementScreenState();
}

class _SmartOtpManagementScreenState extends State<SmartOtpManagementScreen> {
  Map<String, dynamic>? _status;
  bool _isLocalDevice = false;
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final value = await AppServices.smartOtp.status();
      final id = value['deviceId']?.toString();
      final isLocalDevice =
          value['active'] == true &&
          id != null &&
          id.isNotEmpty &&
          await AppServices.smartOtpKeyStore.hasLocalDevice(id);
      if (mounted) {
        setState(() {
          _status = value;
          _isLocalDevice = isLocalDevice;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _revoke() async {
    if (_status?['active'] != true) return;
    final approved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thu hồi Smart OTP?'),
        content: const Text(
          'Sau khi thu hồi, các giao dịch mới sẽ yêu cầu kích hoạt thiết bị và OTP xác minh lại.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Thu hồi'),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final id = _status!['deviceId'].toString();
      await AppServices.smartOtp.revoke(id);
      await AppServices.smartOtpKeyStore.clear(id);
      await _load();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _activate() async {
    setState(() => _busy = true);
    final activated = await SmartOtpFlow.ensureActivated(context);
    if (!mounted) return;
    final navigator = Navigator.of(context);
    if (activated && navigator.canPop()) {
      navigator.pop();
      return;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final active = _status?['active'] == true;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thiết bị Smart OTP'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_busy) const LinearProgressIndicator(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                children: [
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _error!,
                        style: TextStyle(color: colors.error),
                      ),
                    ),
                  if (_status != null)
                    Card(
                      margin: EdgeInsets.zero,
                      elevation: 0,
                      color: colors.surfaceContainerLowest,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              titleAlignment: ListTileTitleAlignment.center,
                              leading: CircleAvatar(
                                backgroundColor: colors.primaryContainer,
                                foregroundColor: colors.onPrimaryContainer,
                                child: const Icon(
                                  Icons.phonelink_lock_outlined,
                                ),
                              ),
                              title: Text(
                                _isLocalDevice
                                    ? 'Thiết bị hiện tại'
                                    : active
                                    ? 'Thiết bị đã đăng ký'
                                    : 'Chưa kích hoạt thiết bị',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                _isLocalDevice
                                    ? 'Smart OTP đang dùng trên điện thoại này.'
                                    : active
                                    ? 'Điện thoại này chưa có khóa xác thực tương ứng.'
                                    : 'Kích hoạt Smart OTP để xác thực giao dịch.',
                              ),
                            ),
                            if (active) ...[
                              Divider(
                                height: 24,
                                color: colors.surfaceContainerHigh,
                              ),
                              Text(
                                'Sau khi thu hồi, bạn cần kích hoạt lại Smart OTP trước giao dịch tiếp theo.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (_status != null || _error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: FilledButton(
                  style: authButtonStyle,
                  onPressed: _busy
                      ? null
                      : _status == null
                      ? _load
                      : active
                      ? _revoke
                      : _activate,
                  child: Text(
                    _status == null
                        ? 'Thử lại'
                        : active
                        ? 'Thu hồi thiết bị'
                        : 'Kích hoạt thiết bị',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
