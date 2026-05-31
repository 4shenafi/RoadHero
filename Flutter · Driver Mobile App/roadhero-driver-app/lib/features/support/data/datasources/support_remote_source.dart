import 'package:dio/dio.dart';
import '../../../../core/error/exceptions.dart';
import '../models/support_models.dart';

class SupportRemoteSource {
  final Dio dio;
  SupportRemoteSource(this.dio);

  Future<List<SupportThread>> getThreads() async {
    try {
      final r = await dio.get('support/threads');
      final data = r.data['data'] ?? r.data;
      final List items = data is List ? data : (data['results'] ?? []);
      return items.map((e) => SupportThread.fromJson(e)).toList();
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<SupportThread> createThread({
    required String subject,
    required String threadType,
    int? relatedRequestId,
    required String initialMessage,
  }) async {
    try {
      final r = await dio.post('support/threads', data: {
        'subject': subject,
        'thread_type': threadType,
        if (relatedRequestId != null) 'related_request_id': relatedRequestId,
        'message': initialMessage,
      });
      return SupportThread.fromJson(r.data['data'] ?? r.data);
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<List<SupportMessage>> getMessages(int threadId) async {
    try {
      final r = await dio.get('support/threads/$threadId/messages');
      final data = r.data['data'] ?? r.data;
      final List items = data is List ? data : (data['results'] ?? []);
      return items.map((e) => SupportMessage.fromJson(e)).toList();
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<SupportMessage> sendMessage(int threadId, String content) async {
    try {
      final r = await dio.post('support/threads/$threadId/messages', data: {
        'content': content,
      });
      return SupportMessage.fromJson(r.data['data'] ?? r.data);
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  ServerException _err(DioException e) {
    String msg = 'Request failed. Please try again.';
    if (e.response?.data is Map) {
      msg = e.response?.data['message'] ?? msg;
    }
    return ServerException(msg, statusCode: e.response?.statusCode);
  }
}
