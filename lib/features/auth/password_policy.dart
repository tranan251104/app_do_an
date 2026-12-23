import 'dart:convert';

abstract final class PasswordPolicy {
  static const requirements =
      'Mật khẩu cần ít nhất 8 ký tự, gồm chữ hoa, chữ thường, số và ký tự đặc biệt.';
  static const changeHint =
      '$requirements Mật khẩu mới phải khác mật khẩu hiện tại.';
  static final _upper = RegExp(r'\p{Lu}', unicode: true);
  static final _lower = RegExp(r'\p{Ll}', unicode: true);
  static final _digit = RegExp(r'\p{Nd}', unicode: true);
  static final _special = RegExp(r'[\p{P}\p{S}]', unicode: true);

  static String? validate(String value, {String? currentPassword}) {
    if (value.runes.length < 8 ||
        !_upper.hasMatch(value) ||
        !_lower.hasMatch(value) ||
        !_digit.hasMatch(value) ||
        !_special.hasMatch(value)) {
      return requirements;
    }
    if (utf8.encode(value).length > 72) {
      return 'Mật khẩu vượt quá 72 byte UTF-8. Hãy chọn mật khẩu ngắn hơn.';
    }
    if (value == currentPassword) {
      return 'Mật khẩu mới phải khác mật khẩu hiện tại.';
    }
    return null;
  }
}
