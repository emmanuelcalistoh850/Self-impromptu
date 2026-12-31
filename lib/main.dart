import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'app/shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
