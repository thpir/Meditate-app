import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/ui/core/theme/app_colors.dart';
import 'package:meditate_app/ui/core/theme/app_theme.dart';
import 'package:meditate_app/ui/core/ui/notification_badge.dart';

void main() {
  Widget host({required bool visible}) => MaterialApp(
    theme: AppTheme.light,
    home: Center(
      child: NotificationBadge(
        visible: visible,
        child: const Icon(Icons.water_drop_outlined),
      ),
    ),
  );

  final icon = find.byIcon(Icons.water_drop_outlined);
  // The dot is the badge's only decorated box.
  final dot = find.descendant(
    of: find.byType(Badge),
    matching: find.byWidgetPredicate(
      (widget) => widget is Container && widget.decoration != null,
    ),
  );

  testWidgets('shows only its child while hidden', (tester) async {
    await tester.pumpWidget(host(visible: false));
    expect(icon, findsOneWidget);
    expect(dot, findsNothing);
  });

  testWidgets('shows a red dot next to its child while visible', (
    tester,
  ) async {
    await tester.pumpWidget(host(visible: true));
    expect(icon, findsOneWidget);
    expect(dot, findsOneWidget);
    final badge = tester.widget<Badge>(find.byType(Badge));
    expect(badge.label, isNull);
    expect(badge.backgroundColor, AppColors.onError);
  });

  testWidgets('is a small dot inside the top-right corner of its child', (
    tester,
  ) async {
    await tester.pumpWidget(host(visible: true));
    final iconRect = tester.getRect(icon);
    final dotRect = tester.getRect(dot);
    expect(dotRect.size, const Size(6, 6));
    expect(dotRect.topRight, iconRect.topRight);
  });
}
