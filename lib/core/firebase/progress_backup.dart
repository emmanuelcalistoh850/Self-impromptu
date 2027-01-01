import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../database/app_database.dart';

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
}
