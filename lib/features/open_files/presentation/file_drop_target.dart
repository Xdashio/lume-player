import 'dart:async';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/features/open_files/presentation/open_files_scope.dart';
import 'package:material_ui/material_ui.dart';

/// Builds the drop target's child; [dragging] is true while files hover.
typedef DropChildBuilder = Widget Function(BuildContext context, bool dragging);

/// Takes files dropped from the desktop and opens them (desktop_drop).
///
/// Used on Home and on the player (docs/07, docs/08 — Drop video,
/// Drop subtitle).
class FileDropTarget extends ConsumerStatefulWidget {
  /// Creates a drop target around [builder]'s child.
  const FileDropTarget({required this.builder, super.key});

  /// Builds the child, told whether files are being dragged over it.
  final DropChildBuilder builder;

  @override
  ConsumerState<FileDropTarget> createState() => _FileDropTargetState();
}

class _FileDropTargetState extends ConsumerState<FileDropTarget> {
  bool _dragging = false;

  void _setDragging(bool value) {
    if (_dragging != value) setState(() => _dragging = value);
  }

  Future<void> _onDone(DropDoneDetails details) async {
    _setDragging(false);
    for (final item in details.files) {
      // macOS sandbox: files from outside the app need a bookmark opened.
      final bookmark = item.extraAppleBookmark;
      if (bookmark != null && bookmark.isNotEmpty) {
        await DesktopDrop.instance.startAccessingSecurityScopedResource(
          bookmark: bookmark,
        );
      }
    }
    if (!mounted) return;
    final paths = [for (final item in details.files) item.path];
    await openDroppedFiles(context, ref, paths);
  }

  @override
  Widget build(BuildContext context) {
    return DropTarget(
      onDragEntered: (_) => _setDragging(true),
      onDragExited: (_) => _setDragging(false),
      onDragDone: (details) => unawaited(_onDone(details)),
      child: widget.builder(context, _dragging),
    );
  }
}
