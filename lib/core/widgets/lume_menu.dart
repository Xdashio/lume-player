import 'dart:async';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// One line of a [LumeMenu]: an item, a submenu or a divider.
sealed class LumeMenuEntry {
  const LumeMenuEntry();
}

/// An item that runs [onSelected] and closes the menu.
final class LumeMenuItem extends LumeMenuEntry {
  const LumeMenuItem({
    required this.label,
    this.onSelected,
    this.icon,
    this.selected,
    this.shortcut,
    this.trailing,
    this.id,
  });

  final String label;

  /// Null greys the item out.
  final VoidCallback? onSelected;
  final IconData? icon;

  /// Null leaves no room for a check. False keeps the room, so a list of
  /// choices lines up; true shows the check.
  final bool? selected;
  final MenuSerializableShortcut? shortcut;

  /// Drawn at the end, like the sort direction arrow.
  final Widget? trailing;

  /// Becomes the item's [ValueKey], for tests and screen readers.
  final String? id;
}

/// An item that opens [children] beside it.
final class LumeSubmenu extends LumeMenuEntry {
  const LumeSubmenu({
    required this.label,
    required this.children,
    this.icon,
    this.id,
  });

  final String label;
  final List<LumeMenuEntry> children;
  final IconData? icon;
  final String? id;
}

/// A thin line between groups of items.
final class LumeMenuDivider extends LumeMenuEntry {
  const LumeMenuDivider();
}

/// Lume's one menu (docs/06 — Menu, D-18): every context and overflow
/// menu builds from [entries]. A submenu stays open while the pointer
/// heads for it across other items, inside the "safe triangle" from the
/// pointer to the submenu's near edge. Resting there for
/// [LumeMotion.menuDwell] lets the item under the pointer take over;
/// outside the triangle another item takes over after
/// [LumeMotion.menuSwitch]. The keyboard works as in any menu: arrows
/// move, Right opens a submenu, Left and Escape close it.
class LumeMenu extends StatefulWidget {
  const LumeMenu({
    required this.entries,
    this.controller,
    this.builder,
    this.child,
    this.onOpen,
    this.onClose,
    this.minWidth,
    this.maxWidth,
    super.key,
  });

  final List<LumeMenuEntry> entries;

  /// Makes the menu at least this wide, as wide as the field it opens
  /// from (`LumeSelect`).
  final double? minWidth;

  /// Keeps the menu no wider than this; longer labels end in "…" and show
  /// the whole label in a tooltip (UX-15, long audio device names).
  final double? maxWidth;

  /// Opens and closes the menu, as for a [MenuAnchor].
  final MenuController? controller;

  /// Builds what the menu is anchored to, as for a [MenuAnchor].
  final MenuAnchorChildBuilder? builder;
  final Widget? child;
  final VoidCallback? onOpen;
  final VoidCallback? onClose;

  @override
  State<LumeMenu> createState() => _LumeMenuState();
}

class _LumeMenuState extends State<LumeMenu> {
  final _panel = MenuPanelIntent();

  @override
  void dispose() {
    _panel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MenuAnchor(
    controller: widget.controller,
    consumeOutsideTap: true,
    // Without this the panel lays out unconstrained and only clips.
    crossAxisUnconstrained: widget.maxWidth == null,
    style: switch (widget.maxWidth) {
      final width? => MenuStyle(
        maximumSize: WidgetStatePropertyAll(Size(width, double.infinity)),
      ),
      null => null,
    },
    onOpen: widget.onOpen,
    onClose: () {
      _panel.reset();
      widget.onClose?.call();
    },
    menuChildren: [
      ...buildLumeMenuEntries(widget.entries, _panel),
      // The panel sizes to its widest child (a MenuStyle minimumSize only
      // grows the box around it), so a zero-height strut sets the width.
      if (widget.minWidth case final width?)
        SizedBox(width: width - 2 * LumeSpacing.xs, height: 0),
    ],
    builder: widget.builder,
    child: widget.child,
  );
}

/// A [LumeMenu] that opens where the pointer right-clicks [child], or
/// from [controller] (a "…" button, Shift+F10).
class LumeContextMenu extends StatelessWidget {
  const LumeContextMenu({
    required this.entries,
    required this.controller,
    required this.child,
    super.key,
  });

  final List<LumeMenuEntry> entries;
  final MenuController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) => LumeMenu(
    controller: controller,
    entries: entries,
    child: GestureDetector(
      behavior: HitTestBehavior.translucent,
      onSecondaryTapUp: (details) =>
          controller.open(position: details.localPosition),
      child: child,
    ),
  );
}

/// A [LumeMenu] behind a button: an icon button, or [label] when given.
class LumeMenuButton extends StatelessWidget {
  const LumeMenuButton({
    required this.entries,
    required this.tooltip,
    this.icon,
    this.label,
    this.buttonKey,
    super.key,
  }) : assert(icon != null || label != null, 'an icon or a label');

  final List<LumeMenuEntry> entries;
  final String tooltip;
  final Widget? icon;

  /// Drawn in place of the icon button, as a pressable row.
  final Widget? label;

  /// Key on the button itself, for tests.
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) => LumeMenu(
    entries: entries,
    builder: (context, controller, _) {
      void toggle() =>
          controller.isOpen ? controller.close() : controller.open();
      final label = this.label;
      if (label == null) {
        return IconButton(
          key: buttonKey,
          tooltip: tooltip,
          padding: EdgeInsets.zero,
          icon: icon!,
          onPressed: toggle,
        );
      }
      return Tooltip(
        message: tooltip,
        child: InkWell(
          key: buttonKey,
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          onTap: toggle,
          child: label,
        ),
      );
    },
  );
}

/// The widgets for [entries] in one menu panel.
List<Widget> buildLumeMenuEntries(
  List<LumeMenuEntry> entries,
  MenuPanelIntent panel,
) => [
  for (final entry in entries)
    switch (entry) {
      LumeMenuItem() => _ItemButton(entry: entry, panel: panel),
      LumeSubmenu() => _SubmenuButton(entry: entry, panel: panel),
      LumeMenuDivider() => const Padding(
        padding: EdgeInsets.symmetric(vertical: LumeSpacing.xs),
        child: Divider(height: 1),
      ),
    },
];

/// True when [point] lies in the triangle from [apex] to the near edge
/// of [submenu]: the pointer is heading for the submenu.
bool insideSafeTriangle({
  required Offset apex,
  required Offset point,
  required Rect submenu,
}) {
  final x = (apex.dx - submenu.left).abs() <= (apex.dx - submenu.right).abs()
      ? submenu.left
      : submenu.right;
  final a = apex;
  final b = Offset(x, submenu.top);
  final c = Offset(x, submenu.bottom);
  double side(Offset p, Offset q, Offset r) =>
      (p.dx - r.dx) * (q.dy - r.dy) - (q.dx - r.dx) * (p.dy - r.dy);
  final d1 = side(point, a, b);
  final d2 = side(point, b, c);
  final d3 = side(point, c, a);
  final negative = d1 < 0 || d2 < 0 || d3 < 0;
  final positive = d1 > 0 || d2 > 0 || d3 > 0;
  return !(negative && positive);
}

/// Whether the latest input was the pointer moving, not a key. Hover
/// gating only ever holds pointer moves; keys move focus at once.
abstract final class _LastInput {
  static int _seq = 0;
  static int _pointer = 0;
  static int _key = 0;

  static bool get pointer => _pointer > _key;

  static void pointerMoved() => _pointer = ++_seq;

  static bool _onKey(KeyEvent event) {
    // Desktop embedders send made-up key events to keep modifier and lock
    // keys in step with the pointer; only real presses count.
    if (!event.synthesized) _key = ++_seq;
    return false;
  }

  /// Listens to the keys; safe to call again, the handler is added once.
  static void listen() {
    HardwareKeyboard.instance
      ..removeHandler(_onKey)
      ..addHandler(_onKey);
  }
}

/// Hover intent for one menu panel: which of its submenus is open, where
/// the pointer is, and which item waits to take over.
class MenuPanelIntent {
  MenuPanelIntent() {
    _LastInput.listen();
  }

  final _items = <_GatedState>{};
  _SubmenuButtonState? _open;
  Offset? _previous;
  Offset? _last;
  _GatedState? _waiting;
  bool? _waitingInside;
  Timer? _timer;

  /// The panel's bounds on screen, from its items.
  Rect? get bounds {
    Rect? all;
    for (final item in _items) {
      final rect = item.globalRect;
      if (rect == null) continue;
      all = all == null ? rect : all.expandToInclude(rect);
    }
    return all?.inflate(LumeSpacing.xs);
  }

  void _moved(Offset position) {
    _LastInput.pointerMoved();
    _previous = _last;
    _last = position;
    if (_waiting != null) _schedule();
  }

  /// Whether [item] may take focus now. Held only while a sibling
  /// submenu is open and the pointer moved there.
  bool _mayFocus(_GatedState item) {
    final open = _open;
    if (open == null || identical(open, item) || !_LastInput.pointer) {
      return true;
    }
    _waiting = item;
    _waitingInside = null;
    _schedule();
    return false;
  }

  void _schedule() {
    final inside = _headingForSubmenu();
    // Inside the triangle every move starts the rest over; outside, the
    // short delay runs from the first move out.
    if (inside || inside != _waitingInside || _timer == null) {
      _timer?.cancel();
      _timer = Timer(
        inside ? LumeMotion.menuDwell : LumeMotion.menuSwitch,
        _takeOver,
      );
    }
    _waitingInside = inside;
  }

  bool _headingForSubmenu() {
    final rect = _open?._panel.bounds;
    final point = _last;
    if (rect == null || point == null) return false;
    return insideSafeTriangle(
      apex: _previous ?? point,
      point: point,
      submenu: rect,
    );
  }

  void _takeOver() {
    final item = _waiting;
    _cancel();
    if (item != null && item.mounted && item.hovered) item.focusNow();
  }

  void _left(_GatedState item) {
    if (identical(_waiting, item)) _cancel();
  }

  void _cancel() {
    _timer?.cancel();
    _timer = null;
    _waiting = null;
    _waitingInside = null;
  }

  // ignore: use_setters_to_change_properties, paired with _closed.
  void _opened(_SubmenuButtonState submenu) => _open = submenu;

  void _closed(_SubmenuButtonState submenu) {
    if (identical(_open, submenu)) _open = null;
  }

  /// Forgets the pointer and any waiting item, as the menu closes.
  void reset() {
    _cancel();
    _previous = null;
    _last = null;
  }

  void dispose() => _cancel();
}

/// A focus node that asks its panel before taking focus from a hover.
class _GatedFocusNode extends FocusNode {
  _GatedFocusNode(this._owner, {super.debugLabel});

  final _GatedState _owner;

  @override
  void requestFocus([FocusNode? node]) {
    if (node != null || _owner.panel._mayFocus(_owner)) {
      super.requestFocus(node);
    }
  }

  void focusNow() => super.requestFocus();
}

/// What an item and a submenu button share: a gated focus node, its
/// place on screen, and whether the pointer is over it.
mixin _GatedState<T extends StatefulWidget> on State<T> {
  MenuPanelIntent get panel;

  /// The accent ring on the focused item, only when the keys moved
  /// focus there; under the pointer the fill alone shows it.
  ButtonStyle ringStyle(BuildContext context) => ButtonStyle(
    side: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.focused) && !_LastInput.pointer
          ? BorderSide(color: context.lume.accent, width: LumeSizes.focusRing)
          // Not null: null would fall through to the text button ring.
          : BorderSide.none,
    ),
  );

  late final _GatedFocusNode node = _GatedFocusNode(this, debugLabel: '$T');
  bool hovered = false;

  Rect? get globalRect {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  void focusNow() => node.focusNow();

  @override
  void initState() {
    super.initState();
    panel._items.add(this);
  }

  @override
  void dispose() {
    panel
      .._items.remove(this)
      .._left(this);
    node.dispose();
    super.dispose();
  }

  /// Tracks the pointer over [child]. The enter comes before the
  /// button's own hover, so the panel knows where the pointer is when
  /// the button asks for focus.
  Widget tracked(Widget child) => MouseRegion(
    opaque: false,
    onEnter: (event) {
      hovered = true;
      panel._moved(event.position);
    },
    onHover: (event) => panel._moved(event.position),
    onExit: (_) {
      hovered = false;
      panel._left(this);
    },
    child: child,
  );
}

class _ItemButton extends StatefulWidget {
  const _ItemButton({required this.entry, required this.panel});

  final LumeMenuItem entry;
  final MenuPanelIntent panel;

  @override
  State<_ItemButton> createState() => _ItemButtonState();
}

class _ItemButtonState extends State<_ItemButton>
    with _GatedState<_ItemButton> {
  @override
  MenuPanelIntent get panel => widget.panel;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final selected = entry.selected;
    final leading = selected != null
        ? SizedBox(
            width: 16,
            child: selected
                ? Icon(LumeIcons.check, size: 16, color: context.lume.accent)
                : null,
          )
        : entry.icon != null
        ? Icon(entry.icon)
        : null;
    return tracked(
      MenuItemButton(
        key: switch (entry.id) {
          final id? => ValueKey(id),
          null => null,
        },
        focusNode: node,
        style: ringStyle(context),
        leadingIcon: leading,
        trailingIcon: entry.trailing,
        shortcut: entry.shortcut,
        onPressed: entry.onSelected,
        child: FitTooltipText(entry.label),
      ),
    );
  }
}

class _SubmenuButton extends StatefulWidget {
  const _SubmenuButton({required this.entry, required this.panel});

  final LumeSubmenu entry;
  final MenuPanelIntent panel;

  @override
  State<_SubmenuButton> createState() => _SubmenuButtonState();
}

class _SubmenuButtonState extends State<_SubmenuButton>
    with _GatedState<_SubmenuButton> {
  final _panel = MenuPanelIntent();

  @override
  MenuPanelIntent get panel => widget.panel;

  @override
  void dispose() {
    widget.panel._closed(this);
    _panel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    return tracked(
      SubmenuButton(
        key: switch (entry.id) {
          final id? => ValueKey(id),
          null => null,
        },
        focusNode: node,
        style: ringStyle(context),
        leadingIcon: entry.icon == null ? null : Icon(entry.icon),
        onOpen: () => widget.panel._opened(this),
        onClose: () {
          widget.panel._closed(this);
          _panel.reset();
        },
        menuChildren: buildLumeMenuEntries(entry.children, _panel),
        child: Text(entry.label),
      ),
    );
  }
}

/// One line of [text] that ends in "…" when it doesn't fit, and only then
/// shows the whole of it in a tooltip. It checks after layout, so it works
/// inside a menu that sizes to its widest item.
class FitTooltipText extends StatefulWidget {
  const FitTooltipText(this.text, {this.style, super.key});

  final String text;
  final TextStyle? style;

  @override
  State<FitTooltipText> createState() => _FitTooltipTextState();
}

class _FitTooltipTextState extends State<FitTooltipText> {
  final _line = GlobalKey();
  bool _cut = false;

  void _check(Duration _) {
    if (!mounted) return;
    final box = _line.currentContext?.findRenderObject();
    final cut = box is RenderParagraph && box.didExceedMaxLines;
    if (cut != _cut) setState(() => _cut = cut);
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback(_check);
    final line = Text(
      widget.text,
      key: _line,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: widget.style,
    );
    return _cut ? Tooltip(message: widget.text, child: line) : line;
  }
}
