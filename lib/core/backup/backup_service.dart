import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';

class BackupInspection {
  final DateTime createdAt;
  final int databaseVersion;
  final int libraryFileCount;
  final int uncompressedBytes;

  const BackupInspection({
    required this.createdAt,
    required this.databaseVersion,
    required this.libraryFileCount,
    required this.uncompressedBytes,
  });

  String get sizeLabel {
    if(uncompressedBytes<1024*1024)return '${(uncompressedBytes/1024).toStringAsFixed(0)} KB';
    return '${(uncompressedBytes/(1024*1024)).toStringAsFixed(1)} MB';
  }
}

class _ValidatedBackup {
  final Map<String,List<int>> files;
  final BackupInspection inspection;

  const _ValidatedBackup({
    required this.files,
    required this.inspection,
  });
}

class BackupService {
  BackupService();
  static final instance=BackupService();

  static const String formatName='self-impromptu-backup';
  static const int formatVersion=1;
  static const int maximumArchiveBytes=256*1024*1024;
  static const int maximumExpandedBytes=512*1024*1024;
  static const int maximumSingleFileBytes=200*1024*1024;
  static const int maximumFileCount=1200;
  static const String databaseArchivePath='database/self_impromptu.db';
  static const String manifestPath='manifest.json';

  Future<Directory> _libraryDirectory() async {
    final docs=await getApplicationDocumentsDirectory();
    final directory=Directory(p.join(docs.path,'library'));
    await directory.create(recursive:true);
    return directory;
  }

  Future<Directory> _backupDirectory() async {
    final docs=await getApplicationDocumentsDirectory();
    final directory=Directory(p.join(docs.path,'backups'));
    await directory.create(recursive:true);
    return directory;
  }

  String _stamp([DateTime? value]) {
    final d=(value??DateTime.now()).toUtc();
    return '${d.year.toString().padLeft(4,'0')}${d.month.toString().padLeft(2,'0')}${d.day.toString().padLeft(2,'0')}-${d.hour.toString().padLeft(2,'0')}${d.minute.toString().padLeft(2,'0')}${d.second.toString().padLeft(2,'0')}';
  }

  String _hash(List<int> bytes)=>sha256.convert(bytes).toString();

  Future<File> createBackup() async {
    final databasePath=await AppDatabase.databasePath;
    final databaseFile=File(databasePath);
    if(!await databaseFile.exists()){
      // Opening the database creates its schema on a first launch.
      await AppDatabase.instance.database;
    }

    // Checkpoint and close SQLite so the archive includes committed WAL data.
    await AppDatabase.instance.close();
    if(!await databaseFile.exists())throw StateError('The local database file could not be found.');

    final dbBytes=await databaseFile.readAsBytes();
    if(dbBytes.length>maximumSingleFileBytes)throw StateError('The database is too large for this backup format.');

    final entries=<ArchiveFile>[];
    final libraryManifest=<Map<String,Object?>>[];
    var totalBytes=dbBytes.length;
    entries.add(ArchiveFile(databaseArchivePath,dbBytes.length,dbBytes));

    final library=await _libraryDirectory();
    await for(final entity in library.list(recursive:true,followLinks:false)){
      if(entity is! File)continue;
      final type=await FileSystemEntity.type(entity.path,followLinks:false);
      if(type!=FileSystemEntityType.file)continue;
      final relative=p.relative(entity.path,from:library.path).split(p.separator).join('/');
      if(!_safeRelativePath(relative))throw StateError('A library file has an unsafe path.');
      final bytes=await entity.readAsBytes();
      if(bytes.length>maximumSingleFileBytes)throw StateError('Library file exceeds the backup file-size limit: ${p.basename(relative)}');
      totalBytes+=bytes.length;
      if(totalBytes>maximumExpandedBytes)throw StateError('Backup exceeds the 512 MB uncompressed limit.');
      final archivePath='library/$relative';
      entries.add(ArchiveFile(archivePath,bytes.length,bytes));
      libraryManifest.add({
        'path':archivePath,
        'size':bytes.length,
        'sha256':_hash(bytes),
      });
      if(entries.length>maximumFileCount)throw StateError('The library contains too many files for one backup.');
    }

    final createdAt=DateTime.now().toUtc();
    final manifest=<String,Object?>{
      'format':formatName,
      'format_version':formatVersion,
      'database_schema_version':AppDatabase.schemaVersion,
      'created_at':createdAt.toIso8601String(),
      'database':{
        'path':databaseArchivePath,
        'size':dbBytes.length,
        'sha256':_hash(dbBytes),
      },
      'library_files':libraryManifest,
      'uncompressed_bytes':totalBytes,
    };
    final manifestBytes=utf8.encode(jsonEncode(manifest));
    entries.add(ArchiveFile(manifestPath,manifestBytes.length,manifestBytes));

    final archive=Archive();
    for(final entry in entries){archive.addFile(entry);}
    final zipBytes=ZipEncoder().encodeBytes(archive);
    if(zipBytes.length>maximumArchiveBytes)throw StateError('The compressed backup exceeds 256 MB.');
    final directory=await _backupDirectory();
    final output=File(p.join(directory.path,'self-impromptu-${_stamp(createdAt)}.zip'));
    await output.writeAsBytes(zipBytes,flush:true);
    return output;
  }

  static bool isSafeArchivePath(String value) {
    if(value.isEmpty||value.startsWith('/')||value.startsWith('\\')||
      value.contains('\\')||value.contains(':')||value.contains('\u0000'))return false;
    final parts=value.split('/');
    return parts.every((part)=>part.isNotEmpty&&part!='.'&&part!='..');
  }

  bool _safeRelativePath(String value)=>isSafeArchivePath(value);

  Future<_ValidatedBackup> _decodeAndValidate(File file) async {
    if(!await file.exists())throw StateError('The selected backup file does not exist.');
    final compressed=await file.length();
    if(compressed<=0||compressed>maximumArchiveBytes)throw StateError('Backup file must be between 1 byte and 256 MB.');

    final bytes=await file.readAsBytes();
    var declaredEntries=0;
    var declaredExpandedBytes=0;
    final archive=ZipDecoder().decodeBytes(
      bytes,
      verify:true,
      callback:(entry){
        if(!entry.isFile)return;
        declaredEntries++;
        if(declaredEntries>maximumFileCount+2){
          throw StateError('Backup contains too many entries.');
        }
        if(entry.size<0||entry.size>maximumSingleFileBytes){
          throw StateError('Backup entry exceeds the file-size limit.');
        }
        declaredExpandedBytes+=entry.size;
        if(declaredExpandedBytes>maximumExpandedBytes){
          throw StateError('Backup expands beyond the 512 MB safety limit.');
        }
      },
    );
    if(archive.files.length>maximumFileCount+2)throw StateError('Backup contains too many entries.');

    final extracted=<String,List<int>>{};
    var expandedBytes=0;
    for(final entry in archive){
      if(entry.isSymbolicLink)throw StateError('Backup contains a symbolic link, which is not allowed.');
      if(!entry.isFile)continue;
      final name=entry.name;
      if(!_safeRelativePath(name))throw StateError('Backup contains an unsafe file path.');
      if(name!=manifestPath&&name!=databaseArchivePath&&!name.startsWith('library/')){
        throw StateError('Backup contains an unexpected file: $name');
      }
      if(extracted.containsKey(name))throw StateError('Backup contains duplicate entries.');
      if(entry.size<0||entry.size>maximumSingleFileBytes)throw StateError('Backup entry exceeds the file-size limit.');
      final content=entry.content;
      if(content.length!=entry.size)throw StateError('Backup entry size is inconsistent.');
      expandedBytes+=content.length;
      if(expandedBytes>maximumExpandedBytes)throw StateError('Backup expands beyond the 512 MB safety limit.');
      extracted[name]=List<int>.from(content);
    }

    final manifestBytes=extracted[manifestPath];
    final databaseBytes=extracted[databaseArchivePath];
    if(manifestBytes==null||databaseBytes==null)throw StateError('Backup is missing its manifest or database.');

    final decoded=jsonDecode(utf8.decode(manifestBytes));
    if(decoded is! Map<String,dynamic>)throw StateError('Backup manifest is invalid.');
    final manifest=decoded;
    if(manifest['format']!=formatName||manifest['format_version']!=formatVersion){
      throw StateError('This backup format is not supported by this version of Self Impromptu.');
    }

    final schema=(manifest['database_schema_version'] as num?)?.toInt();
    if(schema==null||schema<1||schema>AppDatabase.schemaVersion){
      throw StateError('Backup database version is not supported by this app.');
    }
    final dbInfo=manifest['database'];
    if(dbInfo is! Map<String,dynamic>||dbInfo['path']!=databaseArchivePath||
      dbInfo['size']!=databaseBytes.length||dbInfo['sha256']!=_hash(databaseBytes)){
      throw StateError('Database file checksum or size does not match the backup manifest.');
    }

    final libraryInfo=manifest['library_files'];
    if(libraryInfo is! List)throw StateError('Backup library index is invalid.');
    final expectedLibraryPaths=<String>{};
    for(final item in libraryInfo){
      if(item is! Map<String,dynamic>)throw StateError('Backup library entry is invalid.');
      final path=item['path'];
      if(path is! String||!path.startsWith('library/')||!_safeRelativePath(path)){
        throw StateError('Backup library path is invalid.');
      }
      if(!expectedLibraryPaths.add(path))throw StateError('Backup library index contains duplicate paths.');
      final content=extracted[path];
      if(content==null||item['size']!=content.length||item['sha256']!=_hash(content)){
        throw StateError('Library file checksum or size does not match: ${p.basename(path)}');
      }
    }

    final actualLibraryPaths=extracted.keys.where((k)=>k.startsWith('library/')).toSet();
    if(actualLibraryPaths.length!=expectedLibraryPaths.length||
      !actualLibraryPaths.containsAll(expectedLibraryPaths)){
      throw StateError('Backup library contents do not match the manifest.');
    }
    if(extracted.length!=expectedLibraryPaths.length+2){
      throw StateError('Backup contains entries that are not listed in its manifest.');
    }

    final createdAt=DateTime.tryParse(manifest['created_at'] as String? ?? '');
    if(createdAt==null)throw StateError('Backup creation date is invalid.');
    await _validateDatabaseBytes(databaseBytes,schema);

    return _ValidatedBackup(
      files:extracted,
      inspection:BackupInspection(
        createdAt:createdAt,
        databaseVersion:schema,
        libraryFileCount:expectedLibraryPaths.length,
        uncompressedBytes:expandedBytes,
      ),
    );
  }

  Future<void> _copyDirectory(Directory source,Directory destination) async {
    await destination.create(recursive:true);
    await for(final entity in source.list(recursive:true,followLinks:false)){
      final type=await FileSystemEntity.type(entity.path,followLinks:false);
      final relative=p.relative(entity.path,from:source.path);
      if(!_safeRelativePath(relative.split(p.separator).join('/')))continue;
      final target=p.join(destination.path,relative);
      if(type==FileSystemEntityType.directory){
        await Directory(target).create(recursive:true);
      }else if(type==FileSystemEntityType.file){
        final output=File(target);
        await output.parent.create(recursive:true);
        await File(entity.path).copy(output.path);
      }
    }
  }

  Future<void> _validateDatabaseBytes(List<int> bytes,int expectedVersion) async {
    final temp=await getTemporaryDirectory();
    final candidate=File(p.join(temp.path,'self-impromptu-validate-${DateTime.now().microsecondsSinceEpoch}.db'));
    await candidate.writeAsBytes(bytes,flush:true);
    Database? db;
    try{
      db=await openDatabase(candidate.path,readOnly:true,singleInstance:false);
      final integrity=await db.rawQuery('PRAGMA integrity_check');
      if(integrity.isEmpty||integrity.first.values.first!='ok'){
        throw StateError('SQLite integrity check failed for the backup.');
      }
      final actualVersion=await db.getVersion();
      if(actualVersion!=expectedVersion)throw StateError('Database schema version does not match the manifest.');
      final rows=await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table'");
      final names=rows.map((r)=>r['name'] as String).toSet();
      const required={'study_sessions','books','habits','habit_logs','workouts',
        'sleep_logs','projects','tasks','work_logs','goals','journal','settings'};
      if(!names.containsAll(required))throw StateError('Backup database is missing required application tables.');
    }finally{
      await db?.close();
      if(await candidate.exists())await candidate.delete();
    }
  }

  Future<BackupInspection> inspectBackup(File file) async =>
    (await _decodeAndValidate(file)).inspection;

  Future<void> restoreBackup(File file) async {
    // Validate the entire archive before touching the current app data.
    final incoming=await _decodeAndValidate(file);

    // Keep a full pre-restore archive so a failed replacement can be rolled back.
    final safetyBackup=await createBackup();
    final databasePath=await AppDatabase.databasePath;
    final library=await _libraryDirectory();
    final work=Directory(p.join((await getTemporaryDirectory()).path,
      'self-impromptu-restore-${DateTime.now().microsecondsSinceEpoch}'));
    final stagedLibrary=Directory(p.join(work.path,'library'));
    final stagedDatabase=File(p.join(work.path,'candidate.db'));
    await stagedLibrary.create(recursive:true);
    await work.create(recursive:true);
    await stagedDatabase.writeAsBytes(incoming.files[databaseArchivePath]!,flush:true);

    for(final entry in incoming.files.entries){
      if(!entry.key.startsWith('library/'))continue;
      final relative=entry.key.substring('library/'.length);
      if(!_safeRelativePath(relative))throw StateError('Unsafe library path in validated backup.');
      final destination=File(p.join(stagedLibrary.path,relative));
      await destination.parent.create(recursive:true);
      await destination.writeAsBytes(entry.value,flush:true);
    }

    await _validateDatabaseBytes(incoming.files[databaseArchivePath]!,
      incoming.inspection.databaseVersion);

    final oldLibrary=Directory('${library.path}.restore-old');
    final stagedLibrarySwap=Directory('${library.path}.restore-new');
    final oldDatabase=File('${databasePath}.restore-old');
    final stagedDatabaseSwap=File('${databasePath}.restore-new');
    var databaseReplaced=false;
    var libraryReplaced=false;
    try{
      await AppDatabase.instance.close();
      for(final suffix in ['-wal','-shm']){
        final sidecar=File('$databasePath$suffix');
        if(await sidecar.exists())await sidecar.delete();
      }

      if(await stagedDatabaseSwap.exists())await stagedDatabaseSwap.delete();
      await stagedDatabase.copy(stagedDatabaseSwap.path);

      if(await stagedLibrarySwap.exists())await stagedLibrarySwap.delete(recursive:true);
      await _copyDirectory(stagedLibrary,stagedLibrarySwap);

      final currentDb=File(databasePath);
      if(await oldDatabase.exists())await oldDatabase.delete();
      if(await currentDb.exists())await currentDb.rename(oldDatabase.path);
      await stagedDatabaseSwap.rename(databasePath);
      databaseReplaced=true;

      if(await oldLibrary.exists())await oldLibrary.delete(recursive:true);
      if(await library.exists())await library.rename(oldLibrary.path);
      await stagedLibrarySwap.rename(library.path);
      libraryReplaced=true;

      // Opening applies all database migrations from the backup's version to the installed app's version.
      final restoredDb=await AppDatabase.instance.database;
      if(await restoredDb.getVersion()!=AppDatabase.schemaVersion){
        throw StateError('Restored database did not migrate to the current schema version.');
      }

      // Cleanup is best-effort. A cleanup failure must not undo a successful restore.
      try{if(await oldLibrary.exists())await oldLibrary.delete(recursive:true);}catch(_){}
      try{if(await oldDatabase.exists())await oldDatabase.delete();}catch(_){}
    }catch(error){
      try{
        await AppDatabase.instance.close();
        if(databaseReplaced){
          final failedDb=File(databasePath);
          if(await failedDb.exists())await failedDb.delete();
        }
        if(await stagedDatabaseSwap.exists())await stagedDatabaseSwap.delete();
        if(await oldDatabase.exists()){
          final current=File(databasePath);
          if(await current.exists())await current.delete();
          await oldDatabase.rename(databasePath);
        }
        if(libraryReplaced&&await library.exists()){
          await library.delete(recursive:true);
        }
        if(await oldLibrary.exists()){
          if(await library.exists())await library.delete(recursive:true);
          await oldLibrary.rename(library.path);
        }
        await AppDatabase.instance.database;
      }catch(rollbackError){
        throw StateError('Restore failed: $error. Automatic rollback also failed: $rollbackError. A safety backup was kept at ${safetyBackup.path}.');
      }
      throw StateError('Restore failed and the previous data was recovered. Safety backup: ${safetyBackup.path}. Cause: $error');
    }finally{
      if(await work.exists())await work.delete(recursive:true);
      if(await stagedLibrary.exists())await stagedLibrary.delete(recursive:true);
    }
  }
}
