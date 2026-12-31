import 'package:dio/dio.dart';
import 'package:tmail_ui_user/main/utils/app_config.dart';

const _core = 'urn:ietf:params:jmap:core';
const _calendars = 'urn:ietf:params:jmap:calendars';
const _parse = 'urn:ietf:params:jmap:calendars:parse';

/// Only [reason] is carried: an HTTP status or the server's error type. The
/// request, which holds the mailbox login, must never reach a log.
class CalendarException implements Exception {
  const CalendarException(this.reason);

  final String reason;

  @override
  String toString() => 'CalendarException($reason)';
}

/// An event read from a mail attachment.
class CalendarInvite {
  const CalendarInvite(this.event, this.address, {this.storedStatus});

  /// My answer on the calendar's copy, when it has one.
  final String? storedStatus;

  /// JSCalendar, as the server parsed it.
  final Map<String, dynamic> event;

  /// The signed-in mailbox.
  final String address;

  /// The key of [address] among [participants].
  static String? keyOf(Object? participants, String address) {
    if (participants is! Map) return null;
    final mine = 'mailto:${address.toLowerCase()}';
    for (final entry in participants.entries) {
      final participant = entry.value;
      if (participant is Map && '${participant['calendarAddress']}'.toLowerCase() == mine) {
        return entry.key as String;
      }
    }
    return null;
  }

  String? get myStatus {
    if (storedStatus case final status?) return status;
    final key = keyOf(event['participants'], address);
    return key == null ? null : event['participants'][key]['participationStatus'] as String?;
  }

  /// A request from someone else that names me. Answering one that claims to be
  /// my own would make the server send invitations to all its guests.
  bool get canAnswer =>
      event['uid'] is String &&
      '${event['method']}'.toLowerCase() == 'request' &&
      keyOf(event['participants'], address) != null &&
      '${event['organizerCalendarAddress']}'.toLowerCase() != 'mailto:${address.toLowerCase()}';
}

typedef _Session = ({String account, String address, Uri api});

/// The signed-in mailbox's calendar on the mail server, over JMAP.
///
/// Every method takes the `Basic` header the mailbox itself uses.
class CalendarClient {
  CalendarClient(this._dio, {String? baseUrl}) : _base = Uri.parse(baseUrl ?? AppConfig.jmapBaseUrl);

  final Dio _dio;
  final Uri _base;

  /// The session of the login it last served.
  ({String login, _Session session})? _known;

  /// Ten minutes before a meeting I say I may attend, in place of any reminder.
  static const _beforeMeetings = {
    'reminder': {
      '@type': 'Alert',
      'trigger': {'@type': 'OffsetTrigger', 'offset': '-PT10M', 'relativeTo': 'start'},
      'action': 'display',
    },
  };

  /// Whether answering [status] to [event] is the moment to set a reminder. Not
  /// on a change between Yes and Maybe, so one taken off stays off.
  static bool _remindOn(String status, Object? was, Map event) =>
      const {'accepted', 'tentative'}.contains(status) &&
      !const {'accepted', 'tentative'}.contains(was) &&
      event['showWithoutTime'] != true &&
      (event['alerts'] as Map?)?.isNotEmpty != true;

  /// My answer to a meeting already in the calendar.
  Future<void> respond(String authorization, String seriesId, String status) async {
    final session = await _session(authorization);
    final responses = await send(authorization, [
      (
        'CalendarEvent/get',
        {
          'ids': [seriesId],
          'properties': ['id', 'participants', 'organizerCalendarAddress', 'isOrigin', 'alerts', 'showWithoutTime'],
        },
      ),
    ]);
    final event = (responses.single['list'] as List).firstOrNull as Map?;
    if (event == null) throw const CalendarException('notFound');
    final organizer = '${event['organizerCalendarAddress']}'.toLowerCase();
    if (event['isOrigin'] == true || organizer == 'mailto:${session.address.toLowerCase()}') {
      throw const CalendarException('notInvited');
    }
    await _setMyStatus(authorization, event, session.address, status);
  }

  Future<List<CalendarInvite>> parse(String authorization, String blobId) async {
    final session = await _session(authorization);
    final responses = await send(
      authorization,
      [('CalendarEvent/parse', {'blobIds': [blobId]})],
      using: [_core, _calendars, _parse],
    );
    final entries = (responses.single['parsed'] as Map?)?[blobId] as List?;
    if (entries == null || entries.isEmpty) throw const CalendarException('notParsable');
    return [
      for (final event in entries)
        await _withStoredStatus(authorization, CalendarInvite((event as Map).cast(), session.address)),
    ];
  }

  /// The attachment holds the answer as it was sent, not the one given since.
  Future<CalendarInvite> _withStoredStatus(String authorization, CalendarInvite invite) async {
    if (!invite.canAnswer) return invite;
    try {
      final stored = await _stored(authorization, invite);
      if (stored == null || !_sameOrganizer(stored, invite)) return invite;
      final key = CalendarInvite.keyOf(stored['participants'], invite.address);
      if (key == null) return invite;
      return CalendarInvite(
        invite.event,
        invite.address,
        storedStatus: stored['participants'][key]['participationStatus'] as String?,
      );
    } on CalendarException {
      // The invite is still worth showing.
      return invite;
    }
  }

  static bool _sameOrganizer(Map stored, CalendarInvite invite) =>
      '${stored['organizerCalendarAddress']}'.toLowerCase() ==
      '${invite.event['organizerCalendarAddress']}'.toLowerCase();

  /// The calendar's event for [invite], if it has one.
  Future<Map?> _stored(String authorization, CalendarInvite invite) async {
    final found = await send(authorization, [
      ('CalendarEvent/query', {'filter': {'uid': invite.event['uid']}}),
      (
        'CalendarEvent/get',
        {
          '#ids': {'resultOf': '0', 'name': 'CalendarEvent/query', 'path': '/ids'},
          'properties': ['id', 'participants', 'organizerCalendarAddress', 'alerts', 'showWithoutTime'],
        },
      ),
    ]);
    final list = found.last['list'] as List;
    return list.isEmpty ? null : list.first as Map;
  }

  /// [status] is `accepted`, `tentative` or `declined`. The server tells the organizer.
  Future<void> answer(String authorization, CalendarInvite invite, String status) async {
    if (!invite.canAnswer) throw const CalendarException('notInvited');
    final event = await _stored(authorization, invite);
    if (event != null) {
      // Anyone can reuse an event's uid. Changing one I organize, or another
      // person's, would send mail on the word of this attachment.
      if (!_sameOrganizer(event, invite)) throw const CalendarException('otherEvent');
      await _setMyStatus(authorization, event, invite.address, status);
      return;
    }
    final added = {
      for (final entry in invite.event.entries)
        // What the parser adds, which a new event may not carry.
        if (entry.value != null && !const {'method', 'version', 'prodId'}.contains(entry.key))
          entry.key: entry.value,
    };
    final participants = {
      for (final entry in (added['participants'] as Map).entries)
        entry.key: {...entry.value as Map},
    };
    final mine = participants[CalendarInvite.keyOf(participants, invite.address)]!;
    if (_remindOn(status, mine['participationStatus'], added)) added['alerts'] = _beforeMeetings;
    mine['participationStatus'] = status;
    await _set(authorization, create: {
      ...added,
      'participants': participants,
      'calendarIds': {await _defaultCalendar(authorization): true},
    });
  }

  /// Changes [address]'s answer on a stored [event], and nothing else of it.
  Future<void> _setMyStatus(String authorization, Map event, String address, String status) async {
    final key = CalendarInvite.keyOf(event['participants'], address);
    if (key == null) throw const CalendarException('notInvited');
    final pointer = key.replaceAll('~', '~0').replaceAll('/', '~1');
    final was = event['participants'][key]['participationStatus'];
    await _set(authorization, update: {
      event['id'] as String: {
        'participants/$pointer/participationStatus': status,
        if (_remindOn(status, was, event)) 'alerts': _beforeMeetings,
      },
    });
  }

  Future<String> _defaultCalendar(String authorization) async {
    final responses = await send(authorization, [('Calendar/get', {'ids': null})]);
    final list = (responses.single['list'] as List).cast<Map>();
    if (list.isEmpty) throw const CalendarException('noCalendar');
    return list.firstWhere((c) => c['isDefault'] == true, orElse: () => list.first)['id'] as String;
  }

  Future<void> _set(
    String authorization, {
    Map<String, Object?>? create,
    Map<String, Object?>? update,
  }) async {
    final responses = await send(authorization, [
      (
        'CalendarEvent/set',
        {
          if (create != null) 'create': {'new': create},
          if (update != null) 'update': update,
          'sendSchedulingMessages': true,
        },
      ),
    ]);
    for (final refused in ['notCreated', 'notUpdated']) {
      final errors = (responses.single[refused] as Map?)?.values;
      if (errors != null && errors.isNotEmpty) throw CalendarException('${(errors.first as Map)['type']}');
    }
  }

  Future<_Session> _session(String authorization) async {
    if (_known case (:final login, :final session) when login == authorization) return session;
    final session = await _request(authorization, '/jmap/session');
    final account = (session['primaryAccounts'] as Map?)?[_calendars];
    if (account is! String) throw const CalendarException('noCalendar');
    final known = (
      account: account,
      address: session['username'] as String,
      // Only the path: the login goes to the configured server and no other.
      api: _base.resolve(Uri.parse(session['apiUrl'] as String).path),
    );
    _known = (login: authorization, session: known);
    return known;
  }

  /// The signed-in mailbox.
  Future<String> address(String authorization) async => (await _session(authorization)).address;

  /// Method calls to the calendar; their results in order.
  Future<List<Map<String, dynamic>>> send(
    String authorization,
    List<(String, Map<String, Object?>)> calls, {
    List<String> using = const [_core, _calendars],
  }) async {
    final current = await _session(authorization);
    final body = await _request(authorization, current.api.toString(), data: {
      'using': using,
      'methodCalls': [
        for (var i = 0; i < calls.length; i++)
          [calls[i].$1, {'accountId': current.account, ...calls[i].$2}, '$i'],
      ],
    });
    return [
      for (final response in body['methodResponses'] as List)
        if (response[0] == 'error')
          throw CalendarException('${response[1]['type']}')
        else
          (response[1] as Map).cast<String, dynamic>(),
    ];
  }

  Future<Map<String, dynamic>> _request(String authorization, String path, {Object? data}) async {
    try {
      final response = await _dio.request<Map<String, dynamic>>(
        _base.resolve(path).toString(),
        data: data,
        options: Options(
          method: data == null ? 'GET' : 'POST',
          headers: {'Authorization': authorization},
          // A redirect could name another host.
          followRedirects: false,
          sendTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
      return response.data!;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      throw CalendarException(status == null ? 'network' : 'http $status');
    }
  }
}
