/// Run before adding a chat bubble or calling the API.
abstract final class ChatInputPolicy {
  static final _email = RegExp(
    r'[\p{L}\d_+.-]\s*@\s*[\p{L}\d-]+\s*\.\s*[\p{L}\d-]+',
    unicode: true,
  );
  static final _phone = RegExp(
    r'(?<!\d)(?:(?:0|(?:00[\s().-]*)?84)(?:[\s().-]*\d){8,10}|\+(?:[\s().-]*\d){8,15})(?!\d)',
  );
  static final _token = RegExp(
    r'\b(?:bearer\s+(?!token\b)\S+|eyJ[\w-]+\.[\w-]+\.[\w-]+|sk-[\w-]{12,}|AIza[\w-]{30,}'
    r'|[\w-]{16,}:APA91[\w-]+|(?:[\w-]*token|jwt|api[ _-]?key|secret[ _-]?key)'
    r'''["']?\s*(?:[:=]\s*["']?\S+|\s+[\w.-]{8,}))''',
    caseSensitive: false,
  );
  // Only input formats. Language and ownership are evaluated on the server.
  static final _code = RegExp(
    r'^\d(?:[ .-]*\d){3,7}$'
    r'|\b(?:o[\s.-]*t[\s.-]*p|p[\s.-]*i[\s.-]*n)[\s:=.-]*\d(?:[\s.-]*\d){3,7}\b'
    r'|(?<!\d)\d(?:[\s-]+\d){3,7}(?!\d)'
    r'|(?<![\d./])\d{6}[.!?]*$',
    caseSensitive: false,
  );
  static final _opaque = RegExp(
    r'\b[A-Za-z][a-z]{3,}[A-Z][a-zA-Z]{3,}\b'
    r'|(?<!\S)(?=\S{8,128}(?:\s|$))(?=\S*[a-zA-Z])(?=\S*\d)'
    r'(?![tT]\d{1,2}[/.-]\d{4}(?:\s|$))(?=\S*[@#!$%_])\S+',
  );
  static final _groupedAmount = RegExp(r'^[1-9]\d{0,2}(?:\.\d{3})+$');

  static String? warning(String text) {
    final clean = text
        .trim()
        .replaceAll(RegExp(r'[\u200B-\u200F\u2060\uFEFF\u0300-\u036f]'), '')
        .replaceAllMapped(
          RegExp(r'[！-～]'),
          (m) => String.fromCharCode(m[0]!.codeUnitAt(0) - 0xfee0),
        );
    if (_email.hasMatch(clean) || _phone.hasMatch(clean)) {
      return 'Tin nhắn chưa được gửi. Hãy bỏ số điện thoại hoặc địa chỉ email. '
          'Bạn có thể hỏi “Email của tôi là gì?” mà không cần nhập địa chỉ.';
    }
    final year = clean.length == 4 ? int.tryParse(clean) : null;
    if ((year != null && year >= 1900 && year <= 2099) ||
        (_groupedAmount.hasMatch(clean) &&
            clean.replaceAll('.', '').length <= 8)) {
      return 'Tin nhắn chưa được gửi. Hãy thêm đơn vị tiền tệ '
          'hoặc câu hỏi, và giữ kín OTP, PIN.';
    }
    if (_token.hasMatch(clean) ||
        _code.hasMatch(clean) ||
        _opaque.hasMatch(clean)) {
      return 'Tin nhắn chưa được gửi. Hãy bỏ token, OTP, PIN hoặc mật khẩu.';
    }
    // Ownership and access intent are checked by the backend for the signed-in session.
    return null;
  }
}
