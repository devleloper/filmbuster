import 'package:filmbuster/domain/models/app_mode.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_icon_button.dart';
import 'package:filmbuster/presentation/widgets/app_mode_switch.dart';
import 'package:filmbuster/presentation/widgets/feedback/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import '../support/focus.dart';
import '../support/poppins.dart';
import '../support/test_view.dart';

void main() {
  setUpAll(loadPoppins);

  testWidgets('exposes two buttons in an App mode container with matching '
      'selected flags and hints', (tester) async {
    await tester.pumpWidget(
      inApp(
        Center(
          child: AppModeSwitch(mode: AppMode.demo, onChanged: (_) {}),
        ),
      ),
    );

    expect(find.bySemanticsLabel('App mode'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Demo')),
      isSemantics(
        label: 'Demo',
        hint: 'Open movies that work offline',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        isFocusable: true,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Cinema')),
      isSemantics(
        label: 'Cinema',
        hint: 'Connects to your own server. Returns to Home',
        isButton: true,
        hasSelectedState: true,
        isSelected: false,
        isFocusable: true,
      ),
    );
  });

  testWidgets('activating the unselected segment calls onChanged once; arrows '
      'move focus without switching', (tester) async {
    final changes = <AppMode>[];
    final demoFocus = FocusNode();
    final cinemaFocus = FocusNode();
    addTearDown(() {
      demoFocus.dispose();
      cinemaFocus.dispose();
    });

    await tester.pumpWidget(
      inApp(
        Center(
          child: AppModeSwitch(
            mode: AppMode.demo,
            onChanged: changes.add,
            demoFocusNode: demoFocus,
            cinemaFocusNode: cinemaFocus,
          ),
        ),
      ),
    );

    demoFocus.requestFocus();
    await tester.pump();
    expect(demoFocus.hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(cinemaFocus.hasFocus, isTrue);
    expect(changes, isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(demoFocus.hasFocus, isTrue);
    expect(changes, isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(changes, [AppMode.cinema]);

    await tester.tap(find.text('Cinema'));
    await tester.pump();
    expect(changes, [AppMode.cinema, AppMode.cinema]);
  });

  testWidgets('Cinema no-server state shows the cloud-off glyph, updates '
      'semantics, and calls onServerTap', (tester) async {
    var serverTaps = 0;
    final changes = <AppMode>[];

    await tester.pumpWidget(
      inApp(
        Center(
          child: AppModeSwitch(
            mode: AppMode.cinema,
            serverConnected: false,
            onChanged: changes.add,
            onServerTap: () => serverTaps++,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
    expect(
      tester.getSemantics(
        find.bySemanticsLabel('Cinema, server not connected'),
      ),
      isSemantics(
        label: 'Cinema, server not connected',
        hint: 'Opens server settings',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
      ),
    );

    await tester.tap(find.text('Cinema'));
    await tester.pump();
    expect(serverTaps, 1);
    expect(changes, isEmpty);
  });

  testWidgets('Cinema connected state announces the server host', (
    tester,
  ) async {
    await tester.pumpWidget(
      inApp(
        Center(
          child: AppModeSwitch(
            mode: AppMode.cinema,
            serverConnected: true,
            serverHost: 'media.home.arpa',
            onChanged: (_) {},
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.cloud_off_rounded), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Cinema')),
      isSemantics(
        label: 'Cinema',
        hint: 'Connected to media.home.arpa',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
      ),
    );
  });

  testWidgets('switching state shows a spinner in the target segment, keeps '
      'the same size, and makes both segments unfocusable', (tester) async {
    final demoFocus = FocusNode();
    final cinemaFocus = FocusNode();
    addTearDown(() {
      demoFocus.dispose();
      cinemaFocus.dispose();
    });

    Widget buildSwitch({required bool isSwitching}) => inApp(
      Center(
        child: AppModeSwitch(
          mode: AppMode.demo,
          isSwitching: isSwitching,
          onChanged: (_) {},
          demoFocusNode: demoFocus,
          cinemaFocusNode: cinemaFocus,
        ),
      ),
    );

    await tester.pumpWidget(buildSwitch(isSwitching: false));
    final restingSize = tester.getSize(find.byType(AppModeSwitch));

    await tester.pumpWidget(buildSwitch(isSwitching: true));
    await tester.pump();

    expect(find.byType(AppLoadingIndicator), findsOneWidget);
    expect(find.bySemanticsLabel('Cinema, switching'), findsOneWidget);
    expect(tester.getSize(find.byType(AppModeSwitch)), restingSize);

    await pressTab(tester);
    expect(demoFocus.hasFocus, isFalse);
    expect(cinemaFocus.hasFocus, isFalse);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'each segment hit rect is at least 48x48 at text scale $scale',
      (tester) async {
        useViewSize(tester, compactPhone);
        useTextScale(tester, scale);

        await tester.pumpWidget(
          inApp(
            Center(
              child: AppModeSwitch(mode: AppMode.demo, onChanged: (_) {}),
            ),
          ),
        );

        for (final label in ['Demo', 'Cinema']) {
          final size = tester.getRect(find.bySemanticsLabel(label)).size;
          expect(size.width, greaterThanOrEqualTo(kMinInteractiveDimension));
          expect(size.height, greaterThanOrEqualTo(kMinInteractiveDimension));
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('lays out without overflow inside a 320 dp header at text scale '
      '2.0', (tester) async {
    await expectFitsCompactPhoneAtDoubleText(
      tester,
      inApp(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xs,
                  children: [
                    const SizedBox(width: 140, height: 28),
                    AppModeSwitch(
                      mode: AppMode.cinema,
                      serverConnected: false,
                      onChanged: (_) {},
                    ),
                  ],
                ),
              ),
              AppIconButton(
                icon: Icons.info_outline_rounded,
                semanticLabel: 'About',
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
  });

  testWidgets('with reduced motion, switching modes finishes in one frame', (
    tester,
  ) async {
    reduceMotion(tester);
    Widget buildSwitch(AppMode mode) => inApp(
      Center(
        child: AppModeSwitch(mode: mode, onChanged: (_) {}),
      ),
    );

    await tester.pumpWidget(buildSwitch(AppMode.demo));
    await tester.pumpWidget(buildSwitch(AppMode.cinema));
    await tester.pump();

    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
