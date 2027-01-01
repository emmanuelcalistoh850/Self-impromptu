import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'progress_backup.dart';

/// Foreground-only, best-effort backup. No background execution guarantee.
class AutoBackup with WidgetsBindingObserver {
  static final instance = AutoBackup._();
  AutoBackup._();
  Timer? _timer;
  StreamSubscription<User?>? _auth;
  bool _running = false;
  final status = ValueNotifier<String>('Automatic backup is not yet enabled.');

  void start() {
    if (Firebase.apps.isEmpty || _auth != null) return;
    WidgetsBinding.instance.addObserver(this);
    _auth = FirebaseAuth.instance.authStateChanges().listen((user) {
      _timer?.cancel();
      if (user == null) {
        status.value = 'Sign in to use cloud backup.';
      } else {
        _schedule();
        unawaited(check());
      }
    });
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => unawaited(check()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _schedule();
      unawaited(check());
    } else {
      _timer?.cancel();
    }
  }

  Future<void> check() async {
    if (_running || FirebaseAuth.instance.currentUser == null) return;
    _running = true;
    try {
      await ProgressBackup.upload(automatic: true);
      status.value = 'Automatic backup check completed. Enable it by backing up or restoring once.';
    } catch (e) {
      status.value = 'Backup pending or blocked: $e';
    } finally { _running = false; }
  }
}
