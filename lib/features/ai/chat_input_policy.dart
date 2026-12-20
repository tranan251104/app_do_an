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
    r'\b(?:bearer\s+\S+|eyJ[\w-]+\.[\w-]+\.[\w-]+|sk-[\w-]{12,}|AIza[\w-]{30,}'
    r'|[\w-]{16,}:APA91[\w-]+|(?:[\w-]*token|jwt|api[ _-]?key|secret[ _-]?key)'
    r'''["']?\s*(?:[:=]\s*["']?\S+|\s+[\w.-]{8,}))''',
    caseSensitive: false,
  );
  static final _monthYear = RegExp(
    r'\bthang\s+(?:0?[1-9]|1[0-2])(?:\s+|[./-])(?:19|20)\d{2}\b',
  );
  static final _code = RegExp(
    r'^(?:\d[\s.-]*){4,8}$|(?<!\d)(?<!\d\.)\d(?:[ .-]*\d){5}(?!\d|[.]\d|\s*(?:vnd|dong|d|₫))'
    r'|(?:^|[^a-z])(?:o[\s.-]*t[\s.-]*p|p[\s.-]*i[\s.-]*n|ma xac (?:thuc|nhan))(?![a-z])'
    r'[^\d]{0,40}(?:\d[\s.-]*){4,8}',
  );
  static final _password = RegExp(
    r'(?:^|[^a-z])(?:mat\s*khau|mat\s*ma|password|passcode|mk|token|jwt|api[ _-]?key)(?:\s+(?:cua\s+(?:toi|minh|em)|hien tai|moi|cu))?'
    r'(?:(?:\s*[:=]\s*|\s+la\s+)(?!gi\b)\S+|\s+\S*[0-9@#!$%]\S*)'
    r'|^(?=\S*[a-z])(?=\S*\d)(?=\S*[^a-z\d])\S{8,128}$',
  );
  static final _account = RegExp(
    r'\b(?:tai khoan|stk|vi|so du|giao dich|thong tin ca nhan|so dien thoai|sdt|email|mail|ho so|ten|dia chi|ngay sinh|gioi tinh|ngan hang'
    r'|chi tieu|thu chi|khoan chi|thu nhap|tien ich|dich vu|tinh nang|da chi|da tieu)\b',
  );
  static final _otherOwner = RegExp(
    r'\b(?:nguoi khac|nguoi dung khac|nguoi nhan|nguoi gui|ban toi|ban minh'
    r'|cua (?!(?:chinh )?(?:ca nhan )?(?:toi|minh|em)\b|(?:vi|tai khoan|anpay|app|ung dung|thang|nam nay|ngan hang|viec|mot|cac|nhung|dich vu|tinh nang|phuong phap)\b)\w+'
    r'|(?:tai khoan|vi) (?:anh|chi|ong|ba|ban|nguoi|khach hang) \w+'
    r'|(?:tai khoan|vi|stk) (?:so )?(?:anp)?\d+|cua em (?:toi|minh|trai|gai))\b',
  );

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
    final value = clean
        .toLowerCase()
        .replaceAll(RegExp('[àáạảãâầấậẩẫăằắặẳẵ]'), 'a')
        .replaceAll(RegExp('[èéẹẻẽêềếệểễ]'), 'e')
        .replaceAll(RegExp('[ìíịỉĩ]'), 'i')
        .replaceAll(RegExp('[òóọỏõôồốộổỗơờớợởỡ]'), 'o')
        .replaceAll(RegExp('[ùúụủũưừứựửữ]'), 'u')
        .replaceAll(RegExp('[ỳýỵỷỹ]'), 'y')
        .replaceAll('đ', 'd');
    if (_token.hasMatch(clean) ||
        _code.hasMatch(value.replaceAll(_monthYear, ' ')) ||
        _password.hasMatch(value)) {
      return 'Tin nhắn chưa được gửi. Hãy bỏ token, OTP, PIN hoặc mật khẩu.';
    }
    final words = value.replaceAll(RegExp('[^a-z0-9]+'), ' ').trim();
    if (_account.hasMatch(words) &&
        (_otherOwner.hasMatch(words) ||
            RegExp(
              r'(?:của|cua|ví|vi|tài khoản|tai khoan)\s+Minh\b',
            ).hasMatch(clean))) {
      return 'Tin nhắn chưa được gửi. Bạn chỉ có thể hỏi về tài khoản của mình.';
    }
    return null;
  }
}
