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

  test('leaves out tasks, which share the calendar with events', () async {
    final (calendar, server) = client({
      'CalendarEvent/query': (_) => {'ids': ['1', '2']},
      'CalendarEvent/get': (_) => {
            'list': [
              {'@type': 'Task', 'id': '1', 'title': 'Buy milk', 'due': '2027-01-05T10:00:00'},
              {
                '@type': 'Event',
                'id': '2',
                'title': 'Call',
                'utcStart': '2027-01-05T03:00:00Z',
                'utcEnd': '2027-01-05T04:00:00Z',
              },
            ],
          },
    });

    final events = await calendar.events(auth, from: DateTime.utc(2027, 1, 1), to: DateTime.utc(2027, 2, 1));

    expect(events.map((e) => e.title), ['Call']);
    expect(server.calls.last.$2['properties'], contains('@type'));
  });

  group('reminders', () {
    Map<String, Object?> alert(String offset, {String relativeTo = 'start'}) => {
          '@type': 'Alert',
          'trigger': {'@type': 'OffsetTrigger', 'offset': offset, 'relativeTo': relativeTo},
          'action': 'display',
        };
    Map<String, Object?> saved(String offset) => {'reminder': alert(offset)};

    Future<Duration?> read(Object? alerts) async {
      final (calendar, server) = client({
        'CalendarEvent/query': (_) => {'ids': ['1']},
        'CalendarEvent/get': (_) => {
              'list': [
                {'id': '1', 'utcStart': '2027-01-05T03:00:00Z', 'utcEnd': '2027-01-05T04:00:00Z', 'alerts': alerts},
              ],
            },
      });
      final entry = (await calendar.events(auth, from: DateTime.utc(2027), to: DateTime.utc(2028))).single;
      expect(server.calls.last.$2['properties'], contains('alerts'));
      return entry.reminder;
    }

    test('are read as the time from the start', () async {
      for (final (offset, expected) in [
        ('-PT10M', const Duration(minutes: -10)),
        ('PT0S', Duration.zero),
        ('PT9H', const Duration(hours: 9)),
        ('-P1D', const Duration(days: -1)),
        ('-P1DT2H30M', -const Duration(days: 1, hours: 2, minutes: 30)),
        ('-P1W', const Duration(days: -7)),
      ]) {
        expect(await read({'a': alert(offset)}), expected, reason: offset);
      }
    });

    test('that cannot be shown are passed over', () async {
      expect(await read(null), isNull);
      expect(
        await read({
          'a': alert('-PT5M', relativeTo: 'end'),
          'b': {'trigger': {'@type': 'AbsoluteTrigger', 'when': '2027-01-05T00:00:00Z'}},
          'c': alert('nonsense'),
        }),
        isNull,
      );
      expect(await read({'a': alert('-PT5M', relativeTo: 'end'), 'b': alert('-PT30M')}), const Duration(minutes: -30));
    });

    test('are saved with a new event', () async {
      for (final (reminder, expected) in [
        (const Duration(minutes: -10), saved('-PT10M')),
        (Duration.zero, saved('PT0S')),
        (const Duration(hours: 9), saved('PT9H')),
        (null, null),
      ]) {
        final (calendar, server) = client({
          'Calendar/get': calendars,
          'CalendarEvent/set': (_) => {'created': {'new': {'id': 'e'}}},
        });
        await calendar.add(auth,
            title: 't', start: DateTime.utc(2027), end: DateTime.utc(2027, 1, 1, 1), reminder: reminder);
        expect(server.calls.last.$2['create']['new']['alerts'], expected);
      }
    });

    test('change or go only when asked', () async {
      final (calendar, server) = client({
        'CalendarEvent/set': (_) => {'updated': {'e': null}},
      });
      Object? patch() => server.calls.last.$2['update']['e'];

      await calendar.update(auth, 'e', title: 'x');
      expect(patch(), {'title': 'x'});
      await calendar.update(auth, 'e', reminder: (offset: const Duration(hours: -1)));
      expect(patch(), {'alerts': saved('-PT1H')});
      await calendar.update(auth, 'e', reminder: (offset: null));
      expect(patch(), {'alerts': null});
    });

    /// The patch for an answer to a meeting in the calendar.
    Future<Map> answered(String status, {String was = 'needs-action', Object? alerts, bool allDay = false}) async {
      final (calendar, server) = client({
        'CalendarEvent/get': (_) => {
              'list': [
                {
                  'id': 'e',
                  'organizerCalendarAddress': 'mailto:$organizer',
                  'alerts': alerts,
                  'showWithoutTime': allDay,
                  'participants': {
                    'g': {'calendarAddress': 'mailto:$me', 'participationStatus': was},
                  },
                },
              ],
            },
        'CalendarEvent/set': (_) => {'updated': {'e': null}},
      });
      await calendar.respond(auth, 'e', status);
      expect(server.calls.first.$2['properties'], containsAll(['alerts', 'showWithoutTime']));
      return server.calls.last.$2['update']['e'] as Map;
    }

    test('start ten minutes before a meeting I say Yes or Maybe to', () async {
      for (final status in ['accepted', 'tentative']) {
        expect((await answered(status))['alerts'], saved('-PT10M'));
        expect((await answered(status, was: 'declined'))['alerts'], saved('-PT10M'));
      }
    });

    test('are otherwise left as they are by an answer', () async {
      expect(await answered('declined'), isNot(contains('alerts')));
      // Taken off by me, then the answer changed.
      expect(await answered('tentative', was: 'accepted'), isNot(contains('alerts')));
      expect(await answered('accepted', alerts: {'a': alert('-P1D')}), isNot(contains('alerts')));
      expect(await answered('accepted', allDay: true), isNot(contains('alerts')));
    });

    test('are set on an invitation accepted from mail', () async {
      for (final (status, event, expected) in [
        ('accepted', invite(), saved('-PT10M')),
        ('declined', invite(), null),
        ('accepted', {...invite(), 'showWithoutTime': true}, null),
        ('accepted', {...invite(), 'alerts': {'a': alert('-PT5M')}}, {'a': alert('-PT5M')}),
      ]) {
        final (calendar, server) = client({
          'CalendarEvent/parse': (_) => {
                'parsed': {'blob': [event]},
              },
          'CalendarEvent/query': (_) => {'ids': <String>[]},
          'CalendarEvent/get': (_) => {'list': <Object>[]},
          'Calendar/get': calendars,
          'CalendarEvent/set': (_) => {'created': {'new': {'id': 'e'}}},
        });
        await calendar.answer(auth, (await calendar.parse(auth, 'blob')).single, status);
        expect(server.calls.last.$2['create']['new']['alerts'], expected, reason: status);
      }
    });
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

  test('asks who a login is once', () async {
    final (calendar, server) = client({
      'CalendarEvent/set': (_) => {'destroyed': ['e']},
    });
    int sessions() => server.requests.where((r) => r.uri.path == '/jmap/session').length;

    await calendar.delete(auth, 'e');
    await calendar.delete(auth, 'e');
    expect(sessions(), 1);

    await calendar.delete('Basic other', 'e');
    expect(sessions(), 2);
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

  group('events say what can be done with them', () {
    Future<CalendarEntry> one(Map<String, Object?> event) async {
      final (calendar, server) = client({
        'CalendarEvent/query': (_) => {'ids': ['1']},
        'CalendarEvent/get': (_) => {
              'list': [
                {'id': '1', 'utcStart': '2027-01-05T03:00:00Z', 'utcEnd': '2027-01-05T04:00:00Z', ...event},
              ],
            },
      });
      final entry = (await calendar.events(auth, from: DateTime.utc(2027), to: DateTime.utc(2028))).single;
      expect(server.calls.last.$2['properties'],
          containsAll(['isOrigin', 'participants', 'organizerCalendarAddress', 'status']));
      return entry;
    }

    Map<String, Object?> guests(String mine) => {
          'o': {'calendarAddress': 'mailto:$organizer', 'participationStatus': 'accepted'},
          'g': {'calendarAddress': 'mailto:$me', 'participationStatus': mine},
        };

    test('my own event, by the id of its series', () async {
      final entry = await one({'isOrigin': true, 'baseEventId': 'base'});
      expect((entry.seriesId, entry.mine, entry.answer, entry.hasGuests, entry.cancelled),
          ('base', true, null, false, false));
    });

    test("someone else's meeting, with my answer", () async {
      final entry = await one({
        'isOrigin': false,
        'organizerCalendarAddress': 'mailto:$organizer',
        'participants': guests('declined'),
      });
      expect((entry.seriesId, entry.mine, entry.answer, entry.hasGuests), ('1', false, 'declined', true));
    });

    test('my meeting has guests and no answer of mine', () async {
      final entry = await one({
        'isOrigin': true,
        'organizerCalendarAddress': 'mailto:$me',
        'participants': guests('accepted'),
      });
      expect((entry.mine, entry.answer, entry.hasGuests), (true, null, true));
    });

    test('a cancelled meeting', () async {
      expect((await one({'status': 'cancelled'})).cancelled, true);
    });

    test('an event that does not say it is mine cannot be changed', () async {
      expect((await one({})).mine, false);
    });
  });

  group('changing an event', () {
    (CalendarClient, FakeJmap) saved() => client({
          'CalendarEvent/set': (_) => {'updated': {'e': null}},
        });

    Object? patch(FakeJmap server) => server.calls.single.$2['update']['e'];

    test('sends only what changed', () async {
      final (calendar, server) = saved();
      await calendar.update(auth, 'e', title: 'Dinner');
      expect(patch(server), {'title': 'Dinner'});
      expect(server.calls.single.$2['sendSchedulingMessages'], true);
    });

    test('empties the notes', () async {
      final (calendar, server) = saved();
      await calendar.update(auth, 'e', notes: '');
      expect(patch(server), {'description': ''});
    });

    test('sends new times in UTC', () async {
      final (calendar, server) = saved();
      await calendar.update(auth, 'e',
          times: (start: DateTime.utc(2027, 1, 5, 9), end: DateTime.utc(2027, 1, 5, 9, 30), allDay: false));
      expect(patch(server), {
        'start': '2027-01-05T09:00:00',
        'timeZone': 'Etc/UTC',
        'duration': 'PT30M',
        'showWithoutTime': false,
      });
    });

    test('makes it last all day, without a time zone', () async {
      final (calendar, server) = saved();
      await calendar.update(auth, 'e',
          times: (start: DateTime(2027, 1, 5), end: DateTime(2027, 1, 7), allDay: true));
      expect(patch(server), {
        'start': '2027-01-05T00:00:00',
        'timeZone': null,
        'duration': 'P2D',
        'showWithoutTime': true,
      });
    });

    test('asks for nothing when nothing changed', () async {
      final (calendar, server) = saved();
      await calendar.update(auth, 'e');
      expect(server.requests, isEmpty);
    });

    test('a refused change is an error', () async {
      final (calendar, _) = client({
        'CalendarEvent/set': (_) => {'notUpdated': {'e': {'type': 'forbidden'}}},
      });
      await expectLater(calendar.update(auth, 'e', title: 'x'),
          throwsA(isA<CalendarException>().having((e) => e.reason, 'reason', 'forbidden')));
    });
  });

  test('removes an event and tells the others', () async {
    final (calendar, server) = client({
      'CalendarEvent/set': (_) => {'destroyed': ['base']},
    });
    await calendar.delete(auth, 'base');
    expect(server.calls.single.$2['destroy'], ['base']);
    expect(server.calls.single.$2['sendSchedulingMessages'], true);
  });

  test('a refused removal is an error', () async {
    final (calendar, _) = client({
      'CalendarEvent/set': (_) => {'notDestroyed': {'e': {'type': 'notFound'}}},
    });
    await expectLater(calendar.delete(auth, 'e'),
        throwsA(isA<CalendarException>().having((e) => e.reason, 'reason', 'notFound')));
  });

  group('answering from the calendar', () {
    (CalendarClient, FakeJmap) stored(Map<String, Object?> event) => client({
          'CalendarEvent/get': (_) => {'list': [{'id': 'e', ...event}]},
          'CalendarEvent/set': (_) => {'updated': {'e': null}},
        });

    final theirs = {
      'isOrigin': false,
      'organizerCalendarAddress': 'mailto:$organizer',
      'participants': {
        'o': {'calendarAddress': 'mailto:$organizer'},
        'g': {'calendarAddress': 'mailto:$me', 'participationStatus': 'accepted'},
      },
    };

    test('changes my answer alone and tells the organizer', () async {
      final (calendar, server) = stored(theirs);
      await calendar.respond(auth, 'e', 'declined');
      expect(server.calls.first.$2['ids'], ['e']);
      expect(server.calls.last.$2['update'], {'e': {'participants/g/participationStatus': 'declined'}});
      expect(server.calls.last.$2['sendSchedulingMessages'], true);
    });

    test('refuses when I am not a guest, or the meeting is mine', () async {
      for (final event in [
        <String, Object?>{},
        {...theirs, 'participants': {'o': {'calendarAddress': 'mailto:$organizer'}}},
        {...theirs, 'isOrigin': true},
        {...theirs, 'organizerCalendarAddress': 'mailto:$me'},
      ]) {
        final (calendar, server) = stored(event);
        await expectLater(calendar.respond(auth, 'e', 'declined'), throwsA(isA<CalendarException>()));
        expect(server.calls.map((call) => call.$1), isNot(contains('CalendarEvent/set')));
      }
    });
  });
}
