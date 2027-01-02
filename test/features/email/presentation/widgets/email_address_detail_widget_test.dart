import 'package:core/presentation/resources/image_paths.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jmap_dart_client/jmap/mail/email/email_address.dart';
import 'package:model/numberinbox/person_name.dart';
import 'package:tmail_ui_user/features/email/presentation/widgets/email_address_detail_widget.dart';
import 'package:tmail_ui_user/main/localizations/app_localizations_delegate.dart';
import 'package:tmail_ui_user/main/localizations/localization_service.dart';

void main() {
  testWidgets('a NumberInbox person shows as name and number', (tester) async {
    hostPersonName = (_) => 'Dana';
    addTearDown(() => hostPersonName = null);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [
        AppLocalizationsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: LocalizationService.supportedLocales,
      home: Scaffold(
        body: EmailAddressDetailWidget(
          imagePaths: ImagePaths(),
          emailAddress: EmailAddress(null, '+12125550133@numberinbox.com'),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Dana'), findsWidgets);
    expect(find.text('+12125550133'), findsOneWidget);
    expect(find.textContaining('numberinbox.com'), findsNothing);
  });
}
