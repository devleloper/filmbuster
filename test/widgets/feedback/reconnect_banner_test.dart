import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/feedback/app_loading_indicator.dart';
import 'package:filmbuster/presentation/widgets/feedback/reconnect_banner.dart';
import 'package:filmbuster/presentation/widgets/glass_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app.dart';
import '../../support/poppins.dart';
import '../../support/test_view.dart';

void main() {
  setUpAll(loadPoppins);

  testWidgets('waits for revealDelay before appearing and does not flash on '
      'short disconnects', (tester) async {
    const delay = Duration(milliseconds: 200);

    await tester.pumpWidget(
      inApp(
        const Align(
          alignment: Alignment.topCenter,
          child: ReconnectBanner(visible: true, revealDelay: delay),
        ),
      ),
    );

    expect(find.byType(GlassSheetSurface), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(GlassSheetSurface), findsNothing);

    // Recover before revealDelay elapses.
    await tester.pumpWidget(
      inApp(
        const Align(
          alignment: Alignment.topCenter,
          child: ReconnectBanner(visible: false, revealDelay: delay),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(GlassSheetSurface), findsNothing);
  });

  testWidgets('reveals reconnecting banner with spinner, liveRegion, and '
      'optional action link', (tester) async {
    var actionTapped = 0;
    const delay = Duration(milliseconds: 100);

    await tester.pumpWidget(
      inApp(
        Align(
          alignment: Alignment.topCenter,
          child: ReconnectBanner(
            visible: true,
            revealDelay: delay,
            actionLabel: 'Server settings',
            onAction: () => actionTapped++,
          ),
        ),
      ),
    );

    await tester.pump(delay);
    await tester.pump(AppDurations.fast);

    expect(find.byType(GlassSheetSurface), findsOneWidget);
    expect(find.byType(AppLoadingIndicator), findsOneWidget);
    expect(find.text('Reconnecting to your server…'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Reconnecting to your server…')),
      isSemantics(isLiveRegion: true),
    );

    await tester.tap(find.text('Server settings'));
    expect(actionTapped, 1);

    // Disappears when visible becomes false.
    await tester.pumpWidget(
      inApp(
        Align(
          alignment: Alignment.topCenter,
          child: ReconnectBanner(
            visible: false,
            revealDelay: delay,
            actionLabel: 'Server settings',
            onAction: () => actionTapped++,
          ),
        ),
      ),
    );
    await tester.pump(AppDurations.fast);
    expect(find.byType(GlassSheetSurface), findsNothing);
  });

  testWidgets('offline mode uses cloud_off icon and offline copy', (
    tester,
  ) async {
    await tester.pumpWidget(
      inApp(
        const Align(
          alignment: Alignment.topCenter,
          child: ReconnectBanner(
            visible: true,
            mode: ReconnectBannerMode.offline,
            revealDelay: Duration.zero,
          ),
        ),
      ),
    );
    await tester.pump(AppDurations.fast);

    expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
    expect(find.byType(AppLoadingIndicator), findsNothing);
    expect(
      find.text("You're offline. Showing what was loaded before."),
      findsOneWidget,
    );
  });

  testWidgets('with reduced motion, appears and disappears without size '
      'animation', (tester) async {
    reduceMotion(tester);

    await tester.pumpWidget(
      inApp(
        const Align(
          alignment: Alignment.topCenter,
          child: ReconnectBanner(
            visible: true,
            mode: ReconnectBannerMode.offline,
            revealDelay: Duration.zero,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(GlassSheetSurface), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(
      inApp(
        const Align(
          alignment: Alignment.topCenter,
          child: ReconnectBanner(
            visible: false,
            mode: ReconnectBannerMode.offline,
            revealDelay: Duration.zero,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(GlassSheetSurface), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('fits a 320 dp phone at text scale 2.0 without overflow', (
    tester,
  ) async {
    await expectFitsCompactPhoneAtDoubleText(
      tester,
      inApp(
        Align(
          alignment: Alignment.topCenter,
          child: ReconnectBanner(
            visible: true,
            mode: ReconnectBannerMode.offline,
            revealDelay: Duration.zero,
            actionLabel: 'Server settings',
            onAction: () {},
          ),
        ),
      ),
    );
  });
}
