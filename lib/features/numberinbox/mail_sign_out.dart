import 'package:tmail_ui_user/features/mailbox_dashboard/presentation/controller/mailbox_dashboard_controller.dart';
import 'package:tmail_ui_user/main/routes/route_navigation.dart';

/// Signs out of mail for a host app, as the mail menu does but without asking.
Future<void> signOutOfMail() async {
  final dashboard = getBinding<MailboxDashBoardController>();
  if (dashboard == null) throw StateError('no mailbox is open');
  await dashboard.logoutConfirmed(
    dashboard.sessionCurrent,
    dashboard.accountId.value,
  );
}
