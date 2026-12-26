import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:tmail_ui_user/features/numberinbox/chat_pass_client.dart';

void main() {
  const login = 'Basic bG9naW46c2VjcmV0';
  late DioAdapter adapter;
  late ChatPassClient client;

  setUp(() {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:18080'));
    adapter = DioAdapter(dio: dio, matcher: const FullHttpRequestMatcher());
    client = ChatPassClient(dio);
  });

  void reply(int status, Object? body) => adapter.onPost(
    '/v1/chat/pass',
    (server) => server.reply(status, body),
    headers: {'Authorization': login},
  );

  test('sends the mailbox login and reads the server and pass', () async {
    reply(200, {'homeserverUrl': 'https://chat.numberinbox.test', 'token': 't'});

    final pass = await client.request(login);

    expect(pass.homeserverUrl, Uri.parse('https://chat.numberinbox.test'));
    expect(pass.token, 't');
  });

  for (final status in [401, 404, 409]) {
    test('a $status fails with that status', () async {
      reply(status, {'error': 'refused'});

      await expectLater(
        client.request(login),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'status',
            status,
          ),
        ),
      );
    });
  }

  test('a server that does not answer fails', () async {
    adapter.onPost(
      '/v1/chat/pass',
      (server) => server.throws(
        0,
        DioException.connectionTimeout(
          timeout: const Duration(seconds: 15),
          requestOptions: RequestOptions(path: '/v1/chat/pass'),
        ),
      ),
      headers: {'Authorization': login},
    );

    await expectLater(client.request(login), throwsA(isA<DioException>()));
  });

  test('an incomplete answer fails instead of giving a half pass', () async {
    reply(200, {'homeserverUrl': 'https://chat.numberinbox.test'});

    await expectLater(client.request(login), throwsA(isA<TypeError>()));
  });
}
