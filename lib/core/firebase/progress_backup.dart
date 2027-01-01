import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../database/app_database.dart';
import '../backup/backup_service.dart';

/// Progress only: imported book files are not uploaded.
class ProgressBackup {
  static const tables = [
    'study_sessions', 'books', 'habits', 'habit_logs', 'workouts',
    'sleep_logs', 'projects', 'tasks', 'subtasks', 'work_logs',
    'goals', 'milestones', 'journal', 'settings',
  ];

  static Future<void> upload() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in first.');
    final db = await AppDatabase.instance.database;
    final data = await db.transaction((txn) async {
      final rows = <String, Object?>{};
      for (final table in tables) {
        rows[table] = await txn.query(table);
      }
      return jsonEncode({'schema': AppDatabase.schemaVersion, 'tables': rows});
    });
    // Firestore documents have a 1 MiB limit. Use bounded UTF-8 chunks.
    final bytes = utf8.encode(data);
    if (bytes.length > 8 * 1024 * 1024) {
      throw StateError('Progress exceeds the 8 MB cloud snapshot limit.');
    }
    final root = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final snapshot = root.collection('snapshots').doc();
    final batch = FirebaseFirestore.instance.batch();
    const chunkSize = 240000;
    var count = 0;
    for (var i = 0; i < bytes.length; i += chunkSize) {
      final end = i + chunkSize < bytes.length ? i + chunkSize : bytes.length;
      batch.set(snapshot.collection('chunks').doc(count.toString()), {
        'data': base64Encode(bytes.sublist(i, end)),
      });
      count++;
    }
    batch.set(snapshot, {
      'schema': AppDatabase.schemaVersion, 'chunks': count,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(root, {'latestSnapshot': snapshot.id,
      'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    await batch.commit().timeout(const Duration(seconds: 30));
  }

  /// Replaces local records after explicit confirmation by the caller.
  /// Book files are not included; retain only records whose files exist locally.
  static Future<void> restore() async {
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
      if (bytes.length > 8 * 1024 * 1024) throw StateError('Snapshot too large.');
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
  }
}
