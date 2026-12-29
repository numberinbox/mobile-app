import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tmail_ui_user/features/numberinbox/calendar/calendar_client.dart';

const me = '+12125550132@numberinbox.test';
const organizer = '+12125550131@numberinbox.test';
const auth = 'Basic secret';

/// A JMAP server that answers each method from [replies] and records requests.
class FakeJmap implements HttpClientAdapter {
  FakeJmap(this.replies);

  final Map<String, Object? Function(Map<String, dynamic> args)> replies;
  final requests = <RequestOptions>[];
  final calls = <(String, Map<String, dynamic>)>[];
  int status = 200;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? stream, Future<void>? cancel) async {
    requests.add(options);
    Object body;
    if (options.uri.path == '/jmap/session') {
      body = {
        'username': me,
        // A server behind a proxy may name another host.
        'apiUrl': 'http://elsewhere.example/jmap/',
        'primaryAccounts': {'urn:ietf:params:jmap:calendars': 'f'},
      };
    } else {
      final methods = (options.data as Map)['methodCalls'] as List;
      body = {
        'methodResponses': [
          for (final call in methods)
            () {
              final args = (call[1] as Map).cast<String, dynamic>();
              calls.add((call[0] as String, args));
              return [call[0], replies[call[0]]!(args), call[2]];
            }(),
        ],
      };
    }
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> calendars(Map<String, dynamic> _) => {
      'list': [
        {'id': 'x', 'isDefault': false},
        {'id': 'b', 'isDefault': true},
      ],
    };

Map<String, dynamic> invite({String method = 'request', String from = organizer, String to = me}) => {
      '@type': 'Event',
      'uid': 'u1',
      'method': method,
      'version': '2.0',
      'id': null,
      'calendarIds': null,
      'title': 'Invite',
      'start': '2027-01-08T15:00:00',
      'timeZone': 'Etc/UTC',
      'duration': 'PT1H',
      'organizerCalendarAddress': 'mailto:$from',
      'participants': {
        'o': {'calendarAddress': 'mailto:$from', 'participationStatus': 'accepted'},
        'g': {'calendarAddress': 'mailto:$to', 'participationStatus': 'needs-action'},
      },
    };

void main() {
  (CalendarClient, FakeJmap) client(Map<String, Object? Function(Map<String, dynamic>)> replies) {
    final server = FakeJmap(replies);
    return (CalendarClient(Dio()..httpClientAdapter = server, baseUrl: 'http://mail.test'), server);
  }

  test('lists events in a range, repeats expanded, on the configured server only', () async {
    final (calendar, server) = client({
      'CalendarEvent/query': (_) => {'ids': ['1', '2']},
      'CalendarEvent/get': (_) => {
            'list': [
              {
                'id': '1',
                'title': 'Call',
                'description': 'notes',
                'locations': {'1': {'name': 'Room 1'}},
                'start': '2027-01-05T10:00:00',
                'timeZone': 'Asia/Bangkok',
                'utcStart': '2027-01-05T03:00:00Z',
                'utcEnd': '2027-01-05T04:00:00Z',
                'baseEventId': 'd',
              },
              {
                'id': '2',
                'start': '2027-01-06T00:00:00',
                'showWithoutTime': true,
                'utcStart': '2027-01-06T00:00:00Z',
                'utcEnd': '2027-01-08T00:00:00Z',
              },
            ],
          },
    });

    final events = await calendar.events(auth, from: DateTime.utc(2027, 1, 1), to: DateTime.utc(2027, 2, 1));

    final query = server.calls.first.$2;
    expect(query['expandRecurrences'], true);
    expect(query['filter'], {'after': '2027-01-01T00:00:00', 'before': '2027-02-01T00:00:00'});
    expect(query['timeZone'], 'Etc/UTC');
    expect(query['accountId'], 'f');
    expect(server.requests.map((r) => r.uri.host).toSet(), {'mail.test'});
    expect(server.requests.every((r) => r.headers['Authorization'] == auth), true);

    final call = events.first;
    expect((call.title, call.notes, call.location), ('Call', 'notes', 'Room 1'));
    expect((call.start, call.end, call.allDay, call.repeats), (
      DateTime.utc(2027, 1, 5, 3),
      DateTime.utc(2027, 1, 5, 4),
      false,
      true,
    ));
    final days = events.last;
    expect((days.title, days.start, days.end, days.allDay, days.repeats), (
      '',
      DateTime.utc(2027, 1, 6),
      DateTime.utc(2027, 1, 8),
      true,
      false,
    ));
  });

  test('adds a timed event in UTC to the default calendar', () async {
    final (calendar, server) = client({
      'Calendar/get': calendars,
      'CalendarEvent/set': (_) => {'created': {'new': {'id': 'e'}}},
    });

    await calendar.add(auth, title: 'Lunch', start: DateTime.utc(2027, 1, 5, 5), end: DateTime.utc(2027, 1, 6, 6, 30), notes: 'bring cash');

    expect(server.calls.last.$2['create']['new'], {
      '@type': 'Event',
      'calendarIds': {'b': true},
      'title': 'Lunch',
      'description': 'bring cash',
      'start': '2027-01-05T05:00:00',
      'timeZone': 'Etc/UTC',
      'duration': 'P1DT1H30M',
    });
  });

  test('adds an all-day event without a time zone', () async {
    final (calendar, server) = client({
      'Calendar/get': calendars,
      'CalendarEvent/set': (_) => {'created': {'new': {'id': 'e'}}},
    });

    await calendar.add(auth, title: 'Holiday', start: DateTime(2027, 1, 6), end: DateTime(2027, 1, 8), allDay: true);

    expect(server.calls.last.$2['create']['new'], {
      '@type': 'Event',
      'calendarIds': {'b': true},
      'title': 'Holiday',
      'start': '2027-01-06T00:00:00',
      'duration': 'P2D',
      'showWithoutTime': true,
    });
  });

  test('a refused event is an error', () async {
    final (calendar, _) = client({
      'Calendar/get': calendars,
      'CalendarEvent/set': (_) => {'notCreated': {'new': {'type': 'overQuota'}}},
    });

    expect(
      () => calendar.add(auth, title: 't', start: DateTime.utc(2027), end: DateTime.utc(2027, 1, 1, 1)),
      throwsA(isA<CalendarException>().having((e) => e.reason, 'reason', 'overQuota')),
    );
  });

  test('a failed request says nothing about the login', () async {
    final (calendar, server) = client({});
    server.status = 401;

    await expectLater(
      calendar.events(auth, from: DateTime.utc(2027), to: DateTime.utc(2027, 2)),
      throwsA(isA<CalendarException>().having((e) => '$e', 'text', 'CalendarException(http 401)')),
    );
  });

  test('parses the invite in an attachment', () async {
    final (calendar, server) = client({
      'CalendarEvent/query': (_) => {'ids': <String>[]},
      'CalendarEvent/get': (_) => {'list': <Object>[]},
      'CalendarEvent/parse': (_) => {
            'parsed': {'blob': [invite()]},
          },
    });

    final parsed = await calendar.parse(auth, 'blob');

    expect(parsed.single.event['uid'], 'u1');
    expect(parsed.single.myStatus, 'needs-action');
    expect(parsed.single.canAnswer, true);
    expect(
      server.requests.map((r) => (r.data as Map?)?['using']).nonNulls.first,
      contains('urn:ietf:params:jmap:calendars:parse'),
    );
  });

  test('shows the answer the calendar holds, not the one that was sent', () async {
    final (calendar, _) = client({
      'CalendarEvent/parse': (_) => {
            'parsed': {'blob': [invite()]},
          },
      'CalendarEvent/query': (_) => {'ids': ['e']},
      'CalendarEvent/get': (_) => {
            'list': [
              {
                'id': 'e',
                'organizerCalendarAddress': 'mailto:$organizer',
                'participants': {
                  'g': {'calendarAddress': 'mailto:$me', 'participationStatus': 'accepted'},
                },
              },
            ],
          },
    });

    expect((await calendar.parse(auth, 'blob')).single.myStatus, 'accepted');
  });

  test('only an invitation that names me, from someone else, can be answered', () async {
    for (final event in [
      invite(method: 'reply'),
      invite(to: 'other@numberinbox.test'),
      // Answering this would make the server invite every guest.
      invite(from: me),
    ]) {
      final (calendar, server) = client({
        'CalendarEvent/parse': (_) => {
              'parsed': {'blob': [event]},
            },
      });

      final parsed = (await calendar.parse(auth, 'blob')).single;

      expect(parsed.canAnswer, false);
      await expectLater(calendar.answer(auth, parsed, 'accepted'), throwsA(isA<CalendarException>()));
      expect(server.calls.map((c) => c.$1), ['CalendarEvent/parse']);
    }
  });

  test('an event not yet in the calendar is added with the answer', () async {
    final (calendar, server) = client({
      'CalendarEvent/parse': (_) => {
            'parsed': {'blob': [invite()]},
          },
      'CalendarEvent/query': (_) => {'ids': <String>[]},
      'CalendarEvent/get': (_) => {'list': <Object>[]},
      'Calendar/get': calendars,
      'CalendarEvent/set': (_) => {'created': {'new': {'id': 'e'}}},
    });

    await calendar.answer(auth, (await calendar.parse(auth, 'blob')).single, 'tentative');

    final set = server.calls.last.$2;
    final created = set['create']['new'] as Map;
    expect(set['sendSchedulingMessages'], true);
    expect(created['calendarIds'], {'b': true});
    expect(created['participants']['g']['participationStatus'], 'tentative');
    expect(created.keys, isNot(anyOf(contains('method'), contains('version'), contains('id'))));
  });

  test('an event already there only gets my answer changed', () async {
    final (calendar, server) = client({
      'CalendarEvent/parse': (_) => {
            'parsed': {'blob': [invite()]},
          },
      'CalendarEvent/query': (_) => {'ids': ['e']},
      'CalendarEvent/get': (_) => {
            'list': [
              {
                'id': 'e',
                'organizerCalendarAddress': 'mailto:$organizer',
                'participants': {
                  'a/b': {'calendarAddress': 'mailto:${me.toUpperCase()}'},
                },
              },
            ],
          },
      'CalendarEvent/set': (_) => {'updated': {'e': null}},
    });

    await calendar.answer(auth, (await calendar.parse(auth, 'blob')).single, 'declined');

    final set = server.calls.last.$2;
    expect(set['sendSchedulingMessages'], true);
    expect(set['update'], {'e': {'participants/a~1b/participationStatus': 'declined'}});
  });

  test('an invite cannot change an event someone else organizes under its uid', () async {
    for (final theirs in ['mailto:$me', 'mailto:other@numberinbox.test']) {
      final (calendar, server) = client({
        'CalendarEvent/parse': (_) => {
              'parsed': {'blob': [invite()]},
            },
        'CalendarEvent/query': (_) => {'ids': ['e']},
        'CalendarEvent/get': (_) => {
              'list': [
                {
                  'id': 'e',
                  'organizerCalendarAddress': theirs,
                  'participants': {
                    'g': {'calendarAddress': 'mailto:$me', 'participationStatus': 'accepted'},
                  },
                },
              ],
            },
      });

      final parsed = (await calendar.parse(auth, 'blob')).single;

      expect(parsed.myStatus, 'needs-action');
      await expectLater(calendar.answer(auth, parsed, 'declined'), throwsA(isA<CalendarException>()));
      expect(server.calls.map((c) => c.$1), isNot(contains('CalendarEvent/set')));
    }
  });
}
