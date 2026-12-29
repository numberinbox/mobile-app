import 'dart:convert';

import 'package:jmap_dart_client/jmap/account_id.dart';
import 'package:jmap_dart_client/jmap/core/capability/capability_identifier.dart';
import 'package:jmap_dart_client/jmap/core/id.dart';
import 'package:jmap_dart_client/jmap/core/utc_date.dart';
import 'package:jmap_dart_client/jmap/mail/calendar/attendance/calendar_event_attendance.dart';
import 'package:jmap_dart_client/jmap/mail/calendar/calendar_event.dart';
import 'package:jmap_dart_client/jmap/mail/calendar/properties/attendee/calendar_attendee.dart';
import 'package:jmap_dart_client/jmap/mail/calendar/properties/attendee/calendar_attendee_mail_to.dart';
import 'package:jmap_dart_client/jmap/mail/calendar/properties/attendee/calendar_attendee_name.dart';
import 'package:jmap_dart_client/jmap/mail/calendar/properties/attendee/calendar_attendee_participation_status.dart';
import 'package:jmap_dart_client/jmap/mail/calendar/properties/calendar_organizer.dart';
import 'package:jmap_dart_client/jmap/mail/calendar/properties/event_id.dart';
import 'package:jmap_dart_client/jmap/mail/calendar/properties/event_method.dart';
import 'package:jmap_dart_client/jmap/mail/calendar/properties/mail_address.dart';
import 'package:jmap_dart_client/jmap/mail/calendar/reply/calendar_event_accept_response.dart';
import 'package:jmap_dart_client/jmap/mail/calendar/reply/calendar_event_maybe_response.dart';
import 'package:jmap_dart_client/jmap/mail/calendar/reply/calendar_event_reject_response.dart';
import 'package:timezone/data/latest_all.dart' as zone_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:tmail_ui_user/features/email/data/network/calendar_event_api.dart';
import 'package:tmail_ui_user/features/email/domain/exceptions/calendar_event_exceptions.dart';
import 'package:tmail_ui_user/features/email/presentation/model/blob_calendar_event.dart';
import 'package:tmail_ui_user/features/numberinbox/calendar/calendar_client.dart';

/// The IETF calendar capability, which our mail server offers. The forks' own
/// calendar capability is James's.
final jmapCalendars = CapabilityIdentifier(Uri.parse('urn:ietf:params:jmap:calendars'));

/// Answers the mail fork's invite card from a standard JMAP calendar server,
/// with the models the card already draws.
class StalwartCalendarEventAPI implements CalendarEventAPI {
  StalwartCalendarEventAPI(this._client, this._login);

  final CalendarClient _client;
  final String? Function() _login;

  static bool _zonesLoaded = false;

  @override
  Future<List<BlobCalendarEvent>> parse(AccountId accountId, Set<Id> blobIds) async {
    final login = _login();
    if (login == null) throw NotParsableCalendarEventException();
    try {
      return [
        for (final blobId in blobIds) _blobEvent(blobId, await _client.parse(login, blobId.value)),
      ];
    } catch (_) {
      // The attachment is another party's: whatever is wrong with it, the card
      // says it could not be read.
      throw NotParsableCalendarEventException();
    }
  }

  @override
  Future<CalendarEventAcceptResponse> acceptEventInvitation(AccountId accountId, Set<Id> blobIds, String? language) async =>
      CalendarEventAcceptResponse(accountId, null, accepted: await _answer(blobIds, 'accepted'));

  @override
  Future<CalendarEventMaybeResponse> maybeEventInvitation(AccountId accountId, Set<Id> blobIds, String? language) async =>
      CalendarEventMaybeResponse(accountId, null, maybe: await _answer(blobIds, 'tentative'));

  @override
  Future<CalendarEventRejectResponse> rejectEventInvitation(AccountId accountId, Set<Id> blobIds, String? language) async =>
      CalendarEventRejectResponse(accountId, null, rejected: await _answer(blobIds, 'declined'));

  /// Taking a guest's proposed time is not supported.
  @override
  Future<CalendarEventAcceptResponse> acceptCounterEvent(AccountId accountId, Set<Id> blobIds) =>
      throw NotAcceptableCalendarEventException();

  Future<List<EventId>> _answer(Set<Id> blobIds, String status) async {
    final login = _login();
    if (login == null) throw CannotReplyCalendarEventException();
    try {
      final answered = <EventId>[];
      for (final blobId in blobIds) {
        final invite = (await _client.parse(login, blobId.value)).first;
        await _client.answer(login, invite, status);
        answered.add(EventId(invite.event['uid'] as String));
      }
      return answered;
    } on CalendarException {
      throw CannotReplyCalendarEventException();
    }
  }

  BlobCalendarEvent _blobEvent(Id blobId, List<CalendarInvite> invites) => BlobCalendarEvent(
        blobId: blobId,
        attendanceStatus: switch (invites.first.myStatus) {
          'accepted' => AttendanceStatus.accepted,
          'declined' => AttendanceStatus.rejected,
          'tentative' => AttendanceStatus.tentativelyAccepted,
          'needs-action' => AttendanceStatus.needsAction,
          _ => null,
        },
        calendarEventList: [for (final invite in invites) _event(invite)],
      );

  CalendarEvent _event(CalendarInvite invite) {
    final event = invite.event;
    final allDay = event['showWithoutTime'] == true;
    final start = _utc(event['start'] as String, allDay ? 'Etc/UTC' : event['timeZone'] as String?);
    final end = start.add(_length(event['duration'] as String? ?? (allDay ? 'P1D' : 'PT0S')));
    final participants = [
      for (final participant in (event['participants'] as Map? ?? const {}).values) participant as Map,
    ];
    final organizer = _address(event['organizerCalendarAddress']);
    final locations = (event['locations'] as Map?)?.values;
    var method = switch ('${event['method']}'.toLowerCase()) {
      'publish' => EventMethod.publish,
      'request' => EventMethod.request,
      'reply' => EventMethod.reply,
      'add' => EventMethod.add,
      'cancel' => EventMethod.cancel,
      'refresh' => EventMethod.refresh,
      'counter' => EventMethod.counter,
      'declinecounter' => EventMethod.declineCounter,
      _ => null,
    };
    // The card offers Yes, Maybe and No for these methods alone.
    final repliable = method == EventMethod.request || method == EventMethod.add || method == EventMethod.counter;
    if (repliable && !invite.canAnswer) method = EventMethod.publish;

    return CalendarEvent(
      eventId: EventId(event['uid'] as String? ?? ''),
      title: event['title'] as String?,
      description: _html(event['description'] as String?),
      location: locations == null || locations.isEmpty ? null : (locations.first as Map)['name'] as String?,
      startUtcDate: UTCDate(start),
      endUtcDate: UTCDate(end),
      timeZone: event['timeZone'] as String?,
      method: method,
      organizer: organizer == null
          ? null
          : CalendarOrganizer(
              name: participants.where((p) => _address(p['calendarAddress']) == organizer).firstOrNull?['name'] as String?,
              mailto: MailAddress(organizer),
            ),
      participants: [
        for (final participant in participants)
          if (_address(participant['calendarAddress']) case final address?)
            CalendarAttendee(
              name: participant['name'] is String ? CalendarAttendeeName(participant['name'] as String) : null,
              mailto: CalendarAttendeeMailTo(MailAddress(address)),
              participationStatus: participant['participationStatus'] is String
                  ? CalendarAttendeeParticipationStatus(participant['participationStatus'] as String)
                  : null,
            ),
      ],
    );
  }

  static String? _address(Object? value) =>
      value is String && value.toLowerCase().startsWith('mailto:') ? value.substring('mailto:'.length).toLowerCase() : null;

  /// The card shows the description as HTML; a JSCalendar one is plain text.
  static String? _html(String? text) =>
      text == null ? null : const HtmlEscape().convert(text).replaceAll('\n', '<br>');

  /// A JSCalendar time is the wall clock in [zone], or here when it names none.
  static DateTime _utc(String local, String? zone) {
    final time = DateTime.parse(local);
    if (zone == null) return time.toUtc();
    if (!_zonesLoaded) {
      zone_data.initializeTimeZones();
      _zonesLoaded = true;
    }
    final there = tz.TZDateTime(
      tz.getLocation(zone),
      time.year,
      time.month,
      time.day,
      time.hour,
      time.minute,
      time.second,
    );
    return DateTime.fromMillisecondsSinceEpoch(there.millisecondsSinceEpoch, isUtc: true);
  }

  static final _duration = RegExp(r'^P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$');

  static Duration _length(String duration) {
    final match = _duration.firstMatch(duration);
    if (match == null) throw const CalendarException('duration');
    int part(int group) => int.parse(match[group] ?? '0');
    return Duration(days: part(1) * 7 + part(2), hours: part(3), minutes: part(4), seconds: part(5));
  }
}
