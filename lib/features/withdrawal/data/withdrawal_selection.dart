import 'package:shared_preferences/shared_preferences.dart';

class WithdrawalSelection {
  static Future<String?> restore(
    String? walletCode,
    List<String> linkedIds, {
    String? current,
  }) async {
    if (current != null && linkedIds.contains(current)) return current;
    if (walletCode != null && walletCode.isNotEmpty) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final key = 'withdrawal.selected.$walletCode';
        final saved = prefs.getString(key);
        if (saved != null) {
          if (linkedIds.contains(saved)) return saved;
          await prefs.remove(key);
        }
      } catch (_) {
        // Local preferences are optional. Only use accounts from the server.
      }
    }
    return linkedIds.firstOrNull;
  }

  static Future<void> remember(String? walletCode, String id) async {
    if (walletCode == null || walletCode.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('withdrawal.selected.$walletCode', id);
    } catch (_) {
      // Keep the current selection in memory if storage is unavailable.
    }
  }
}
