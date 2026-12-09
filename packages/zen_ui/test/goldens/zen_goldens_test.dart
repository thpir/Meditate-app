// Golden images of every component in each of its states, with the real
// Nunito font. Goldens depend on the platform's text rendering, so they are
// made and checked on macOS only. After an intended visual change, run
// `flutter test --update-goldens test/goldens` and review the new images.
@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zen_ui/zen_ui.dart';

import '../helpers.dart';

/// Pumps [children] in a wrapping row on the canvas and compares it with
/// `<name>.png`.
Future<void> _gallery(
  WidgetTester tester,
  String name,
  List<Widget> children, {
  Size size = const Size(420, 300),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ZenTheme.materialTheme(),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(ZenSpacing.s16),
          child: Wrap(
            spacing: ZenSpacing.s16,
            runSpacing: ZenSpacing.s16,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: children,
          ),
        ),
      ),
    ),
  );
  // Long enough for every state change; a spinner never settles.
  await tester.pump(const Duration(seconds: 1));
  await expectLater(find.byType(Scaffold), matchesGoldenFile('$name.png'));
}

void main() {
  setUpAll(loadZenFonts);

  testWidgets('ringed building blocks', (tester) async {
    await _gallery(tester, 'ringed', const [
      ZenRingedCircle(size: 100),
      ZenRingedCircle(size: 100, selected: true),
      ZenRingedPill(
        padding: EdgeInsets.all(ZenSpacing.s16),
        child: Text('Pill'),
      ),
      ZenRingedPill(
        compact: true,
        selected: true,
        padding: EdgeInsets.all(ZenSpacing.s8),
        child: Text('Compact'),
      ),
    ]);
  });

  testWidgets('round buttons and toggle circles', (tester) async {
    await _gallery(tester, 'circles', [
      const ZenRoundButton(
        size: 80,
        icon: Icons.add_rounded,
        semanticLabel: 'Add',
      ),
      const ZenRoundButton(
        size: 120,
        icon: Icons.play_arrow_rounded,
        semanticLabel: 'Start',
      ),
      const ZenToggleCircle(
        size: 120,
        active: false,
        icon: Icons.accessibility_new_rounded,
        label: 'Off',
      ),
      const ZenToggleCircle(
        size: 120,
        active: true,
        icon: Icons.accessibility_new_rounded,
        label: 'On',
      ),
    ]);
  });

  testWidgets('avatars', (tester) async {
    await _gallery(tester, 'avatars', [
      ZenAvatar(size: 120, image: transparentImage),
      ZenAvatar(
        size: 120,
        image: transparentImage,
        selected: true,
        semanticLabel: 'Selected',
        onTap: () {},
      ),
      const ZenSelectedBadge(size: 40),
    ]);
  });

  testWidgets('fields', (tester) async {
    await _gallery(tester, 'fields', size: const Size(420, 420), [
      const ZenTextField(
        leadingIcon: Icons.person_outline_rounded,
        hintText: 'Enter your name',
      ),
      ZenTextField(
        leadingIcon: Icons.person_outline_rounded,
        controller: TextEditingController(text: 'Gimli'),
      ),
      const ZenDropdown<int>(
        leadingIcon: Icons.timer_outlined,
        initialSelection: 5,
        entries: [
          DropdownMenuEntry(value: 5, label: '5 minutes'),
          DropdownMenuEntry(value: 10, label: '10 minutes'),
        ],
      ),
      const SizedBox(
        width: 180,
        child: ZenTimeField(
          leadingIcon: Icons.wb_sunny_outlined,
          caption: 'From',
          value: '08:00',
        ),
      ),
    ]);
  });

  testWidgets('chips, badges and spinner', (tester) async {
    await _gallery(tester, 'small', [
      const ZenChip(label: '200 ml'),
      const ZenChip(label: '250 ml', selected: true),
      const ZenBadge(visible: true, child: Icon(Icons.water_drop_outlined)),
      ZenIconButton(
        icon: Icons.accessibility_new_rounded,
        tooltip: 'Stand-up alert',
        badgeVisible: true,
        onPressed: () {},
      ),
      const ZenIconButton(
        icon: Icons.chevron_right_rounded,
        tooltip: 'Next week',
      ),
      const ZenBackButton(),
      const SizedBox.square(dimension: 48, child: ZenSpinner()),
    ]);
  });

  testWidgets('states', (tester) async {
    const pad = EdgeInsets.symmetric(
      horizontal: ZenSpacing.s16,
      vertical: ZenSpacing.s8,
    );
    await _gallery(tester, 'states', size: const Size(420, 480), [
      // Disabled.
      ZenChip(label: 'Disabled', enabled: false, onTap: () {}),
      ZenRoundButton(
        size: 64,
        icon: Icons.add_rounded,
        semanticLabel: 'Add',
        enabled: false,
        onTap: () {},
      ),
      // Pressed, and pressed while selected.
      const ZenRingedPill(pressed: true, padding: pad, child: Text('Pressed')),
      const ZenRingedCircle(size: 64, pressed: true),
      // Focus, also when selected.
      const ZenRingedPill(focused: true, padding: pad, child: Text('Focus')),
      const ZenRingedPill(
        focused: true,
        selected: true,
        compact: true,
        padding: pad,
        child: SizedBox(width: 40, height: 16),
      ),
      const ZenRingedCircle(size: 64, focused: true),
      const ZenRingedCircle(size: 64, focused: true, selected: true),
      // Error, and a disabled field.
      const ZenTextField(
        leadingIcon: Icons.self_improvement_rounded,
        hintText: 'Enter your name',
        errorText: 'Use at most 20 characters.',
      ),
      const ZenTextField(
        leadingIcon: Icons.self_improvement_rounded,
        hintText: 'Disabled',
        enabled: false,
      ),
    ]);
  });

  testWidgets('bar chart', (tester) async {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    await _gallery(tester, 'bar_chart', size: const Size(420, 560), [
      // A week with today highlighted.
      const SizedBox(
        width: 380,
        height: 240,
        child: ZenBarChart(
          values: [20, 15, 0, 12, 0, 0, 0],
          labels: days,
          valueLabels: ['20', '15', '', '12', '', '', ''],
          highlightedIndex: 3,
          axisLabel: 'min',
        ),
      ),
      // One long day next to a 1-minute day, and an empty week, narrow.
      const SizedBox(
        width: 230,
        height: 240,
        child: ZenBarChart(
          values: [0, 1, 0, 0, 90, 0, 10],
          labels: days,
          valueLabels: ['', '1', '', '', '90', '', '10'],
          axisLabel: 'min',
        ),
      ),
      SizedBox(
        width: 120,
        height: 240,
        child: ZenBarChart(
          values: List.filled(7, 0),
          labels: days,
          axisLabel: 'min',
        ),
      ),
    ]);
  });

  testWidgets('progress ring', (tester) async {
    await _gallery(tester, 'progress_ring', size: const Size(300, 300), [
      ZenProgressRing(
        size: 260,
        progress: 0.3,
        child: Text('07:00', style: ZenTypography.light.display),
      ),
    ]);
  });

  testWidgets('confirm dialog', (tester) async {
    tester.view.physicalSize = const Size(420, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ZenTheme.materialTheme(),
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: Center(
                child: TextButton(
                  onPressed:
                      () => ZenConfirmDialog.show(
                        context,
                        title: 'Leave this session?',
                        message:
                            "Your session stops and can't be continued. The "
                            '7 minutes so far are saved in your history.',
                        confirmLabel: 'Leave',
                        cancelLabel: 'Keep meditating',
                      ),
                  child: const Text('Open'),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('confirm_dialog.png'),
    );
  });

  testWidgets('app bar', (tester) async {
    tester.view.physicalSize = const Size(420, 120);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ZenTheme.materialTheme(),
        home: Scaffold(
          appBar: ZenAppBar(
            title: 'Water intake',
            actions: [
              ZenIconButton(
                icon: Icons.notifications_none_rounded,
                tooltip: 'Water alert',
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await expectLater(find.byType(Scaffold), matchesGoldenFile('app_bar.png'));
  });

  testWidgets('type roles', (tester) async {
    const typography = ZenTypography.light;
    await _gallery(tester, 'typography', size: const Size(420, 420), [
      for (final (name, style) in typography.roles)
        SizedBox(width: 380, child: Text('$name · Breathe in', style: style)),
    ]);
  });
}
