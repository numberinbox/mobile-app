import 'package:fcm/model/firebase_registration.dart';
import 'package:fcm/model/type_name.dart';
import 'package:jmap_dart_client/jmap/account_id.dart';
import 'package:jmap_dart_client/jmap/core/session/session.dart';
import 'package:jmap_dart_client/jmap/core/user_name.dart';
import 'package:jmap_dart_client/jmap/mail/email/email.dart';
import 'package:model/mailbox/presentation_mailbox.dart';
import 'package:tmail_ui_user/features/push_notification/domain/model/email_changes_properties.dart';
import 'package:tmail_ui_user/features/thread/domain/model/email_response.dart';
import 'package:jmap_dart_client/jmap/core/state.dart' as jmap;
import 'package:tmail_ui_user/features/push_notification/domain/model/delegated_notification_baseline.dart';

abstract class FCMRepository {
  Future<jmap.State?> getCurrentEmailState(Session session, AccountId accountId);

  Future<EmailsResponse> getEmailChangesToPushNotification(
    Session session,
    AccountId accountId,
    jmap.State currentState, {
    EmailChangesProperties? properties,
  });

  Future<void> storeStateToRefresh(AccountId accountId, UserName userName, TypeName typeName, jmap.State newState);

  Future<jmap.State> getStateToRefresh(AccountId accountId, UserName userName, TypeName typeName);

  Future<void> deleteStateToRefresh(AccountId accountId, UserName userName, TypeName typeName);

  Future<void> storeFirebaseRegistration(FirebaseRegistration firebaseRegistration);

  Future<FirebaseRegistration> getStoredFirebaseRegistration();

  Future<void> deleteFirebaseRegistrationCache();

  Future<List<PresentationMailbox>> getExcludedMailboxesForNotification(Session session, AccountId accountId);

  Future<List<EmailId>> getEmailChangesToRemoveNotification(
    Session session,
    AccountId accountId,
    jmap.State currentState, {
    EmailChangesProperties? properties,
  });

  Future<List<EmailId>> getNewReceiveEmailFromNotification(Session session, AccountId accountId, jmap.State currentState);

  Future<jmap.State?> getEmailState(Session session, AccountId accountId);

  /// The delegated mailboxes of [session] that already have a stored push cursor.
  Future<Set<AccountId>> getDelegatedAccountIdsWithNotificationCursor(Session session);

  /// Stores [baselines] as the push cursor of each delegated mailbox and drops the cursor of the others, on iOS it also replaces the NSE list.
  Future<void> storeDelegatedNotificationBaselines(Session session, List<DelegatedNotificationBaseline> baselines);
}
