import 'package:file_selector/file_selector.dart';
import 'package:lume/core/media_files.dart';

/// Asks the user for video files. Faked in tests.
// One method today; more pickers (subtitles, folders) join it later.
// ignore: one_member_abstracts
abstract interface class FilePicker {
  /// Shows the system "open" dialog filtered to [videoExtensions].
  ///
  /// [label] names the filter in the dialog. Returns the chosen paths, or
  /// an empty list when the user cancels.
  Future<List<String>> pickVideos({required String label});
}

/// [FilePicker] backed by the system dialog (file_selector, docs/02).
class FileSelectorPicker implements FilePicker {
  /// Creates the picker.
  const FileSelectorPicker();

  @override
  Future<List<String>> pickVideos({required String label}) async {
    final files = await openFiles(
      acceptedTypeGroups: [
        XTypeGroup(label: label, extensions: videoExtensions),
      ],
    );
    return [for (final file in files) file.path];
  }
}
