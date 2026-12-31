import 'package:dio/dio.dart';
import 'package:jmap_dart_client/jmap/core/id.dart';
import 'package:jmap_dart_client/jmap/mail/email/email.dart';
import 'package:model/email/presentation_email.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/presentation/controller/mailbox_dashboard_controller.dart';
import 'package:tmail_ui_user/features/numberinbox/calendar/calendar_client.dart';
import 'package:tmail_ui_user/features/numberinbox/mail_login.dart';
import 'package:tmail_ui_user/main/routes/route_navigation.dart';

/// Set by an app that keeps tasks: opens its task form, filled in. Mail offers
/// "Make a task" only when it is set.
void Function(String title, String link)? hostMakeTask;

void makeTaskFrom(PresentationEmail email) =>
    hostMakeTask?.call(email.subject?.trim() ?? '', emailTaskLink(email));

/// What a task keeps to find [email] again. The server can give an email a new
/// id and cannot search by Message-ID, so it holds when the email came too.
String emailTaskLink(PresentationEmail email) {
  final messageId = email.messageId?.ids.firstOrNull;
  final receivedAt = email.receivedAt?.value.toUtc();
  final found = {
    if (messageId != null) 'mid': messageId,
    if (receivedAt != null) 'at': receivedAt.toIso8601String(),
  };
  return Uri(
    scheme: 'numberinbox',
    path: 'email/${email.id!.id.value}',
    queryParameters: found.isEmpty ? null : found,
  ).toString();
}

/// The id now of the email [link] names, or null when it is gone or [link] is
/// not an email's. Throws [CalendarException] when the server can't be asked.
Future<String?> findEmail(CalendarClient client, String authorization, String link) async {
  final uri = Uri.tryParse(link);
  if (uri == null || uri.scheme != 'numberinbox') return null;
  if (uri.pathSegments case ['email', final id]) {
    const using = ['urn:ietf:params:jmap:core', 'urn:ietf:params:jmap:mail'];
    const properties = ['id', 'messageId'];
    final messageId = uri.queryParameters['mid'];
    bool isIt(Object? email) =>
        messageId == null || ((email as Map)['messageId'] as List?)?.contains(messageId) == true;

    final byId = await client.send(authorization, [
      ('Email/get', {'ids': [id], 'properties': properties}),
    ], using: using);
    if ((byId.single['list'] as List).any(isIt)) return id;

    final at = DateTime.tryParse(uri.queryParameters['at'] ?? '');
    if (messageId == null || at == null) return null;
    String second(DateTime time) => '${time.toUtc().toIso8601String().substring(0, 19)}Z';
    final around = await client.send(authorization, [
      (
        'Email/query',
        {
          'filter': {
            'after': second(at.subtract(const Duration(seconds: 1))),
            'before': second(at.add(const Duration(seconds: 1))),
          },
        },
      ),
      (
        'Email/get',
        {
          '#ids': {'resultOf': '0', 'name': 'Email/query', 'path': '/ids'},
          'properties': properties,
        },
      ),
    ], using: using);
    return (around.last['list'] as List).where(isIt).map((email) => (email as Map)['id'] as String).firstOrNull;
  }
  return null;
}

/// Shows the email of a task's [link]; false when it is gone. Throws
/// [CalendarException] when the server can't be asked.
Future<bool> openLinkedEmail(String link) async {
  final authorization = mailLogin.value;
  final dashboard = getBinding<MailboxDashBoardController>();
  if (authorization == null || dashboard == null) throw const CalendarException('noMail');
  final id = await findEmail(CalendarClient(Dio()), authorization, link);
  if (id == null) return false;
  dashboard.openLinkedEmail(EmailId(Id(id)));
  return true;
}
