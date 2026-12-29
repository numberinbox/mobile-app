import 'package:dio/dio.dart';

/// A short-lived pass the chat server exchanges for a chat session.
class ChatPass {
  const ChatPass({required this.homeserverUrl, required this.token});

  final Uri homeserverUrl;
  final String token;
}

/// Swaps the mailbox login for a chat pass, so one phone code signs in to both.
class ChatPassClient {
  const ChatPassClient(this._dio);

  final Dio _dio;

  /// [authorization] is the `Basic` header the mailbox itself uses.
  Future<ChatPass> request(String authorization) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/v1/chat/pass',
      options: Options(headers: {'Authorization': authorization}),
    );
    final data = response.data!;
    return ChatPass(
      homeserverUrl: Uri.parse(data['homeserverUrl'] as String),
      token: data['token'] as String,
    );
  }
}
