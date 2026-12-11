// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'media_dao.dart';

// ignore_for_file: type=lint
mixin _$MediaDaoMixin on DatabaseAccessor<AppDatabase> {
  $MediaFilesTable get mediaFiles => attachedDatabase.mediaFiles;
  $MediaPrefsTable get mediaPrefs => attachedDatabase.mediaPrefs;
  $ExternalSubtitlesTable get externalSubtitles =>
      attachedDatabase.externalSubtitles;
  MediaDaoManager get managers => MediaDaoManager(this);
}

class MediaDaoManager {
  final _$MediaDaoMixin _db;
  MediaDaoManager(this._db);
  $$MediaFilesTableTableManager get mediaFiles =>
      $$MediaFilesTableTableManager(_db.attachedDatabase, _db.mediaFiles);
  $$MediaPrefsTableTableManager get mediaPrefs =>
      $$MediaPrefsTableTableManager(_db.attachedDatabase, _db.mediaPrefs);
  $$ExternalSubtitlesTableTableManager get externalSubtitles =>
      $$ExternalSubtitlesTableTableManager(
        _db.attachedDatabase,
        _db.externalSubtitles,
      );
}
