import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/meditation_history_repository.dart';
import 'package:meditate_app/ui/meditation_history/widgets/meditation_history_screen.dart';
import 'package:provider/provider.dart';
import 'package:zen_ui/zen_ui.dart';

import '../../data/services/fake_database_service.dart';

void main() {
  late MeditationHistoryRepository history;

  setUp(() async {
    history = MeditationHistoryRepository(
      databaseService: FakeDatabaseService(),
    );
    final now = DateTime.now();
    await history.recordSession(
      startedAt: DateTime(now.year, now.month, now.day, 0, 1),
      duration: const Duration(minutes: 12),
      plannedDuration: const Duration(minutes: 15),
    );
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    required Size size,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: history,
        child: MaterialApp(
          theme: ZenTheme.materialTheme(),
          builder:
              (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!,
              ),
          home: const MeditationHistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final (name, size) in [
    ('portrait', const Size(360, 640)),
    ('landscape', const Size(640, 360)),
  ]) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets('fits in $name at text scale $textScale', (tester) async {
        await pumpScreen(tester, size: size, textScale: textScale);

        expect(tester.takeException(), isNull);
        expect(find.byType(ZenBarChart), findsOneWidget);
        expect(find.text('12 minutes in total'), findsOneWidget);
        if (name == 'portrait') {
          expect(
            tester.getSize(find.byType(ZenBarChart)).height,
            greaterThanOrEqualTo(ZenBarChart.defaultHeight),
          );
        }
      });
    }
  }

  testWidgets('in portrait, the chart fills the height that is left', (
    tester,
  ) async {
    await pumpScreen(tester, size: const Size(360, 800));

    expect(
      tester.getSize(find.byType(ZenBarChart)).height,
      greaterThan(ZenBarChart.defaultHeight + 100),
    );
  });

  testWidgets('today is in ink, and › is disabled at the current week', (
    tester,
  ) async {
    await pumpScreen(tester, size: const Size(360, 640));

    final chart = tester.widget<ZenBarChart>(find.byType(ZenBarChart));
    expect(chart.highlightedIndex, DateTime.now().weekday - DateTime.monday);
    final next = tester.widget<ZenIconButton>(
      find.widgetWithIcon(ZenIconButton, Icons.chevron_right_rounded),
    );
    expect(next.onPressed, isNull);
    final previous = tester.widget<ZenIconButton>(
      find.widgetWithIcon(ZenIconButton, Icons.chevron_left_rounded),
    );
    expect(previous.onPressed, isNull);
  });
}
