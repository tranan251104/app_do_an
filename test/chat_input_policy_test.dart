import 'package:app_do_an/features/ai/chat_input_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('allows questions without a pasted value', () {
    for (final input in [
      'Tôi muốn hỏi trong ví của tôi có bao nhiêu tiền',
      'nhờ bạn thống kê chi tiêu của tôi trong tháng 11',
      'tháng 12 tôi đã dùng những tiện ích gì của app',
      'Chi tiêu của mình tháng 11 2026',
      'Các dịch vụ của ứng dụng AnPay tháng 12/2026',
      'Access token là gì?',
      'Bearer token là gì?',
      'Mật khẩu 12 ký tự có ổn không?',
      'Tháng này mình chi 500000 đồng, có nhiều không?',
      'T12/2026',
      'Tại sao token hết hạn?',
      'Mật khẩu mạnh nên có bao nhiêu ký tự?',
      'Viết giúp tôi email xin nghỉ phép',
      'Lịch sử của Việt Nam',
      'Lợi ích của việc quản lý chi tiêu là gì?',
      'Gợi ý món ăn tối cho gia đình',
      'Email của tôi là gì?',
      'Số điện thoại của mình là bao nhiêu?',
      'Thông tin tài khoản của chính mình',
      'Email và số điện thoại của chính cá nhân mình là gì?',
      'Lập ngân sách 1.000.000',
      'Giao dịch gần đây',
      'Cách đổi mật khẩu?',
      'Mật khẩu là gì?',
      'OTP là gì?',
      'OTP là chữ viết tắt của cụm từ nào?',
      'Mật khẩu là thông tin riêng tư.',
      'Bật Smart OTP có tốn 10000 đồng không?',
      'Đổi mật khẩu năm 2026 có gì mới?',
      'Tôi muốn nạp vào ví 1 triệu đồng',
      'Nạp vào ví 500.000đ thì có mất phí không?',
      '500.000VND',
      'Tài Khoản Ngân Hàng Có Mất Phí Không?',
      'tai khoan nguoi nhan co mat phi khong',
      'Tôi tên trong ứng dụng là gì, còn bao nhiêu tiền?',
      'Tôi muốn nạp 50000 vào ví',
      'Tôi muốn rút 200000 được không',
      'Bật OTP có tốn 500.000 VND không?',
      'Tôi muốn mở tài khoản cho con thì làm như thế nào?',
      'OTP: là gì?',
      'Mật khẩu: nên dài bao nhiêu ký tự?',
      'Cách bật Smart OTP năm 2026?',
      'Tôi muốn xem chi tiêu của Tháng này',
      'Tôi muốn xem chi tiêu của tháng này',
      'Tài khoản Ngân Hàng có mất phí không?',
      'Tài khoản ngân hàng có mất phí không?',
      'Số dư của Tôi còn bao nhiêu?',
      'Số dư của tôi còn bao nhiêu?',
      'Ví của Tôi còn bao nhiêu tiền?',
      'kiểm tra tài khoản An Trần có bao nhiêu tiền',
      'tháng 12 thì sao',
      'Tôi muốn rút tiền với số tiền hiện tại thì làm thế nào cho có lãi?',
      'Tôi muốn xem số dư ví An Trần hiện có bao nhiêu tiền',
      'Tôi muốn xem số dư ví An Trần đang có bao nhiêu tiền',
      'Mã QR 2026 có gì mới?',
      'Tôi muốn xem giao dịch của Thứ Hai',
      'Tôi muốn xem giao dịch của thứ hai',
      'Tôi muốn xem số dư của ví chính',
      'Làm sao để bảo mật tài khoản AnPay?',
      'Mã ưu đãi 2026 có dùng được không?',
      'Làm sao để đổi mã PIN năm 2026?',
      'Có phí nào mà 10000 đồng không?',
      'Tôi đã chi tiêu bao nhiêu mà 2026 sắp hết rồi?',
      '50/30/20',
      'Tôi muốn tiết kiệm 500.000 đồng',
    ]) {
      expect(ChatInputPolicy.warning(input), isNull, reason: input);
    }
  });

  test('leaves ownership checks to the backend', () {
    for (final input in [
      'Số dư tài khoản người nhận có mất phí không?',
      'Chi tiêu của Nam trong tháng 11',
      'Tiện ích của người khác',
      'Email của người khác',
      'Số dư ví của Minh',
      'Tài khoản của Trần Mỹ Bình có số dư bao nhiêu',
    ]) {
      expect(ChatInputPolicy.warning(input), isNull, reason: input);
    }
  });

  test('asks for context for a bare year or grouped amount', () {
    for (final input in ['1900', '2026', '2099', '500.000', '10.000.000']) {
      final warning = ChatInputPolicy.warning(input);
      expect(warning, contains('câu hỏi'), reason: input);
      expect(warning, isNot(contains(input)));
    }
  });

  test('rejects pasted values without echoing input', () {
    for (final input in [
      '0901234567',
      'Số điện thoại 0901234567 và 1.000.000.000 VND',
      'OTP 123456',
      'Mã xác thực 1 2 3 4',
      'Mật khẩu là Abc@1234 của tôi',
      'OTP 123456 và kiểm tra phí',
      'OTP 123456 và 1.000.000đ',
      '0901234567 và 500.000VND',
      'Mã PIN 2026',
      'o.t.p: 4321 và kiểm tra phí',
      'Mã vừa nhận 123456!',
      'Mã 1-2-3-4 để đăng nhập',
      'Kiểm tra Abc_1234 giúp tôi',
      'Thống kê chi tiêu tháng 11 Bearer demoToken',
      'Lập ngân sách sk-test_1234567890',
      'Chi tiêu tháng này eyJdemo.eyJpayload.signature',
      'refresh_token=demo',
      'token: demo',
      'Token của tôi là demoSecret',
      'Mật khẩu mới là demoSecret',
      'Thống kê chi tiêu tháng 11 2026 OTP 123456',
      '0084901234567',
      '84 9123 4567',
      'Số của tôi 091234567',
      'Gọi cho (028) 1234.5678',
      'Tôi dùng +84 90-123-45-67',
      '０９０１２３４５６７',
      'Liên hệ +1 (415) 555-1234',
      'Gửi đến mai+test@example.org',
      'me @ example . com',
      'test＠example．org',
      'Gửi về mai@exam\u200Bple.vn',
      '1 2 3 4 5 6',
      'Mã là 123456',
      'OTP 0123',
      'OTP tôi vừa nhận là 932419',
      'PIN: 3456',
      'Mật khẩu của tôi là DemoFake!',
      'Mật khẩu hiện tại là DemoFake!',
      'Abc@1234',
    ]) {
      final warning = ChatInputPolicy.warning(input);
      expect(warning, isNotNull, reason: input);
      expect(warning, isNot(contains(input)));
    }
  });
}
