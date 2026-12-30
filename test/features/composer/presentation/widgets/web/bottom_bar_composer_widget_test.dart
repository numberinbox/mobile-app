import 'package:core/presentation/extensions/composer_attachment_extension_registry.dart';
import 'package:core/presentation/resources/image_paths.dart';
import 'package:core/presentation/resources/numberinbox_palette.dart';
import 'package:custom_pop_up_menu/custom_pop_up_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tmail_ui_user/features/base/model/ui_keys.dart';
import 'package:tmail_ui_user/features/composer/presentation/providers/composer_attachment_extension_registry_provider.dart';
import 'package:tmail_ui_user/features/composer/presentation/widgets/web/bottom_bar_composer_widget.dart';
import 'package:tmail_ui_user/main/localizations/app_localizations_delegate.dart';
import 'package:tmail_ui_user/main/localizations/localization_service.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('web Send uses the Mail gradient in ${brightness.name} mode', (
      tester,
    ) async {
      final menuController = CustomPopupMenuController();
      addTearDown(menuController.dispose);
      var sends = 0;
      void otherAction() {}

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            composerAttachmentExtensionRegistryProvider.overrideWithValue(
              const ComposerAttachmentExtensionRegistry([]),
            ),
          ],
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizationsDelegate(),
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: LocalizationService.supportedLocales,
            home: Scaffold(
              body: BottomBarComposerWidget(
                composerId: 'test-compose',
                imagePaths: ImagePaths(),
                isCodeViewEnabled: false,
                isEmailChanged: false,
                isFormattingOptionsEnabled: false,
                hasReadReceipt: false,
                isMarkAsImportant: false,
                menuMoreOptionController: menuController,
                openRichToolbarAction: otherAction,
                attachFileAction: otherAction,
                insertImageAction: otherAction,
                deleteComposerAction: otherAction,
                saveToDraftAction: otherAction,
                sendMessageAction: () => sends++,
                toggleCodeViewAction: otherAction,
                toggleRequestReadReceiptAction: otherAction,
                printDraftAction: otherAction,
                toggleMarkAsImportantAction: otherAction,
                saveAsTemplateAction: otherAction,
                onOpenInsertLink: otherAction,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      final send = find.byKey(const ValueKey(UiKeys.sendEmailButton));
      expect(send, findsOneWidget);
      final ink = find.descendant(of: send, matching: find.byType(Ink));
      expect(ink, findsOneWidget);
      final decoration = tester.widget<Ink>(ink).decoration! as BoxDecoration;
      expect(decoration.gradient, NumberInboxPalette.primaryActionGradient);
      expect(decoration.color, isNull);

      final label = tester.widget<Text>(
        find.descendant(of: send, matching: find.text('Send')),
      );
      expect(label.style?.color, NumberInboxPalette.primaryActionForeground);
      final icon = tester.widget<SvgPicture>(
        find.descendant(of: send, matching: find.byType(SvgPicture)),
      );
      expect(
        icon.colorFilter,
        const ColorFilter.mode(
          NumberInboxPalette.primaryActionForeground,
          BlendMode.srcIn,
        ),
      );

      await tester.tap(send);
      expect(sends, 1);
    });
  }
}
