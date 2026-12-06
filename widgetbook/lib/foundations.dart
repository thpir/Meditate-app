import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:zen_ui/zen_ui.dart';

/// The tokens of zen_ui: colors, type roles and spacing.
final List<WidgetbookNode> foundations = [
  WidgetbookComponent(
    name: 'Colors',
    useCases: [
      WidgetbookUseCase(
        name: 'Palette',
        builder: (context) => const _Palette(),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'Typography',
    useCases: [
      WidgetbookUseCase(
        name: 'Type roles',
        builder: (context) => const _Typography(),
      ),
    ],
  ),
  WidgetbookComponent(
    name: 'Spacing',
    useCases: [
      WidgetbookUseCase(name: 'Scale', builder: (context) => const _Spacing()),
    ],
  ),
];

/// A small uppercase label above a sample.
class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final zen = ZenTheme.of(context);
    return Text(
      text,
      style: zen.typography.caption.copyWith(
        color: zen.colors.ink.withValues(alpha: 0.7),
        letterSpacing: 1,
      ),
    );
  }
}

class _Palette extends StatelessWidget {
  const _Palette();

  static String _hex(Color color) =>
      '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  @override
  Widget build(BuildContext context) {
    final zen = ZenTheme.of(context);
    final colors = zen.colors;
    final swatches = <(String, String, Color)>[
      ('canvas', 'Screens, app bars, inner borders', colors.canvas),
      ('frame', 'Outer rings, selected badge', colors.frame),
      ('highlight', 'Light end of the gradient', colors.highlight),
      ('ink', 'Text, icons, selected fill', colors.ink),
      ('onInk', 'Text and icons on ink', colors.onInk),
      ('accent', 'Wave crest of the water', colors.accent),
      ('menuSurface', 'Menus, dropdown lists, pickers', colors.menuSurface),
      ('attention', 'Small markers only', colors.attention),
      ('attentionSurface', 'Not used yet', colors.attentionSurface),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(ZenSpacing.s24),
      child: Wrap(
        spacing: ZenSpacing.s16,
        runSpacing: ZenSpacing.s16,
        children: [
          for (final (name, use, color) in swatches)
            SizedBox(
              width: 160,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 90,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: ZenRadii.pillInner,
                      border: Border.all(
                        color: colors.ink,
                        width: ZenSizes.border,
                      ),
                    ),
                  ),
                  const SizedBox(height: ZenSpacing.s8),
                  Text('ZenColors.$name', style: zen.typography.chip),
                  Text(_hex(color), style: zen.typography.note),
                  Text(use, style: zen.typography.caption),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Typography extends StatelessWidget {
  const _Typography();

  static const _samples = {
    'display': 'Welcome Gimli · 00:12 · 1.20 L / 2.00 L',
    'title': 'User settings',
    'value': '08:00',
    'heading': 'Active between',
    'control': '5 minutes',
    'body': 'Train your mindfulness',
    'chip': '200 ml',
    'note': 'Notifications are blocked for this app.',
    'caption': 'From',
  };

  @override
  Widget build(BuildContext context) {
    final typography = ZenTheme.of(context).typography;
    return ListView(
      padding: const EdgeInsets.all(ZenSpacing.s24),
      children: [
        for (final (name, style) in typography.roles) ...[
          _Label(
            '$name · ${style.fontSize!.round()} · '
            '${style.fontWeight == FontWeight.bold ? 'Bold' : 'Regular'}',
          ),
          Text(_samples[name] ?? name, style: style),
          const SizedBox(height: ZenSpacing.s16),
        ],
        const _Label('body · italic (bundled, not used yet)'),
        Text(
          'Train your mindfulness',
          style: typography.body.copyWith(fontStyle: FontStyle.italic),
        ),
      ],
    );
  }
}

class _Spacing extends StatelessWidget {
  const _Spacing();

  static const _scale = <(String, double)>[
    ('s4', ZenSpacing.s4),
    ('s8 · chipGap', ZenSpacing.s8),
    ('s12 · pairGap', ZenSpacing.s12),
    ('s16 · listScreenPadding', ZenSpacing.s16),
    ('s20 · stackGap', ZenSpacing.s20),
    ('s24 · sectionGap', ZenSpacing.s24),
    ('s32 · screenPadding, mainGap', ZenSpacing.s32),
    ('s48 · buttonPairGap', ZenSpacing.s48),
  ];

  @override
  Widget build(BuildContext context) {
    final zen = ZenTheme.of(context);
    return ListView(
      padding: const EdgeInsets.all(ZenSpacing.s24),
      children: [
        for (final (name, value) in _scale) ...[
          Row(
            children: [
              Container(width: value, height: 24, color: zen.colors.ink),
              const SizedBox(width: ZenSpacing.s12),
              Text(
                '${value.round()} · ZenSpacing.$name',
                style: zen.typography.note,
              ),
            ],
          ),
          const SizedBox(height: ZenSpacing.s12),
        ],
      ],
    );
  }
}
