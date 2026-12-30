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

class CalendarEntry {
  const CalendarEntry({
    required this.id,
    required this.title,
    required this.notes,
    required this.location,
    required this.start,
    required this.end,
    required this.allDay,
    required this.repeats,
    this.seriesId = '',
    this.mine = false,
    this.answer,
    this.hasGuests = false,
    this.cancelled = false,
    this.reminder,
  });

  final String id;
  final String title;
  final String notes;
  final String location;

  /// UTC instants. An all-day event is dates instead: midnight UTC of its first
  /// day and of the day after its last, in every time zone.
  final DateTime start;
  final DateTime end;
  final bool allDay;
  final bool repeats;

  /// What a change addresses: the whole series of a repeat, else [id].
  final String seriesId;

  /// Made in this mailbox, so it can be changed here.
  final bool mine;

  /// My answer, when I am a guest of someone else's meeting.
  final String? answer;

  /// Others hear about a change or a removal.
  final bool hasGuests;
  final bool cancelled;

  /// When to remind, counted from [start]: negative is before it.
  final Duration? reminder;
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

  /// Events between two UTC instants, with repeats as separate entries.
  Future<List<CalendarEntry>> events(String authorization, {required DateTime from, required DateTime to}) async {
    final session = await _session(authorization);
    final responses = await _send(authorization, [
      (
        'CalendarEvent/query',
        {
          'filter': {'after': _local(from), 'before': _local(to)},
          'expandRecurrences': true,
          'timeZone': 'Etc/UTC',
        },
      ),
      (
        'CalendarEvent/get',
        {
          '#ids': {'resultOf': '0', 'name': 'CalendarEvent/query', 'path': '/ids'},
          'properties': [
            '@type', 'id', 'title', 'description', 'locations', 'utcStart', 'utcEnd', 'showWithoutTime', 'baseEventId',
            'isOrigin', 'participants', 'organizerCalendarAddress', 'status', 'alerts',
          ],
          'timeZone': 'Etc/UTC',
        },
      ),
    ]);
    return [
      for (final event in responses.last['list'] as List)
        // Tasks share the calendar and have no start time.
        if ((event as Map)['@type'] != 'Task') _entry(event.cast(), session.address),
    ];
  }

  /// Adds an event to the default calendar. An all-day event uses only the
  /// dates of [start] and of [end], the day after its last.
  Future<void> add(
    String authorization, {
    required String title,
    required DateTime start,
    required DateTime end,
    bool allDay = false,
    String notes = '',
    Duration? reminder,
  }) async {
    final when = _when(start, end, allDay)..removeWhere((_, value) => value == null || value == false);
    await _set(authorization, create: {
      '@type': 'Event',
      'calendarIds': {await _defaultCalendar(authorization): true},
      'title': title,
      if (notes.isNotEmpty) 'description': notes,
      if (reminder != null) 'alerts': _alerts(reminder),
      ...when,
    });
  }

  /// A timed event is kept in UTC; an all-day one by its dates alone.
  static Map<String, Object?> _when(DateTime start, DateTime end, bool allDay) {
    final from = allDay ? DateTime.utc(start.year, start.month, start.day) : start.toUtc();
    final to = allDay ? DateTime.utc(end.year, end.month, end.day) : end.toUtc();
    return {
      'start': _local(from),
      'timeZone': allDay ? null : 'Etc/UTC',
      'duration': _duration(to.difference(from)),
      'showWithoutTime': allDay,
    };
  }

  /// One reminder, in place of any others.
  static Map<String, Object?> _alerts(Duration offset) => {
        'reminder': {
          '@type': 'Alert',
          'trigger': {
            '@type': 'OffsetTrigger',
            'offset': '${offset.isNegative ? '-' : ''}${_duration(offset.abs())}',
            'relativeTo': 'start',
          },
          'action': 'display',
        },
      };

  /// The first reminder counted from the start. Other apps may set other kinds.
  static Duration? _reminder(Object? alerts) {
    if (alerts is! Map) return null;
    for (final alert in alerts.values) {
      final trigger = (alert as Map)['trigger'];
      if (trigger is! Map || trigger['relativeTo'] == 'end') continue;
      final match = _offset.firstMatch('${trigger['offset']}');
      if (match == null) continue;
      int part(int group) => int.parse(match[group] ?? '0');
      final length = Duration(days: part(2) * 7 + part(3), hours: part(4), minutes: part(5), seconds: part(6));
      return match[1] == '-' ? -length : length;
    }
    return null;
  }

  static final _offset = RegExp(r'^([+-])?P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$');

  /// Ten minutes before a meeting I say I may attend.
  static const _beforeMeetings = Duration(minutes: -10);

  /// Whether answering [status] to [event] is the moment to set a reminder. Not
  /// on a change between Yes and Maybe, so one taken off stays off.
  static bool _remindOn(String status, Object? was, Map event) =>
      const {'accepted', 'tentative'}.contains(status) &&
      !const {'accepted', 'tentative'}.contains(was) &&
      event['showWithoutTime'] != true &&
      (event['alerts'] as Map?)?.isNotEmpty != true;

  /// Changes what is given and leaves the rest.
  Future<void> update(
    String authorization,
    String seriesId, {
    String? title,
    String? notes,
    ({DateTime start, DateTime end, bool allDay})? times,
    ({Duration? offset})? reminder,
  }) async {
    final patch = {
      if (title != null) 'title': title,
      if (notes != null) 'description': notes,
      if (times != null) ..._when(times.start, times.end, times.allDay),
      if (reminder != null) 'alerts': reminder.offset == null ? null : _alerts(reminder.offset!),
    };
    if (patch.isNotEmpty) await _set(authorization, update: {seriesId: patch});
  }

  Future<void> delete(String authorization, String seriesId) => _set(authorization, destroy: [seriesId]);

  /// My answer to a meeting already in the calendar.
  Future<void> respond(String authorization, String seriesId, String status) async {
    final session = await _session(authorization);
    final responses = await _send(authorization, [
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
    final responses = await _send(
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
    final found = await _send(authorization, [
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
    if (_remindOn(status, mine['participationStatus'], added)) added['alerts'] = _alerts(_beforeMeetings);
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
        if (_remindOn(status, was, event)) 'alerts': _alerts(_beforeMeetings),
      },
    });
  }

  Future<String> _defaultCalendar(String authorization) async {
    final responses = await _send(authorization, [('Calendar/get', {'ids': null})]);
    final list = (responses.single['list'] as List).cast<Map>();
    if (list.isEmpty) throw const CalendarException('noCalendar');
    return list.firstWhere((c) => c['isDefault'] == true, orElse: () => list.first)['id'] as String;
  }

  Future<void> _set(
    String authorization, {
    Map<String, Object?>? create,
    Map<String, Object?>? update,
    List<String>? destroy,
  }) async {
    final responses = await _send(authorization, [
      (
        'CalendarEvent/set',
        {
          if (create != null) 'create': {'new': create},
          if (update != null) 'update': update,
          if (destroy != null) 'destroy': destroy,
          'sendSchedulingMessages': true,
        },
      ),
    ]);
    for (final refused in ['notCreated', 'notUpdated', 'notDestroyed']) {
      final errors = (responses.single[refused] as Map?)?.values;
      if (errors != null && errors.isNotEmpty) throw CalendarException('${(errors.first as Map)['type']}');
    }
  }

  CalendarEntry _entry(Map<String, dynamic> event, String address) {
    final locations = (event['locations'] as Map?)?.values;
    final participants = event['participants'];
    final mine = event['isOrigin'] == true;
    final key = CalendarInvite.keyOf(participants, address);
    return CalendarEntry(
      id: event['id'] as String,
      title: event['title'] as String? ?? '',
      notes: event['description'] as String? ?? '',
      location: locations == null || locations.isEmpty ? '' : (locations.first as Map)['name'] as String? ?? '',
      start: DateTime.parse(event['utcStart'] as String),
      end: DateTime.parse(event['utcEnd'] as String),
      allDay: event['showWithoutTime'] == true,
      repeats: event['baseEventId'] != null,
      seriesId: event['baseEventId'] as String? ?? event['id'] as String,
      mine: mine,
      answer: mine || key == null ? null : (participants as Map)[key]['participationStatus'] as String?,
      hasGuests: participants is Map && participants.keys.any((other) => other != key),
      cancelled: event['status'] == 'cancelled',
      reminder: _reminder(event['alerts']),
    );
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

  Future<List<Map<String, dynamic>>> _send(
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

  static String _local(DateTime time) => time.toUtc().toIso8601String().substring(0, 19);

  static String _duration(Duration length) {
    final days = length.inDays;
    final hours = length.inHours % 24;
    final minutes = length.inMinutes % 60;
    final time = '${hours > 0 ? '${hours}H' : ''}${minutes > 0 ? '${minutes}M' : ''}';
    if (days == 0 && time.isEmpty) return 'PT0S';
    return 'P${days > 0 ? '${days}D' : ''}${time.isEmpty ? '' : 'T$time'}';
  }
}
