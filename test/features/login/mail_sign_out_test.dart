import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jmap_dart_client/jmap/account_id.dart';
import 'package:jmap_dart_client/jmap/core/session/session.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/presentation/controller/mailbox_dashboard_controller.dart';
import 'package:tmail_ui_user/features/numberinbox/mail_sign_out.dart';

import '../../fixtures/account_fixtures.dart';
import '../../fixtures/session_fixtures.dart';

class _Dashboard extends Fake implements MailboxDashBoardController {
  final signedOut = <(Session?, AccountId?)>[];

  @override
  InternalFinalCallback<void> get onStart =>
      InternalFinalCallback<void>(callback: () {});

  @override
  InternalFinalCallback<void> get onDelete =>
      InternalFinalCallback<void>(callback: () {});

  @override
  Session? sessionCurrent = SessionFixtures.aliceSession;

  @override
  final accountId = Rxn<AccountId>(AccountFixtures.aliceAccountId);

  @override
  Future<void> logoutConfirmed(Session? session, AccountId? accountId) async =>
      signedOut.add((session, accountId));
}

void main() {
  tearDown(Get.reset);

  test('signs out the account that is open, without asking', () async {
    final dashboard = _Dashboard();
    Get.put<MailboxDashBoardController>(dashboard);
    await signOutOfMail();
    expect(dashboard.signedOut, [
      (SessionFixtures.aliceSession, AccountFixtures.aliceAccountId),
    ]);
  });

  test('fails when no mailbox is open, so the caller can tell', () async {
    await expectLater(signOutOfMail(), throwsStateError);
  });
}
