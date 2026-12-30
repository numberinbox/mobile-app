import 'package:core/presentation/resources/image_paths.dart';
import 'package:core/presentation/resources/numberinbox_palette.dart';
import 'package:core/presentation/utils/theme_utils.dart';
import 'package:core/presentation/views/floating_button/scrolling_floating_button_animated.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:tmail_ui_user/features/base/widget/compose_floating_button.dart';
import 'package:tmail_ui_user/main/localizations/app_localizations_delegate.dart';
import 'package:tmail_ui_user/main/localizations/localization_service.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('${brightness.name} Compose paints the shared gradient',
        (tester) => _testUsesSharedGradient(tester, brightness));

    testWidgets('${brightness.name} Compose keeps its size and tap callback',
        (tester) => _testKeepsGeometryAndTap(tester, brightness));

    testWidgets('${brightness.name} Compose keeps the gradient when collapsed',
        (tester) => _testKeepsSharedGradientWhenCollapsed(tester, brightness));
  }

  testWidgets('a color-only caller still paints its solid color',
      _testColorOnlyCallerPaintsSolidColor);
}

Future<void> _testUsesSharedGradient(
  WidgetTester tester,
  Brightness brightness,
) async {
  await _pumpComposeFloatingButton(tester, brightness: brightness);

  final button = tester.widget<ScrollingFloatingButtonAnimated>(
    find.byType(ScrollingFloatingButtonAnimated),
  );
  expect(
    button.gradient,
    NumberInboxPalette.primaryActionGradient,
    reason: 'the mobile Compose action must paint the shared palette token '
        'instead of a solid green copy',
  );
  expect(button.color, isNull, reason: 'a gradient button must not also set '
      'a solid fill, which BoxDecoration rejects');
  expect(
    (button.icon as SvgPicture).colorFilter,
    const ColorFilter.mode(NumberInboxPalette.primaryActionForeground, BlendMode.srcIn),
    reason: 'the Compose glyph must share the selected white foreground',
  );

  final ink = tester.widget<Ink>(
    find.descendant(
      of: find.byType(ScrollingFloatingButtonAnimated),
      matching: find.byType(Ink),
    ),
  );
  final decoration = ink.decoration! as BoxDecoration;
  expect(decoration.gradient, NumberInboxPalette.primaryActionGradient);
  expect(decoration.color, isNull);
}

Future<void> _testKeepsGeometryAndTap(
  WidgetTester tester,
  Brightness brightness,
) async {
  var taps = 0;
  await _pumpComposeFloatingButton(
    tester,
    brightness: brightness,
    onTap: () => taps++,
  );

  final button = tester.widget<ScrollingFloatingButtonAnimated>(
    find.byType(ScrollingFloatingButtonAnimated),
  );
  expect(button.width, 154);
  expect(button.height, 60);

  final ink = tester.widget<Ink>(
    find.descendant(
      of: find.byType(ScrollingFloatingButtonAnimated),
      matching: find.byType(Ink),
    ),
  );
  final radius = (ink.decoration! as BoxDecoration).borderRadius! as BorderRadius;
  expect(
    radius.topLeft.x,
    button.height! / 2,
    reason: 'the expanded button stays a pill',
  );

  final label = tester.widget<Text>(find.text('Compose'));
  expect(label.style?.color, NumberInboxPalette.primaryActionForeground);

  await tester.tap(find.byType(ScrollingFloatingButtonAnimated));
  await tester.pump();
  expect(taps, 1);
}

Future<void> _testKeepsSharedGradientWhenCollapsed(
  WidgetTester tester,
  Brightness brightness,
) async {
  final scrollController = ScrollController();
  addTearDown(scrollController.dispose);

  await _pumpComposeFloatingButton(
    tester,
    brightness: brightness,
    scrollController: scrollController,
  );

  expect(find.text('Compose'), findsOneWidget);
  await tester.drag(find.byType(ListView), const Offset(0, -240));
  await tester.pumpAndSettle();

  expect(find.text('Compose'), findsNothing);
  final inkFinder = find.descendant(
    of: find.byType(ScrollingFloatingButtonAnimated),
    matching: find.byType(Ink),
  );
  final ink = tester.widget<Ink>(inkFinder);
  expect(tester.getSize(inkFinder), const Size.square(60));
  expect(
    (ink.decoration! as BoxDecoration).gradient,
    NumberInboxPalette.primaryActionGradient,
  );
  expect(
    tester.widget<SvgPicture>(find.byType(SvgPicture)).colorFilter,
    const ColorFilter.mode(
      NumberInboxPalette.primaryActionForeground,
      BlendMode.srcIn,
    ),
  );
}

Future<void> _testColorOnlyCallerPaintsSolidColor(WidgetTester tester) async {
  const solidRed = Color(0xFFE11D48);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: ScrollingFloatingButtonAnimated(
            icon: const Icon(Icons.edit, color: Colors.white),
            text: const Text('Label', style: TextStyle(color: Colors.white)),
            onPress: () {},
            scrollController: ScrollController(),
            color: solidRed,
            width: 154,
            height: 60,
            animateIcon: false,
          ),
        ),
      ),
    ),
  );
  await tester.pump();

  final button = tester.widget<ScrollingFloatingButtonAnimated>(
    find.byType(ScrollingFloatingButtonAnimated),
  );
  expect(button.gradient, isNull, reason: 'old color-only callers keep their '
      'API: no gradient parameter is required');

  final ink = tester.widget<Ink>(
    find.descendant(
      of: find.byType(ScrollingFloatingButtonAnimated),
      matching: find.byType(Ink),
    ),
  );
  final decoration = ink.decoration! as BoxDecoration;
  expect(decoration.color, solidRed);
  expect(decoration.gradient, isNull);
}

Future<void> _pumpComposeFloatingButton(
  WidgetTester tester, {
  VoidCallback? onTap,
  ScrollController? scrollController,
  Brightness brightness = Brightness.light,
}) async {
  Get.testMode = true;
  Get.reset();
  Get.put(ImagePaths(), permanent: true);
  final controller = scrollController ?? ScrollController();
  addTearDown(() {
    if (scrollController == null) controller.dispose();
  });

  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => Theme(
        data: ThemeUtils.buildAppTheme(context).copyWith(brightness: brightness),
        child: child!,
      ),
      localizationsDelegates: const [
        AppLocalizationsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: LocalizationService.supportedLocales,
      home: Scaffold(
        body: Stack(
          children: [
            ListView.builder(
              controller: controller,
              itemCount: 40,
              itemBuilder: (_, index) => SizedBox(height: 80, child: Text('row $index')),
            ),
            Positioned(
              right: 16,
              bottom: 0,
              child: ComposeFloatingButton(
                scrollController: controller,
                onTap: onTap,
              ),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pump();
}
