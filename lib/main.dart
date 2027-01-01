import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/firebase/firebase_options.dart';
import 'core/firebase/auto_backup.dart';
import 'core/theme/app_theme.dart';
import 'core/notifications/notification_service.dart';
import 'app/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(options: androidFirebaseOptions);
  } catch (error) {
    debugPrint('Firebase initialisation skipped: $error');
  }
  try {
    await NotificationService.instance.initialize();
    await NotificationService.instance.syncAll();
  } catch (error) {
    debugPrint('Notification initialisation skipped: $error');
  }
  AutoBackup.instance.start();
  runApp(const SelfImpromptuApp());
}

class SelfImpromptuApp extends StatelessWidget {
  const SelfImpromptuApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Self Impromptu',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    home: const AppShell(),
  );
}
