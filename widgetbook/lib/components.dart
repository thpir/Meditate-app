import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/domain/models/avatar.dart';
import 'package:meditate_app/domain/models/meditation_duration.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';
import 'package:meditate_app/domain/models/stand_up_interval.dart';
import 'package:meditate_app/domain/models/water_goal.dart';
import 'package:meditate_app/domain/models/water_volume.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:zen_ui/zen_ui.dart';

/// An avatar image of the app. Assets of a dependency live under its package.
AssetImage _avatarImage(Avatar avatar) =>
    AssetImage(avatar.imagePath, package: 'meditate_app');

/// A component that fills its parent's width, laid out as on the screens.
Widget _fullWidth(Widget child) => Padding(
  padding: const EdgeInsets.all(ZenSpacing.s16),
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: ZenSizes.maxContentWidth),
    child: child,
  ),
);

const _dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Each day of a sample week as a part of its longest day.
const _weekShape = [0.5, 0.25, 0.0, 1.0, 0.75, 0.0, 0.35];

/// The minutes above the bars, as the history screen shows them: nothing
/// for a day without minutes.
List<String> _minuteLabels(List<double> minutes) => [
  for (final m in minutes) m == 0 ? '' : '${m.round()}',
];

/// A chart laid out as on the history screen: the content width, 280 high.
Widget _chartBox(Widget chart) =>
    _fullWidth(SizedBox(height: 280, child: chart));

/// The palette colours for a calmer [ZenConfetti]: the light ones show on
/// the canvas, canvas and ink on the white of an avatar photo.
List<Color> _zenConfettiColors(BuildContext context) {
  final colors = ZenTheme.of(context).colors;
  return [
    colors.highlight,
    colors.frame,
    colors.accent,
    colors.menuSurface,
    colors.canvas,
    colors.ink,
  ];
}

/// The components of the zen_ui package, in alphabetical order.
final List<WidgetbookNode> components = [
  WidgetbookComponent(
    name: 'ZenAppBar',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) => Scaffold(
          appBar: ZenAppBar(
            title: context.knobs.string(
              label: 'Title',
              initialValue: 'Water intake',
            ),
            showBack: context.knobs.boolean(
              label: 'Back button',
              initialValue: true,
            ),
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
      WidgetbookUseCase(
        name: 'Home (menu and shortcuts)',
        builder: (context) => Scaffold(
          appBar: ZenAppBar(
            leading: ZenIconButton(
              icon: Icons.menu,
              tooltip: 'Menu',
              onPressed: () {},
            ),
            actions: [
              ZenIconButton(
                icon: Icons.accessibility_new_rounded,
                tooltip: 'Stand-up alert (on)',
                badgeVisible: true,
                onPressed: () {},
              ),
              ZenIconButton(
                icon: Icons.water_drop_outlined,
                tooltip: 'Water intake',
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenAvatar',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) => ZenAvatar(
          size: context.knobs.double.slider(
            label: 'Size',
            initialValue: 300,
            min: 80,
            max: 500,
          ),
          image: _avatarImage(
            context.knobs.object.dropdown<Avatar>(
              label: 'Avatar',
              options: Avatar.values,
              initialOption: Avatar.values[4],
              labelBuilder: (avatar) => avatar.name,
            ),
          ),
          selected: context.knobs.boolean(
            label: 'Selected',
            initialValue: false,
          ),
        ),
      ),
      WidgetbookUseCase(
        name: 'Avatar picker',
        builder: (context) => const _AvatarPicker(),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenBackButton',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) => ZenBackButton(onPressed: () {}),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenBadge',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) => ZenBadge(
          visible: context.knobs.boolean(label: 'Visible', initialValue: true),
          size: context.knobs.double.slider(
            label: 'Size',
            initialValue: ZenSizes.badgeDot,
            min: 4,
            max: 12,
          ),
          child: const Icon(Icons.water_drop_outlined),
        ),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenBarChart',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) {
          final longest = context.knobs.double.slider(
            label: 'Longest day (minutes)',
            initialValue: 30,
            min: 0,
            max: 180,
          );
          final highlighted = context.knobs.object.dropdown<int?>(
            label: 'Highlighted bar',
            options: [null, for (var i = 0; i < 7; i++) i],
            initialOption: 3,
            labelBuilder: (index) => index == null ? 'None' : _dayLabels[index],
          );
          final showValues = context.knobs.boolean(
            label: 'Value labels',
            initialValue: true,
          );
          final minutes = [
            for (final part in _weekShape) (part * longest).roundToDouble(),
          ];
          return _chartBox(
            ZenBarChart(
              values: minutes,
              labels: _dayLabels,
              valueLabels: showValues ? _minuteLabels(minutes) : null,
              highlightedIndex: highlighted,
              axisLabel: context.knobs.string(
                label: 'Axis label',
                initialValue: 'min',
              ),
            ),
          );
        },
      ),
      WidgetbookUseCase(
        name: 'Week of meditation',
        builder: (context) => const _WeekOfMeditation(),
      ),
      WidgetbookUseCase(
        name: 'Empty week',
        builder: (context) => _chartBox(
          ZenBarChart(
            values: List.filled(7, 0),
            labels: _dayLabels,
            valueLabels: List.filled(7, ''),
            axisLabel: 'min',
          ),
        ),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenChip',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) => ZenChip(
          label: context.knobs.string(label: 'Label', initialValue: '200 ml'),
          selected: context.knobs.boolean(
            label: 'Selected',
            initialValue: true,
          ),
          enabled: context.knobs.boolean(label: 'Enabled', initialValue: true),
          onTap: () {},
        ),
      ),
      WidgetbookUseCase(
        name: 'Volume picker',
        builder: (context) => const _VolumePicker(),
      ),
      WidgetbookUseCase(
        name: 'Interval picker',
        builder: (context) => const _IntervalPicker(),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenConfetti',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) {
          final palette = context.knobs.boolean(
            label: 'Zen palette instead of colourful',
            initialValue: false,
          );
          return SizedBox.expand(
            child: ZenConfetti(
              // Switch it off and on to replay the burst.
              active: context.knobs.boolean(
                label: 'Active',
                initialValue: true,
              ),
              alignment: context.knobs.object.dropdown<Alignment>(
                label: 'Alignment',
                options: const [
                  Alignment.topCenter,
                  Alignment.center,
                  Alignment.bottomCenter,
                ],
                labelBuilder: (alignment) => switch (alignment) {
                  Alignment.topCenter => 'Top centre',
                  Alignment.center => 'Centre',
                  _ => 'Bottom centre',
                },
              ),
              colors: palette ? _zenConfettiColors(context) : null,
            ),
          );
        },
      ),
      WidgetbookUseCase(
        name: 'Session complete',
        builder: (context) => const _SessionComplete(),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenConfirmDialog',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        // The dialog itself, without its route: it centres itself.
        builder:
            (context) => ZenConfirmDialog(
              title: context.knobs.string(
                label: 'Title',
                initialValue: 'Leave this session?',
              ),
              message: context.knobs.string(
                label: 'Message',
                initialValue:
                    "Your session stops and can't be continued. The 7 "
                    'minutes so far are saved in your history.',
              ),
              confirmLabel: context.knobs.string(
                label: 'Confirm label',
                initialValue: 'Leave',
              ),
              cancelLabel: context.knobs.string(
                label: 'Cancel label',
                initialValue: 'Keep meditating',
              ),
            ),
      ),
      WidgetbookUseCase(
        name: 'Leaving a session',
        builder: (context) => const _LeaveSessionDemo(),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenDropdown',
    useCases: [
      WidgetbookUseCase(
        name: 'Duration',
        builder: (context) => ZenDropdown<MeditationDuration>(
          entries: [
            for (final duration in MeditationDuration.values)
              DropdownMenuEntry(label: duration.name, value: duration),
          ],
          initialSelection: MeditationDuration.values.first,
          leadingIcon: Icons.timer_outlined,
          enabled: context.knobs.boolean(label: 'Enabled', initialValue: true),
        ),
      ),
      WidgetbookUseCase(
        name: 'Sound',
        builder: (context) => ZenDropdown<MeditationSound>(
          entries: [
            for (final sound in MeditationSound.values)
              DropdownMenuEntry(label: sound.name, value: sound),
          ],
          initialSelection: MeditationSound.values.first,
          leadingIcon: Icons.music_note_rounded,
        ),
      ),
      WidgetbookUseCase(
        name: 'Water goal (full width)',
        builder: (context) => _fullWidth(
          ZenDropdown<WaterGoal>(
            entries: [
              for (final goal in WaterGoal.values)
                DropdownMenuEntry(label: '${goal.name} per day', value: goal),
            ],
            initialSelection: WaterGoal.defaultGoal,
            leadingIcon: Icons.water_drop_outlined,
            expand: true,
          ),
        ),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenIconButton',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) => ZenIconButton(
          icon: Icons.water_drop_outlined,
          tooltip: 'Water intake',
          badgeVisible: context.knobs.boolean(
            label: 'Badge',
            initialValue: false,
          ),
          onPressed: context.knobs.boolean(label: 'Enabled', initialValue: true)
              ? () {}
              : null,
        ),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenLoadingScreen',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) => const ZenLoadingScreen(),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenPressable',
    useCases: [
      WidgetbookUseCase(
        name: 'Building a control',
        builder: (context) => ZenPressable(
          enabled: context.knobs.boolean(label: 'Enabled', initialValue: true),
          semanticLabel: 'Example control',
          onTap: () {},
          builder: (context, states) => ZenRingedPill(
            pressed: states.pressed,
            focused: states.focused,
            padding: const EdgeInsets.symmetric(
              horizontal: ZenSpacing.s16,
              vertical: ZenSpacing.s8,
            ),
            child: Text(
              'Press, or focus with Tab',
              style: ZenTheme.of(context).typography.control,
            ),
          ),
        ),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenProgressRing',
    useCases: [
      WidgetbookUseCase(
        name: 'Session controls',
        builder: (context) {
          final typography = ZenTheme.of(context).typography;
          return ZenProgressRing(
            size: context.knobs.double.slider(
              label: 'Size',
              initialValue: 260,
              min: 120,
              max: 400,
            ),
            progress: context.knobs.double.slider(
              label: 'Progress',
              initialValue: 0.3,
              min: 0,
              max: 1,
              divisions: 100,
              precision: 2,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ZenIconButton(
                  icon: Icons.pause_rounded,
                  tooltip: 'Pause',
                  onPressed: () {},
                ),
                Text('01:30', style: typography.display),
                Text('05:00', style: typography.control),
              ],
            ),
          );
        },
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenRingedCircle',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) => ZenRingedCircle(
          size: context.knobs.double.slider(
            label: 'Size',
            initialValue: 200,
            min: 40,
            max: 500,
          ),
          selected: context.knobs.boolean(
            label: 'Selected',
            initialValue: false,
          ),
          pressed: context.knobs.boolean(label: 'Pressed', initialValue: false),
          focused: context.knobs.boolean(label: 'Focused', initialValue: false),
        ),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenRingedPill',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) {
          final selected = context.knobs.boolean(
            label: 'Selected',
            initialValue: false,
          );
          final typography = ZenTheme.of(context).typography;
          final colors = ZenTheme.of(context).colors;
          return ZenRingedPill(
            compact: context.knobs.boolean(
              label: 'Compact',
              initialValue: false,
            ),
            selected: selected,
            pressed: context.knobs.boolean(
              label: 'Pressed',
              initialValue: false,
            ),
            focused: context.knobs.boolean(
              label: 'Focused',
              initialValue: false,
            ),
            error: context.knobs.boolean(label: 'Error', initialValue: false),
            padding: const EdgeInsets.symmetric(
              horizontal: ZenSpacing.s16,
              vertical: ZenSpacing.s8,
            ),
            child: Text(
              'Pill content',
              style: typography.control.copyWith(
                color: selected ? colors.onInk : colors.ink,
              ),
            ),
          );
        },
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenRoundButton',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) => ZenRoundButton(
          size: context.knobs.double.slider(
            label: 'Size',
            initialValue: 120,
            min: 48,
            max: 160,
          ),
          icon: context.knobs.object.dropdown<IconData>(
            label: 'Icon',
            options: const [
              Icons.play_arrow_rounded,
              Icons.add_rounded,
              Icons.remove_rounded,
            ],
            labelBuilder: (icon) => switch (icon) {
              Icons.play_arrow_rounded => 'Play',
              Icons.add_rounded => 'Add',
              _ => 'Remove',
            },
          ),
          semanticLabel: 'Start meditation',
          enabled: context.knobs.boolean(label: 'Enabled', initialValue: true),
          onTap: () {},
        ),
      ),
      WidgetbookUseCase(
        name: 'Add and remove',
        builder: (context) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ZenRoundButton(
              size: 80,
              icon: Icons.remove_rounded,
              semanticLabel: 'Remove 200 ml',
              onTap: () {},
            ),
            const SizedBox(width: ZenSpacing.buttonPairGap),
            ZenRoundButton(
              size: 80,
              icon: Icons.add_rounded,
              semanticLabel: 'Add 200 ml',
              onTap: () {},
            ),
          ],
        ),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenSelectedBadge',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) => ZenSelectedBadge(
          size: context.knobs.double.slider(
            label: 'Size',
            initialValue: 40,
            min: 16,
            max: 120,
          ),
        ),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenSpinner',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) => const ZenSpinner(),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenTextField',
    useCases: [
      WidgetbookUseCase(
        name: 'Name',
        builder: (context) => _fullWidth(
          ZenTextField(
            leadingIcon: Icons.self_improvement_rounded,
            hintText: context.knobs.string(
              label: 'Hint',
              initialValue: 'Enter your name',
            ),
            errorText: context.knobs.stringOrNull(
              label: 'Error text',
              initialValue: null,
            ),
            enabled: context.knobs.boolean(
              label: 'Enabled',
              initialValue: true,
            ),
          ),
        ),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenTimeField',
    useCases: [
      WidgetbookUseCase(
        name: 'Time window',
        builder: (context) => _fullWidth(
          Row(
            children: [
              Expanded(
                child: ZenTimeField(
                  leadingIcon: Icons.wb_sunny_outlined,
                  caption: context.knobs.string(
                    label: 'Start caption',
                    initialValue: 'From',
                  ),
                  value: context.knobs.string(
                    label: 'Start time',
                    initialValue: '08:00',
                  ),
                  enabled: context.knobs.boolean(
                    label: 'Enabled',
                    initialValue: true,
                  ),
                  onTap: () {},
                ),
              ),
              const SizedBox(width: ZenSpacing.pairGap),
              Expanded(
                child: ZenTimeField(
                  leadingIcon: Icons.nights_stay_outlined,
                  caption: context.knobs.string(
                    label: 'End caption',
                    initialValue: 'Until',
                  ),
                  value: context.knobs.string(
                    label: 'End time',
                    initialValue: '17:00',
                  ),
                  onTap: () {},
                ),
              ),
            ],
          ),
        ),
      ),
      WidgetbookUseCase(
        name: 'Opens the time picker',
        builder: (context) => const _TimePickerDemo(),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'ZenToggleCircle',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) {
          final active = context.knobs.boolean(
            label: 'Active',
            initialValue: true,
          );
          return ZenToggleCircle(
            size: context.knobs.double.slider(
              label: 'Size',
              initialValue: 260,
              min: 60,
              max: 500,
            ),
            active: active,
            icon: Icons.accessibility_new_rounded,
            label: active ? 'On' : 'Off',
            semanticLabel: 'Stand-up alert',
            enabled: context.knobs.boolean(
              label: 'Enabled',
              initialValue: true,
            ),
            onTap: () {},
          );
        },
      ),
      WidgetbookUseCase(
        name: 'Tap to toggle',
        builder: (context) => const _StandUpToggle(),
      ),
    ],
  ),
];

/// A stand-in for the session screen: the back arrow asks with a
/// [ZenConfirmDialog], and the answer shows under the ring. The dialog opens
/// on the use case's `material_ui` navigator: `useRootNavigator: false`.
class _LeaveSessionDemo extends StatefulWidget {
  const _LeaveSessionDemo();

  @override
  State<_LeaveSessionDemo> createState() => _LeaveSessionDemoState();
}

class _LeaveSessionDemoState extends State<_LeaveSessionDemo> {
  var _answer = 'Tap the back arrow';

  Future<void> _confirmLeaving() async {
    final leave = await ZenConfirmDialog.show(
      context,
      title: 'Leave this session?',
      message:
          "Your session stops and can't be continued. The 7 minutes so far "
          'are saved in your history.',
      confirmLabel: 'Leave',
      cancelLabel: 'Keep meditating',
      useRootNavigator: false,
    );
    setState(() => _answer = leave ? 'Left the session' : 'Kept meditating');
  }

  @override
  Widget build(BuildContext context) {
    final typography = ZenTheme.of(context).typography;
    return Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ZenProgressRing(
                size: 240,
                progress: 0.47,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    const Icon(Icons.pause_rounded),
                    Text('07:03', style: typography.display),
                    Text('15:00', style: typography.control),
                  ],
                ),
              ),
              const SizedBox(height: ZenSpacing.sectionGap),
              Text(_answer, style: typography.note),
            ],
          ),
        ),
        Align(
          alignment: Alignment.topLeft,
          child: ZenBackButton(onPressed: _confirmLeaving),
        ),
      ],
    );
  }
}

/// The avatar grid of Pick an avatar; tap an avatar to select it.
class _AvatarPicker extends StatefulWidget {
  const _AvatarPicker();

  @override
  State<_AvatarPicker> createState() => _AvatarPickerState();
}

class _AvatarPickerState extends State<_AvatarPicker> {
  Avatar _selected = Avatar.values[4];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(ZenSpacing.listScreenPadding),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: ZenSpacing.s20,
        runSpacing: ZenSpacing.s20,
        children: [
          for (final avatar in Avatar.values)
            ZenAvatar(
              size: 120,
              image: _avatarImage(avatar),
              selected: avatar == _selected,
              semanticLabel: avatar.name,
              onTap: () => setState(() => _selected = avatar),
            ),
        ],
      ),
    );
  }
}

/// All volumes as on the water intake screen; tap a chip to select it.
class _VolumePicker extends StatefulWidget {
  const _VolumePicker();

  @override
  State<_VolumePicker> createState() => _VolumePickerState();
}

class _VolumePickerState extends State<_VolumePicker> {
  WaterVolume _selected = WaterVolume.defaultVolume;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(ZenSpacing.s16),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: ZenSpacing.chipGap,
        runSpacing: ZenSpacing.chipRunSpacing,
        children: [
          for (final volume in WaterVolume.values)
            ZenChip(
              label: volume.label,
              selected: volume == _selected,
              onTap: () => setState(() => _selected = volume),
            ),
        ],
      ),
    );
  }
}

/// All intervals as on the stand-up alert screen; tap a chip to select it.
class _IntervalPicker extends StatefulWidget {
  const _IntervalPicker();

  @override
  State<_IntervalPicker> createState() => _IntervalPickerState();
}

class _IntervalPickerState extends State<_IntervalPicker> {
  StandUpInterval _selected = StandUpInterval.defaultInterval;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(ZenSpacing.s16),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: ZenSpacing.chipGap,
        runSpacing: ZenSpacing.chipRunSpacing,
        children: [
          for (final interval in StandUpInterval.values)
            ZenChip(
              label: interval.label,
              selected: interval == _selected,
              onTap: () => setState(() => _selected = interval),
            ),
        ],
      ),
    );
  }
}

/// The stand-up alert toggle; tap it to switch between on and off.
class _StandUpToggle extends StatefulWidget {
  const _StandUpToggle();

  @override
  State<_StandUpToggle> createState() => _StandUpToggleState();
}

class _StandUpToggleState extends State<_StandUpToggle> {
  var _active = false;

  @override
  Widget build(BuildContext context) {
    return ZenToggleCircle(
      size: 260,
      active: _active,
      icon: Icons.accessibility_new_rounded,
      label: _active ? 'On' : 'Off',
      semanticLabel: 'Stand-up alert',
      onTap: () => setState(() => _active = !_active),
    );
  }
}

/// The end of a meditation session: the avatar and the completion view,
/// with [ZenConfetti] bursting over it. Tap Start again to replay the burst.
class _SessionComplete extends StatefulWidget {
  const _SessionComplete();

  @override
  State<_SessionComplete> createState() => _SessionCompleteState();
}

class _SessionCompleteState extends State<_SessionComplete> {
  /// A new key per replay gives a fresh, active confetti that bursts.
  var _bursts = 0;

  @override
  Widget build(BuildContext context) {
    final typography = ZenTheme.of(context).typography;
    return Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(ZenSpacing.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ZenAvatar(size: 200, image: _avatarImage(Avatar.values[4])),
                const SizedBox(height: ZenSpacing.sectionGap),
                Text(
                  'Well done, Alex',
                  style: typography.display,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: ZenSpacing.s8),
                Text(
                  'You meditated for '
                  '${MeditationDuration.min15.duration.inMinutes} minutes',
                  style: typography.body,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: ZenSpacing.sectionGap),
                ZenRoundButton(
                  size: 80,
                  icon: Icons.replay_rounded,
                  semanticLabel: 'Start again',
                  onTap: () => setState(() => _bursts++),
                ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: ZenConfetti(key: ValueKey(_bursts), active: true),
        ),
      ],
    );
  }
}

/// A time field that opens the themed time picker.
///
/// Widgetbook's own app is the root navigator and is built on
/// `package:flutter/material.dart`, so a dialog in a use case must open on
/// the use case's `material_ui` navigator: `useRootNavigator: false`.
class _TimePickerDemo extends StatefulWidget {
  const _TimePickerDemo();

  @override
  State<_TimePickerDemo> createState() => _TimePickerDemoState();
}

class _TimePickerDemoState extends State<_TimePickerDemo> {
  var _time = const TimeOfDay(hour: 8, minute: 0);

  Future<void> _pick() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _time,
      useRootNavigator: false,
    );
    if (time != null) {
      setState(() => _time = time);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value =
        '${_time.hour.toString().padLeft(2, '0')}:'
        '${_time.minute.toString().padLeft(2, '0')}';
    return SizedBox(
      width: 200,
      child: ZenTimeField(
        leadingIcon: Icons.wb_sunny_outlined,
        caption: 'From',
        value: value,
        onTap: _pick,
      ),
    );
  }
}

/// The history screen's week switcher above a [ZenBarChart]: tap ‹ and ›
/// to see the bars move. › is disabled at the current week, ‹ at the first.
class _WeekOfMeditation extends StatefulWidget {
  const _WeekOfMeditation();

  @override
  State<_WeekOfMeditation> createState() => _WeekOfMeditationState();
}

class _WeekOfMeditationState extends State<_WeekOfMeditation> {
  static const _weeks = [
    ('16 Nov – 22 Nov', [5.0, 10.0, 0.0, 25.0, 15.0, 0.0, 45.0]),
    ('23 Nov – 29 Nov', [10.0, 0.0, 15.0, 20.0, 0.0, 30.0, 0.0]),
    ('30 Nov – 6 Dec', [20.0, 15.0, 0.0, 12.0, 0.0, 0.0, 0.0]),
  ];

  var _week = _weeks.length - 1;

  @override
  Widget build(BuildContext context) {
    final typography = ZenTheme.of(context).typography;
    final (label, minutes) = _weeks[_week];
    final isCurrentWeek = _week == _weeks.length - 1;
    final total = minutes.fold(0, (sum, m) => sum + m.round());
    return _fullWidth(
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ZenIconButton(
                icon: Icons.chevron_left_rounded,
                tooltip: 'Previous week',
                onPressed: _week > 0 ? () => setState(() => _week--) : null,
              ),
              const SizedBox(width: ZenSpacing.pairGap),
              Flexible(
                child: Text(
                  label,
                  style: typography.heading,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: ZenSpacing.pairGap),
              ZenIconButton(
                icon: Icons.chevron_right_rounded,
                tooltip: 'Next week',
                onPressed: isCurrentWeek ? null : () => setState(() => _week++),
              ),
            ],
          ),
          const SizedBox(height: ZenSpacing.sectionGap),
          SizedBox(
            height: 280,
            child: ZenBarChart(
              values: minutes,
              labels: _dayLabels,
              valueLabels: _minuteLabels(minutes),
              // Today is Thursday; it has minutes, so it is highlighted.
              highlightedIndex: isCurrentWeek ? 3 : null,
              axisLabel: 'min',
            ),
          ),
          const SizedBox(height: ZenSpacing.sectionGap),
          Text(
            '$total ${total == 1 ? 'minute' : 'minutes'} in total',
            style: typography.display,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
