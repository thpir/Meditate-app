import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:zen_ui/zen_ui.dart';

// Proposals that wait for the developer's approval: see DESIGN.md ›
// Proposed. They are mock-ups built here, not part of zen_ui. Once approved,
// a proposal moves into the component, its demo moves to components.dart,
// and its entry here is removed.
//
// Adding one: a WidgetbookComponent named after its number ('P7 …'), with
// use cases that show a ProposalPage, usually comparing the current and the
// proposed look side by side with ProposalCompare.

/// The proposals, one component per proposal. Empty when nothing waits for
/// approval: the Proposed folder is then left out.
final List<WidgetbookNode> proposed = [];

/// A proposal: what it says, above what it looks like.
class ProposalPage extends StatelessWidget {
  /// Creates a page explaining a proposal in [text], above [child].
  const ProposalPage({required this.text, required this.child, super.key});

  /// What is proposed, and why.
  final String text;

  /// The mock-up, often a [ProposalCompare].
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final typography = ZenTheme.of(context).typography;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(ZenSpacing.s24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Proposal, not in zen_ui yet', style: typography.heading),
              const SizedBox(height: ZenSpacing.s8),
              Text(text, style: typography.note),
              const SizedBox(height: ZenSpacing.s32),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Versions side by side (or wrapped when narrow), each with a caption.
class ProposalCompare extends StatelessWidget {
  /// Creates a comparison of [items]: a caption and a widget each.
  const ProposalCompare({required this.items, super.key});

  /// The versions to compare, such as `('Current', …)` and `('Proposed', …)`.
  final List<(String, Widget)> items;

  @override
  Widget build(BuildContext context) {
    final typography = ZenTheme.of(context).typography;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: ZenSpacing.s32,
      runSpacing: ZenSpacing.s32,
      children: [
        for (final (caption, child) in items)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(caption, style: typography.caption),
              const SizedBox(height: ZenSpacing.s8),
              child,
            ],
          ),
      ],
    );
  }
}
