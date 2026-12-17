import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/settings/presentation/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

/// One Settings section: its caption over a card of rows (docs/07).
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    required this.title,
    required this.children,
    super.key,
  });

  final String title;

  /// The rows; a divider goes between each.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsSectionTitle(title),
          const SizedBox(height: LumeSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(LumeSpacing.lg),
            decoration: BoxDecoration(
              color: context.lume.tile,
              borderRadius: BorderRadius.circular(LumeRadius.md),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) ...[
                    const SizedBox(height: LumeSpacing.lg),
                    Divider(height: 1, color: context.lume.divider),
                    const SizedBox(height: LumeSpacing.lg),
                  ],
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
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

/// A setting with its control under it (segments, a list).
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

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SettingsLabel(title: title, hint: hint),
      const SizedBox(height: LumeSpacing.md),
      child,
    ],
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

/// A choice from a longer list, as a drop-down.
class SettingsDropdown<T> extends StatelessWidget {
  const SettingsDropdown({
    required this.values,
    required this.label,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final List<T> values;
  final String Function(T value) label;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButton<T>(
    value: values.contains(selected) ? selected : null,
    underline: const SizedBox.shrink(),
    items: [
      for (final value in values)
        DropdownMenuItem<T>(
          value: value,
          child: Text(
            label(value),
            style: LumeType.body.copyWith(color: context.lume.textPrimary),
          ),
        ),
    ],
    onChanged: (value) {
      if (value != null) onChanged(value);
    },
  );
}
