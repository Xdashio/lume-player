import 'package:file_selector/file_selector.dart';
import 'package:lume/core/media_files.dart';

/// Asks the user for files. Faked in tests.
abstract interface class FilePicker {
  /// Shows the system "open" dialog filtered to [videoExtensions].
  ///
  /// [label] names the filter in the dialog. Returns the chosen paths, or
  /// an empty list when the user cancels.
  Future<List<String>> pickVideos({required String label});

  /// Shows the system "open" dialog filtered to [subtitleExtensions].
  Future<List<String>> pickSubtitles({required String label});

  /// Shows the system folder dialog. Returns the folder, or null when the
  /// user cancels.
  Future<String?> pickFolder();

  /// Shows the system "open" dialog for an `.m3u` playlist. Returns the
  /// chosen file, or null when the user cancels (P6-04).
  Future<String?> pickPlaylistFile({required String label});

  /// Shows the system "save" dialog suggested to be [suggestedName] for
  /// an `.m3u` playlist. Returns the chosen path, or null when the user
  /// cancels (P6-04).
  Future<String?> savePlaylistFile({required String suggestedName});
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

  @override
  Future<List<String>> pickSubtitles({required String label}) async {
    final files = await openFiles(
      acceptedTypeGroups: [
        XTypeGroup(label: label, extensions: subtitleExtensions),
      ],
    );
    return [for (final file in files) file.path];
  }

  @override
  Future<String?> pickFolder() => getDirectoryPath();

  @override
  Future<String?> pickPlaylistFile({required String label}) async {
    final file = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(label: label, extensions: playlistExtensions),
      ],
    );
    return file?.path;
  }

  @override
  Future<String?> savePlaylistFile({required String suggestedName}) async {
    final location = await getSaveLocation(
      acceptedTypeGroups: [
        const XTypeGroup(label: 'M3U', extensions: playlistExtensions),
      ],
      suggestedName: suggestedName,
    );
    return location?.path;
  }
}

/// The file extensions a playlist file uses (P6-04).
const playlistExtensions = ['m3u', 'm3u8'];
