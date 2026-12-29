import 'package:flutter_test/flutter_test.dart';
import 'package:jmap_dart_client/jmap/account_id.dart';
import 'package:jmap_dart_client/jmap/core/id.dart';
import 'package:jmap_dart_client/jmap/mail/calendar/attendance/calendar_event_attendance.dart';
import 'package:jmap_dart_client/jmap/mail/calendar/properties/event_method.dart';
import 'package:tmail_ui_user/features/email/domain/exceptions/calendar_event_exceptions.dart';
import 'package:tmail_ui_user/features/email/presentation/extensions/calendar_event_extension.dart';
import 'package:tmail_ui_user/features/numberinbox/calendar/calendar_client.dart';
import 'package:tmail_ui_user/features/numberinbox/calendar/stalwart_calendar_event_api.dart';

const me = '+12125550132@numberinbox.test';
const organizer = '+12125550131@numberinbox.test';
final account = AccountId(Id('f'));

class FakeClient implements CalendarClient {
  Map<String, dynamic> event = {};
  Object? error;
  final answers = <(String, String)>[];

  @override
  Future<List<CalendarInvite>> parse(String authorization, String blobId) async {
    if (error case final error?) throw error;
    return [CalendarInvite(event, me)];
  }

  @override
  Future<void> answer(String authorization, CalendarInvite invite, String status) async {
    if (error case final error?) throw error;
    answers.add((authorization, status));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, dynamic> invite() => {
      'uid': 'u1',
      'method': 'request',
      'title': 'Review',
      'description': 'bring <b>notes</b>\nand & snacks',
      'locations': {'1': {'name': 'Room 1'}},
      'start': '2027-01-08T15:00:00',
      'timeZone': 'Asia/Bangkok',
      'duration': 'P1DT1H30M',
      'organizerCalendarAddress': 'mailto:$organizer',
      'participants': {
        'o': {'calendarAddress': 'mailto:$organizer', 'name': 'Asha', 'participationStatus': 'accepted', 'roles': {'owner': true}},
        'g': {'calendarAddress': 'mailto:$me', 'participationStatus': 'tentative', 'roles': {'attendee': true}},
      },
    };

void main() {
  late FakeClient client;
  late StalwartCalendarEventAPI api;
  String? login;

  setUp(() {
    client = FakeClient()..event = invite();
    login = 'Basic me';
    api = StalwartCalendarEventAPI(client, () => login);
  });

  test('gives the invite card what it shows', () async {
    final parsed = (await api.parse(account, {Id('blob')})).single;
    final event = parsed.calendarEventList.single;

    expect(parsed.blobId, Id('blob'));
    expect(parsed.attendanceStatus, AttendanceStatus.tentativelyAccepted);
    expect((event.eventId!.id, event.title, event.location, event.method), ('u1', 'Review', 'Room 1', EventMethod.request));
    expect(event.startUtcDate!.value, DateTime.utc(2027, 1, 8, 8));
    expect(event.endUtcDate!.value, DateTime.utc(2027, 1, 9, 9, 30));
    expect((event.organizer!.name, event.organizer!.mailto!.value), ('Asha', organizer));
    expect(event.participants!.map((p) => p.mailto!.mailAddress.value), [organizer, me]);
    expect(event.isDisplayedEventReplyActionAddresses({me}), true);
  });

  test('the description is text, never markup', () async {
    final event = (await api.parse(account, {Id('blob')})).single.calendarEventList.single;

    expect(event.description, 'bring &lt;b&gt;notes&lt;&#47;b&gt;<br>and &amp; snacks');
  });

  test('an all-day invite is whole UTC days', () async {
    client.event = invite()
      ..['showWithoutTime'] = true
      ..['start'] = '2027-01-08T00:00:00'
      ..['duration'] = 'P2D'
      ..remove('timeZone');

    final event = (await api.parse(account, {Id('blob')})).single.calendarEventList.single;

    expect(event.startUtcDate!.value, DateTime.utc(2027, 1, 8));
    expect(event.endUtcDate!.value, DateTime.utc(2027, 1, 10));
    expect(event.isAllDayEvent, true);
  });

  test('no buttons on an invite that cannot be answered', () async {
    client.event = invite()..['organizerCalendarAddress'] = 'mailto:$me';

    final event = (await api.parse(account, {Id('blob')})).single.calendarEventList.single;

    expect(event.isDisplayedEventReplyActionAddresses({me}), false);
  });

  test('a cancellation stays a cancellation', () async {
    client.event = invite()..['method'] = 'cancel';

    final event = (await api.parse(account, {Id('blob')})).single.calendarEventList.single;

    expect(event.method, EventMethod.cancel);
  });

  test('a time zone nobody knows is not guessed', () async {
    client.event = invite()..['timeZone'] = 'Nowhere/At_all';

    await expectLater(api.parse(account, {Id('blob')}), throwsA(isA<NotParsableCalendarEventException>()));
  });

  test('each answer goes to the server', () async {
    final accepted = await api.acceptEventInvitation(account, {Id('blob')}, null);
    final maybe = await api.maybeEventInvitation(account, {Id('blob')}, null);
    final rejected = await api.rejectEventInvitation(account, {Id('blob')}, null);

    expect(client.answers, [('Basic me', 'accepted'), ('Basic me', 'tentative'), ('Basic me', 'declined')]);
    expect(accepted.accepted, hasLength(1));
    expect(maybe.maybe, hasLength(1));
    expect(rejected.rejected, hasLength(1));
  });

  test('a refused answer is the card\'s own error', () async {
    client.error = const CalendarException('forbidden');

    await expectLater(api.acceptEventInvitation(account, {Id('blob')}, null), throwsA(isA<CannotReplyCalendarEventException>()));
  });

  test('signed out, nothing is sent', () async {
    login = null;

    await expectLater(api.acceptEventInvitation(account, {Id('blob')}, null), throwsA(isA<CannotReplyCalendarEventException>()));
    expect(client.answers, isEmpty);
  });
}
