import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:crypto/crypto.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../database/app_database.dart';
import '../backup/backup_service.dart';

/// Progress only: imported book files are not uploaded.
class ProgressBackup {
  // Parent tables precede dependent rows for foreign-key-safe restore.
  // Reverse iteration then deletes child rows before their parents.
  static const tables = [
    'study_sessions', 'books', 'habits', 'habit_logs',
    'fitness_program_enrollments', 'fitness_program_sessions', 'workouts',
    'fitness_exercise_logs', 'fitness_measurements', 'fitness_benchmarks',
    'sleep_logs', 'projects', 'tasks', 'subtasks', 'work_logs',
    'goals', 'milestones', 'journal', 'settings',
  ];

  static Future<File> _stateFile(String uid) async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, 'cloud-sync-${sha256.convert(utf8.encode(uid))}.json'));
  }

  static Future<Map<String, dynamic>?> _state(String uid) async {
    try {
      final file = await _stateFile(uid);
      if (!await file.exists()) return null;
      return jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    } catch (_) { return null; }
  }

  static Future<void> _saveState(String uid, String revision, String hash) async {
    final file = await _stateFile(uid);
    await file.writeAsString(jsonEncode({'revision': revision, 'hash': hash}), flush: true);
  }

  static Future<String> _capture() async {
    final db = await AppDatabase.instance.database;
    return db.transaction((txn) async {
      final rows = <String, Object?>{};
      for (final table in tables) {
        rows[table] = await txn.query(table, orderBy: table == 'settings' ? 'key' : 'id');
      }
      return jsonEncode({'schema': AppDatabase.schemaVersion, 'tables': rows});
    });
  }

  static int _generation = 0;

  static Future<void> disableAutomatic(String uid) async {
    _generation++;
    final file = await _stateFile(uid);
    if (await file.exists()) await file.delete();
  }

  static bool _uploading = false;
  static bool _restoring = false;

  /// Only sync after an explicit initial upload or restore on this device.
  /// A changed cloud revision stops automatic uploads until the user resolves it.
  static Future<void> upload({bool automatic = false}) async {
    if (_restoring) {
      if (automatic) return;
      throw StateError('A restore is in progress.');
    }
    if (_uploading) {
      if (automatic) return;
      throw StateError('A backup is already running. Try again shortly.');
    }
    _uploading = true;
    try {
      await _upload(automatic: automatic);
    } finally { _uploading = false; }
  }

  static Future<void> _upload({required bool automatic}) async {
    final generation = _generation;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in first.');
    final data = await _capture();
    final hash = sha256.convert(utf8.encode(data)).toString();
    final state = await _state(user.uid);
    if (automatic && (state == null || state['hash'] == hash)) return;
    // Firestore documents have a 1 MiB limit. Use bounded UTF-8 chunks.
    final bytes = utf8.encode(data);
    if (bytes.length > 6 * 1024 * 1024) {
      throw StateError('Progress exceeds the 6 MB cloud snapshot limit.');
    }
    final root = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final snapshot = root.collection('snapshots').doc();
    final expected = state?['revision'];
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final current = await transaction.get(root);
      if (automatic && current.data()?['latestSnapshot'] != expected) {
        throw StateError('Cloud progress changed on another device. Open Account to resolve the conflict.');
      }
    const chunkSize = 240000;
    var count = 0;
    for (var i = 0; i < bytes.length; i += chunkSize) {
      final end = i + chunkSize < bytes.length ? i + chunkSize : bytes.length;
      transaction.set(snapshot.collection('chunks').doc(count.toString()), {
        'data': base64Encode(bytes.sublist(i, end)),
      });
      count++;
    }
    transaction.set(snapshot, {
      'schema': AppDatabase.schemaVersion, 'chunks': count,
      'createdAt': FieldValue.serverTimestamp(),
    });
    transaction.set(root, {'latestSnapshot': snapshot.id,
      'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    });
    if (generation == _generation && FirebaseAuth.instance.currentUser?.uid == user.uid) {
      await _saveState(user.uid, snapshot.id, hash);
    }
  }

  /// Replaces local records after explicit confirmation by the caller.
  /// Book files are not included; retain only records whose files exist locally.
  static Future<void> restore() async {
    if (_restoring || _uploading) throw StateError('Backup or restore already in progress.');
    _restoring = true;
    try {
      await _restore();
    } finally { _restoring = false; }
  }

  static Future<void> _restore() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in first.');
    final root = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final doc = await root.get(const GetOptions(source: Source.server));
    final id = doc.data()?['latestSnapshot'];
    if (id is! String || id.isEmpty) throw StateError('No cloud snapshot found.');
    final snap = root.collection('snapshots').doc(id);
    final info = (await snap.get(const GetOptions(source: Source.server))).data();
    if (info == null || info['schema'] != AppDatabase.schemaVersion) {
      throw StateError('Snapshot schema is incompatible with this app.');
    }
    final count = info['chunks'];
    if (count is! int || count < 1 || count > 36) throw StateError('Invalid snapshot.');
    final bytes = <int>[];
    for (var i = 0; i < count; i++) {
      final chunk = (await snap.collection('chunks').doc(i.toString())
        .get(const GetOptions(source: Source.server))).data()?['data'];
      if (chunk is! String) throw StateError('Incomplete snapshot.');
      bytes.addAll(base64Decode(chunk));
      if (bytes.length > 6 * 1024 * 1024) throw StateError('Snapshot too large.');
    }
    final payload = jsonDecode(utf8.decode(bytes));
    if (payload is! Map || payload['schema'] != AppDatabase.schemaVersion ||
        payload['tables'] is! Map) throw StateError('Invalid snapshot.');
    final data = payload['tables'] as Map;
    for (final table in tables) {
      if (data[table] is! List) throw StateError('Missing table: $table');
    }
    // Keep a full local backup before any replacement.
    await BackupService.instance.createBackup();
    if (FirebaseAuth.instance.currentUser?.uid != user.uid) throw StateError('Account changed. Restore cancelled.');
    final db = await AppDatabase.instance.database;
    await db.transaction((txn) async {
      for (final table in tables.reversed) {
        await txn.delete(table);
      }
      for (final table in tables) {
        for (final row in data[table] as List) {
          if (row is! Map) throw StateError('Invalid record.');
          await txn.insert(table, Map<String, Object?>.from(row));
        }
      }
    });
    final hash = sha256.convert(utf8.encode(await _capture())).toString();
    await _saveState(user.uid, id, hash);
  }
}
