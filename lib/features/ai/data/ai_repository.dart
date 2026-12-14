import 'package:app_do_an/core/network/api_client.dart';
import 'package:app_do_an/core/network/api_exception.dart';
import 'package:dio/dio.dart';

class AiRepository {
  final ApiClient _apiClient;

  AiRepository(this._apiClient);

  Future<String> chat(String message) async {
    try {
      final response = await _apiClient.dio.post(
        '/ai/chat',
        data: {'message': message},
      );

      final envelope = response.data;
      if (envelope is Map && envelope['success'] == true) {
        final data = envelope['data'];
        final reply = data is Map ? data['reply'] : null;
        if (reply is String && reply.isNotEmpty) return reply;
      }
      throw const ApiException(
        code: 'AI_INVALID_RESPONSE',
        message: 'Trợ lý chưa trả lời được. Vui lòng thử lại.',
      );
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      final message = switch (status) {
        400 => 'Tin nhắn không hợp lệ hoặc dài hơn 4.000 ký tự.',
        401 => 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        _ => 'Trợ lý tạm thời chưa trả lời được. Vui lòng thử lại sau.',
      };
      throw ApiException(
        code: 'AI_REQUEST_FAILED',
        message: message,
        statusCode: status,
      );
    }
  }
}
