import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tmail_ui_user/main/utils/ios_notification_manager.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('notification_interaction_channel');
  late IOSNotificationManager manager;
  var opened = 0;

  setUp(() {
    opened = 0;
    hostMailOpened = () => opened++;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => null);
    manager = IOSNotificationManager()..listenClickNotification();
  });

  tearDown(() {
    manager.dispose();
    hostMailOpened = null;
  });

  Future<void> tapped(String method, Object? arguments) async {
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(MethodCall(method, arguments)),
      (_) {},
    );
  }

  test('a tapped mail notification tells the host app', () async {
    await tapped('numberinbox_notification_action', {
      'niVersion': 1,
      'niAccountId': 'account',
      'emailId': 'email',
      'actionId': '',
    });

    expect(opened, 1);
  });

  test('so does one that names only the email', () async {
    await tapped(
      IOSNotificationManager
          .CURRENT_EMAIL_ID_IN_NOTIFICATION_CLICK_WHEN_APP_FOREGROUND_OR_BACKGROUND,
      'email',
    );

    expect(opened, 1);
  });

  test('one that cannot be read does not', () async {
    await tapped('numberinbox_notification_action', {'actionId': ''});

    expect(opened, 0);
  });
}
