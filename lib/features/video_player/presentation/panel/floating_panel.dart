import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/presentation/panel/panel_header.dart';
import 'package:material_ui/material_ui.dart';

/// One page of the floating panel: its title and header action, and how to
/// build its body. The first page (home) has no header.
@immutable
class PanelPage {
  const PanelPage({required this.builder, this.title, this.action});

  /// Header title; `null` for the panel's home page, which has no header.
  final String? title;

  /// Optional right-hand header action (e.g. "Customize", "Reset").
  final Widget? action;

  final WidgetBuilder builder;
}

/// The floating settings card from docs/06 — Floating panel: 274 wide,
/// `panel` background, 1px border, radius lg, panel shadow. At most
/// [LumeSizes.panelMaxHeightFraction] of the window high; pages scroll inside.
class FloatingPanel extends StatelessWidget {
  const FloatingPanel({
    required this.home,
    required this.semanticLabel,
    super.key,
  });

  final PanelPage home;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final maxHeight =
        MediaQuery.sizeOf(context).height * LumeSizes.panelMaxHeightFraction;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: Container(
        width: LumeSizes.panelWidth,
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: BoxDecoration(
          color: context.lume.panel,
          borderRadius: BorderRadius.circular(LumeRadius.lg),
          border: Border.all(color: context.lume.panelBorder),
          boxShadow: LumeElevation.panel,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(LumeRadius.lg),
          child: Material(
            type: MaterialType.transparency,
            child: PanelNavigator(home: home),
          ),
        ),
      ),
    );
  }
}

/// Page stack of the panel. Pushing slides the new page in from the right,
/// popping slides back; with the OS "reduce motion" setting on, pages
/// crossfade instead of sliding.
class PanelNavigator extends StatefulWidget {
  const PanelNavigator({required this.home, super.key});

  final PanelPage home;

  /// The nearest panel's navigator, for pages to push and pop.
  static PanelNavigatorState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_PanelScope>();
    assert(scope != null, 'No PanelNavigator above this context.');
    return scope!.state;
  }

  @override
  State<PanelNavigator> createState() => PanelNavigatorState();
}

class PanelNavigatorState extends State<PanelNavigator> {
  late final List<PanelPage> _stack = [widget.home];
  bool _forward = true;

  /// Number of pages open, home included.
  int get depth => _stack.length;

  void push(PanelPage page) => setState(() {
    _forward = true;
    _stack.add(page);
  });

  /// Back one page. Does nothing on the home page.
  void pop() {
    if (_stack.length == 1) return;
    setState(() {
      _forward = false;
      _stack.removeLast();
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final page = _stack.last;
    final current = ValueKey(_stack.length);

    final switcher = AnimatedSwitcher(
      // A crossfade is not motion, so it keeps its length when reduce
      // motion is on (docs/06 — Motion).
      duration: LumeMotion.base,
      switchInCurve: LumeMotion.baseCurve,
      switchOutCurve: LumeMotion.baseCurve,
      layoutBuilder: (currentChild, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?currentChild],
      ),
      transitionBuilder: (child, animation) {
        if (reduceMotion) {
          return FadeTransition(opacity: animation, child: child);
        }
        // Incoming page enters from the side it was pushed or popped
        // from; the outgoing one (animation running in reverse) leaves
        // the other way.
        final incoming = child.key == current;
        final from = (incoming == _forward) ? 1.0 : -1.0;
        return SlideTransition(
          position: Tween(
            begin: Offset(from, 0),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        );
      },
      child: KeyedSubtree(
        key: current,
        child: _PageView(page: page, onBack: _stack.length > 1 ? pop : null),
      ),
    );

    return _PanelScope(
      state: this,
      // The card grows or shrinks to the new page; with reduce motion on it
      // just takes the new size.
      child: reduceMotion
          ? switcher
          : AnimatedSize(
              duration: LumeMotion.base,
              curve: LumeMotion.baseCurve,
              alignment: Alignment.topCenter,
              child: switcher,
            ),
    );
  }
}

class _PanelScope extends InheritedWidget {
  const _PanelScope({required this.state, required super.child});

  final PanelNavigatorState state;

  @override
  bool updateShouldNotify(_PanelScope oldWidget) => false;
}

class _PageView extends StatelessWidget {
  const _PageView({required this.page, required this.onBack});

  final PanelPage page;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final title = page.title;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              LumeSpacing.md,
              LumeSpacing.sm,
              LumeSpacing.md,
              0,
            ),
            child: PanelHeader(
              title: title,
              onBack: onBack,
              action: page.action,
            ),
          ),
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              LumeSpacing.xl,
              title == null ? LumeSpacing.xl : LumeSpacing.xs,
              LumeSpacing.xl,
              LumeSpacing.xl,
            ),
            child: Builder(builder: page.builder),
          ),
        ),
      ],
    );
  }
}
