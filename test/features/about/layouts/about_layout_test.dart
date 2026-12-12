import 'package:filmbuster/presentation/features/about/bloc/about_cubit.dart';
import 'package:filmbuster/presentation/features/about/layouts/about_layout.dart';
import 'package:filmbuster/presentation/features/about/widgets/app_log_export.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/attribution/attribution_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../support/app.dart';
import '../../../support/mocks.dart';

void main() {
  testWidgets('offers to copy the app log under Diagnostics', (tester) async {
    final repository = MockOpenMovieRepository();
    when(repository.getAll).thenAnswer((_) async => []);
    final cubit = AboutCubit(repository);
    addTearDown(cubit.close);
    await cubit.load();

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: BlocProvider.value(value: cubit, child: const AboutLayout()),
      ),
    );
    await tester.scrollUntilVisible(find.byType(AppLogExport), 200);

    final diagnostics = find.ancestor(
      of: find.text('Diagnostics'),
      matching: find.byType(AttributionSection),
    );
    final copyLog = find.descendant(
      of: diagnostics,
      matching: find.text('Copy app log'),
    );
    expect(copyLog, findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Diagnostics')).dy,
      lessThan(tester.getTopLeft(copyLog).dy),
    );
    await unmountApp(tester);
  });

  testWidgets('shows the Server section with Change server action in Cinema '
      'mode', (tester) async {
    final repository = MockOpenMovieRepository();
    when(repository.getAll).thenAnswer((_) async => []);
    final cubit = AboutCubit(repository);
    addTearDown(cubit.close);
    await cubit.load();
    var changeTapped = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: BlocProvider.value(
          value: cubit,
          child: AboutLayout(
            serverInfo: AboutServerInfo(
              address: Uri.parse('https://media.home.arpa'),
              isConnected: true,
              featuresSummary: 'Open movies · Library',
              canChangeServer: true,
              onChangeServer: () => changeTapped++,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Server'), findsOneWidget);
    expect(find.text('https://media.home.arpa'), findsOneWidget);
    expect(find.text('Connected · Open movies · Library'), findsOneWidget);
    await tester.tap(find.text('Change server'));
    expect(changeTapped, 1);
    await unmountApp(tester);
  });
}
