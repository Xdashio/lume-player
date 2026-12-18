// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'video_dao.dart';

// ignore_for_file: type=lint
mixin _$VideoDaoMixin on DatabaseAccessor<AppDatabase> {
  $VideoFoldersTable get videoFolders => attachedDatabase.videoFolders;
  $VideoItemsTable get videoItems => attachedDatabase.videoItems;
  $MediaFilesTable get mediaFiles => attachedDatabase.mediaFiles;
  VideoDaoManager get managers => VideoDaoManager(this);
}

class VideoDaoManager {
  final _$VideoDaoMixin _db;
  VideoDaoManager(this._db);
  $$VideoFoldersTableTableManager get videoFolders =>
      $$VideoFoldersTableTableManager(_db.attachedDatabase, _db.videoFolders);
  $$VideoItemsTableTableManager get videoItems =>
      $$VideoItemsTableTableManager(_db.attachedDatabase, _db.videoItems);
  $$MediaFilesTableTableManager get mediaFiles =>
      $$MediaFilesTableTableManager(_db.attachedDatabase, _db.mediaFiles);
}
