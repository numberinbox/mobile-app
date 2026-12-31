import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jmap_dart_client/jmap/core/id.dart';
import 'package:jmap_dart_client/jmap/core/utc_date.dart';
import 'package:jmap_dart_client/jmap/mail/email/email.dart';
import 'package:model/email/presentation_email.dart';
import 'package:tmail_ui_user/features/numberinbox/calendar/calendar_client.dart';
import 'package:tmail_ui_user/features/numberinbox/task_link.dart';

import 'calendar/calendar_client_test.dart' show FakeJmap, auth;

final email = PresentationEmail(
  id: EmailId(Id('abc')),
  subject: 'Invoice 42',
  messageId: MessageIdsHeaderValue({'m1+a@example.com'}),
  receivedAt: UTCDate(DateTime.utc(2027, 1, 5, 8)),
);

/// A mailbox holding [emails] by id, each with its Message-ID.
FakeJmap mailbox(Map<String, String> emails) => FakeJmap({
      'Email/get': (args) {
        final ids = args['ids'] as List? ?? emails.keys.toList();
        return {
          'list': [
            for (final id in ids)
              if (emails[id] case final messageId?)
                {
                  'id': id,
                  'messageId': [messageId],
                },
          ],
        };
      },
      'Email/query': (_) => {'ids': emails.keys.toList()},
    });

Future<String?> find(FakeJmap server, String link) =>
    findEmail(CalendarClient(Dio()..httpClientAdapter = server, baseUrl: 'http://mail.test'), auth, link);

void main() {
  tearDown(() => hostMakeTask = null);

  test('makes a task from the subject, linked to the email', () {
    final made = <(String, String)>[];
    hostMakeTask = (title, link) => made.add((title, link));

    makeTaskFrom(email);

    expect(made, [('Invoice 42', emailTaskLink(email))]);
    final link = Uri.parse(made.single.$2);
    expect(link.scheme, 'numberinbox');
    expect(link.pathSegments, ['email', 'abc']);
    expect(link.queryParameters, {'mid': 'm1+a@example.com', 'at': '2027-01-05T08:00:00.000Z'});
  });

  test('finds the email by its id', () async {
    final server = mailbox({'abc': 'm1+a@example.com'});

    expect(await find(server, emailTaskLink(email)), 'abc');
    expect([for (final (method, _) in server.calls) method], ['Email/get']);
  });

  test('finds it under a new id when threads were merged', () async {
    final server = mailbox({'other': 'x@example.com', 'new': 'm1+a@example.com'});

    expect(await find(server, emailTaskLink(email)), 'new');
    expect(server.calls[1].$2['filter'], {'after': '2027-01-05T07:59:59Z', 'before': '2027-01-05T08:00:01Z'});
  });

  test('does not take another email for it', () async {
    expect(await find(mailbox({'abc': 'x@example.com'}), emailTaskLink(email)), isNull);
  });

  test('says when it is gone', () async {
    expect(await find(mailbox({}), emailTaskLink(email)), isNull);
  });

  test('finds an email without a Message-ID by its id alone', () async {
    final link = emailTaskLink(PresentationEmail(id: EmailId(Id('abc'))));

    expect(await find(mailbox({'abc': 'x@example.com'}), link), 'abc');
    expect(await find(mailbox({}), link), isNull);
  });

  test('asks the server nothing about a link of another kind', () async {
    final server = mailbox({'abc': 'x@example.com'});

    expect(await find(server, 'https://example.com/email/abc'), isNull);
    expect(await find(server, 'matrix:roomid/a/e/b'), isNull);
    expect(server.requests, isEmpty);
  });
}
