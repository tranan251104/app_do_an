import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class SmartOtpActivationPush {
  SmartOtpActivationPush._();

  static final _latest = ValueNotifier<({String deviceId, String code})?>(null);
  static final _codePattern = RegExp(
    r'^Mã xác thực kích hoạt Smart OTP:\s*([0-9]{6})\.',
  );
  static Timer? _expiry;

  static ValueListenable<({String deviceId, String code})?> get latest =>
      _latest;

  static bool receive(RemoteMessage message) {
    if (message.data['type'] != 'SMART_OTP_ACTIVATE') return false;

    final deviceId = message.data['deviceId'];
    final body = message.notification?.body ?? message.data['body'];
    final code = body is String
        ? _codePattern.firstMatch(body)?.group(1)
        : null;
    final now = DateTime.now();
    final expiresAt = (message.sentTime ?? now).add(const Duration(minutes: 5));
    if (deviceId is String &&
        deviceId.isNotEmpty &&
        code != null &&
        expiresAt.isAfter(now)) {
      _expiry?.cancel();
      _expiry = Timer(expiresAt.difference(now), clear);
      _latest.value = (deviceId: deviceId, code: code);
    }
    return true;
  }

  static void clear({String? deviceId}) {
    if (deviceId != null && _latest.value?.deviceId != deviceId) return;
    _expiry?.cancel();
    _expiry = null;
    _latest.value = null;
  }
}
