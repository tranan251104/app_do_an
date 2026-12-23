import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../logging/app_logger.dart';

class TokenStorage {
  static const _accessKey = 'anpay_access_token';
  static const _refreshKey = 'anpay_refresh_token';
  static const _openedBeforeKey = 'anpay_has_opened_before';

  final FlutterSecureStorage _storage;

  final _session = ValueNotifier<Object?>(null);
  Future<void> _pendingWrite = Future.value();
  bool _cleared = false;

  TokenStorage([this._storage = const FlutterSecureStorage()]);

  /// The identity changes on sign-in and remains stable during token refresh.
  ValueListenable<Object?> get session => _session;

  Future<String?> accessToken() async {
    await _pendingWrite;
    final session = _session.value;
    final value = _cleared ? null : await _storage.read(key: _accessKey);
    if (_cleared || session != _session.value) return null;
    AppLogger.repo('SESSION', 'Read access token', {
      'exists': value?.isNotEmpty ?? false,
    });
    return value;
  }

  Future<String?> refreshToken() async {
    await _pendingWrite;
    final session = _session.value;
    final value = _cleared ? null : await _storage.read(key: _refreshKey);
    if (_cleared || session != _session.value) return null;
    AppLogger.repo('SESSION', 'Read refresh token', {
      'exists': value?.isNotEmpty ?? false,
    });
    return value;
  }

  /// Returns true only on the very first cold launch after installation.
  ///
  /// The marker is stored separately from auth tokens, so clearing a session
  /// does not make the app look like a fresh install again.
  Future<bool> isFirstLaunchAndMark() async {
    final openedBefore = await _storage.read(key: _openedBeforeKey);
    final isFirstLaunch = openedBefore != 'true';

    AppLogger.repo('SESSION', 'App launch marker checked', {
      'isFirstLaunch': isFirstLaunch,
    });

    if (isFirstLaunch) {
      await _storage.write(key: _openedBeforeKey, value: 'true');
      AppLogger.success('SESSION', 'First-launch marker saved');
    }

    return isFirstLaunch;
  }

  Future<bool> hasSession() async {
    await _pendingWrite;
    final session = _session.value;
    final access = await accessToken();
    final refresh = await refreshToken();
    final hasSession =
        !_cleared &&
        session == _session.value &&
        ((access?.isNotEmpty ?? false) || (refresh?.isNotEmpty ?? false));
    AppLogger.repo('SESSION', 'Session availability checked', {
      'hasSession': hasSession,
    });
    return hasSession;
  }

  Future<void> save({
    required String accessToken,
    required String refreshToken,
  }) => _write(() async {
    await _saveTokens(accessToken, refreshToken);
    _cleared = false;
    _session.value = Object();
  });

  Future<bool> rotate({
    required String previousRefreshToken,
    required String accessToken,
    required String refreshToken,
  }) => _write(() async {
    if (_cleared ||
        await _storage.read(key: _refreshKey) != previousRefreshToken) {
      return false;
    }
    await _saveTokens(accessToken, refreshToken);
    return true;
  });

  Future<void> _saveTokens(String accessToken, String refreshToken) async {
    AppLogger.repo('SESSION', 'Saving session tokens');
    await _storage.write(key: _accessKey, value: accessToken);
    await _storage.write(key: _refreshKey, value: refreshToken);
    AppLogger.success('SESSION', 'Session tokens saved');
  }

  Future<void> clear() => _write(_clearTokens);

  Future<bool> clearIfCurrent(String refreshToken) => _write(() async {
    if (_cleared || await _storage.read(key: _refreshKey) != refreshToken) {
      return false;
    }
    await _clearTokens();
    return true;
  });

  Future<({String? accessToken, String? refreshToken})> takeSession() => _write(
    () async {
      final wasCleared = _cleared;
      _endSession();
      try {
        return (
          accessToken: wasCleared ? null : await _storage.read(key: _accessKey),
          refreshToken: wasCleared
              ? null
              : await _storage.read(key: _refreshKey),
        );
      } finally {
        await _clearTokens();
      }
    },
  );

  void _endSession() {
    _cleared = true;
    _session.value = null;
  }

  Future<void> _clearTokens() async {
    _endSession();
    AppLogger.repo('SESSION', 'Clearing local session tokens');
    try {
      await _storage.delete(key: _accessKey);
    } finally {
      await _storage.delete(key: _refreshKey);
    }
    AppLogger.success('SESSION', 'Local session cleared');
  }

  Future<T> _write<T>(Future<T> Function() operation) {
    final result = _pendingWrite.then((_) => operation());
    _pendingWrite = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}
