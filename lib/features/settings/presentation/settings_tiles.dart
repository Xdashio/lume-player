import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/lume_select.dart';
import 'package:material_ui/material_ui.dart';

/// One Settings section (D-08): its name as the page title, then plain
/// rows with a hairline under each. No card. A [group] is a part of a page
/// under the page's own title (UX-11: Music under Audio & music), so its
/// name is a smaller heading.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    required this.title,
    required this.children,
    this.group = false,
    super.key,
  });

  final String title;

  /// The rows; a divider goes under each.
  final List<Widget> children;

  /// Whether this is a part of a page rather than the page itself.
  final bool group;

  @override
  Widget build(BuildContext context) {
    final heading = Semantics(
      header: true,
      child: Text(
        title,
        style: (group ? LumeType.title : LumeType.titleL).copyWith(
          color: context.lume.textPrimary,
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (group)
          Padding(
            padding: const EdgeInsets.only(top: LumeSpacing.xl),
            child: heading,
          )
        else
          SizedBox(
            height: LumeLayout.headerHeight,
            child: Align(alignment: Alignment.centerLeft, child: heading),
          ),
        const SizedBox(height: LumeSpacing.sm),
        for (final child in children) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: LumeSpacing.lg),
            child: child,
          ),
          Divider(height: 1, color: context.lume.divider),
        ],
        const SizedBox(height: LumeSpacing.lg),
      ],
    );
  }
}

/// A setting's name with a line under it saying what it does.
class SettingsLabel extends StatelessWidget {
  const SettingsLabel({required this.title, this.hint, super.key});

  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: LumeType.body.copyWith(color: context.lume.textPrimary),
      ),
      if (hint case final hint?)
        Text(
          hint,
          style: LumeType.caption.copyWith(color: context.lume.textSecondary),
        ),
    ],
  );
}

/// A setting with its control on the right (a switch, a menu, a button).
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    required this.title,
    required this.trailing,
    this.hint,
    super.key,
  });

  final String title;
  final String? hint;
  final Widget trailing;

  // One node, so a screen reader reads the control with its name.
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      children: [
        Expanded(
          child: SettingsLabel(title: title, hint: hint),
        ),
        const SizedBox(width: LumeSpacing.md),
        trailing,
      ],
    ),
  );
}

/// A setting whose control is wider (segments, a list): beside the name
/// when there is room, else under it.
class SettingsBlock extends StatelessWidget {
  const SettingsBlock({
    required this.title,
    required this.child,
    this.hint,
    super.key,
  });

  final String title;
  final String? hint;
  final Widget child;

  /// From this width the control sits beside the name.
  static const sideBySideFrom = 560.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final label = SettingsLabel(title: title, hint: hint);
      if (constraints.maxWidth >= sideBySideFrom) {
        return Row(
          children: [
            Expanded(child: label),
            const SizedBox(width: LumeSpacing.lg),
            child,
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label,
          const SizedBox(height: LumeSpacing.md),
          child,
        ],
      );
    },
  );
}

/// A one-of-a-few choice drawn as segments.
class SettingsSegments<T extends Object> extends StatelessWidget {
  const SettingsSegments({
    required this.values,
    required this.labels,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final List<T> values;
  final List<String> labels;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => SegmentedButton<T>(
    showSelectedIcon: false,
    segments: [
      for (var i = 0; i < values.length; i++)
        ButtonSegment(value: values[i], label: Text(labels[i])),
    ],
    selected: {selected},
    onSelectionChanged: (choice) => onChanged(choice.single),
  );
}

/// A choice from a longer list, as a [LumeSelect] (UX-10: it was a
/// Material drop-down, unlike every other control).
class SettingsDropdown<T> extends StatelessWidget {
  const SettingsDropdown({
    required this.values,
    required this.label,
    required this.selected,
    required this.onChanged,
    this.semanticLabel,
    super.key,
  });

  final List<T> values;
  final String Function(T value) label;
  final T selected;
  final ValueChanged<T> onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => LumeSelect<T>(
    values: values,
    label: label,
    selected: selected,
    onChanged: onChanged,
    semanticLabel: semanticLabel,
    width: LumeSizes.settingsSelect,
  );
}
