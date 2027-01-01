import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../core/firebase/progress_backup.dart';
import '../../core/firebase/auto_backup.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool register = false;
  bool busy = false;
  bool obscure = true;
  String? message;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function(FirebaseAuth) action) async {
    if (busy) return;
    setState(() { busy = true; message = null; });
    try {
      if (Firebase.apps.isEmpty) throw StateError('Firebase is unavailable.');
      await action(FirebaseAuth.instance);
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => message = e.message ?? e.code);
    } on StateError catch (e) {
      if (mounted) setState(() => message = e.message.toString());
    } catch (_) {
      if (mounted) setState(() => message = 'Account service unavailable. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> submit() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      setState(() => message = 'Enter your email and password.');
      return;
    }
    await run((auth) async {
      if (register) {
        await auth.createUserWithEmailAndPassword(email: email.text.trim(), password: password.text);
      } else {
        await auth.signInWithEmailAndPassword(email: email.text.trim(), password: password.text);
      }
      password.clear();
    });
  }

  Future<void> cloudAction(bool restore) async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Text(restore ? 'Restore cloud progress?' : 'Back up progress?'),
      content: Text(restore
        ? 'This replaces local records with the cloud snapshot. A local safety backup is created first. Book files are not included; restore them separately.'
        : 'Upload this device’s progress to this account? This replaces the latest cloud snapshot. Book files are not included.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Continue')),
      ],
    ));
    if (confirmed != true || !mounted) return;
    await run((auth) async {
      if (restore) { await ProgressBackup.restore(); } else { await ProgressBackup.upload(); }
      if (mounted) setState(() => message = restore
        ? 'Progress restored. Restart the app to refresh all screens.'
        : 'Cloud snapshot uploaded.');
    });
  }

  Future<void> reset() async {
    if (email.text.trim().isEmpty) {
      setState(() => message = 'Enter your email first.');
      return;
    }
    await run((auth) async {
      await auth.sendPasswordResetEmail(email: email.text.trim());
      if (mounted) setState(() => message = 'If the account exists, a reset email will be sent.');
    });
  }

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) {
      return const Scaffold(body: Center(child: Text('Account service unavailable. Local data remains available.')));
    }
    final auth = FirebaseAuth.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: StreamBuilder<User?>(
        stream: auth.authStateChanges(),
        builder: (context, snapshot) {
          final user = snapshot.data;
          return ListView(padding: const EdgeInsets.all(20), children: [
            if (user != null) ...[
              Text('Signed in: ${user.email ?? "Account"}', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              const Text('Cloud snapshots include progress records, not imported book files. Back up or restore once to enable automatic foreground backups.'),
              ValueListenableBuilder<String>(valueListenable: AutoBackup.instance.status, builder: (_, value, __) => Text(value)),
              const SizedBox(height: 12),
              FilledButton(onPressed: busy ? null : () => cloudAction(false), child: const Text('Back up to cloud')),
              OutlinedButton(onPressed: busy ? null : () => cloudAction(true), child: const Text('Restore from cloud')),
              const SizedBox(height: 16),
              OutlinedButton(onPressed: busy ? null : () => run((a) async {
                final uid = a.currentUser?.uid;
                if (uid != null) await ProgressBackup.disableAutomatic(uid);
                await a.signOut();
              }), child: const Text('Sign out')),
            ] else ...[
              Text(register ? 'Create account' : 'Sign in', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 16),
              TextField(controller: email, keyboardType: TextInputType.emailAddress, autocorrect: false,
                decoration: const InputDecoration(labelText: 'Email')),
              TextField(controller: password, obscureText: obscure, autocorrect: false,
                decoration: InputDecoration(labelText: 'Password', suffixIcon: IconButton(
                  onPressed: () => setState(() => obscure = !obscure),
                  icon: Icon(obscure ? Icons.visibility : Icons.visibility_off)))),
              const SizedBox(height: 16),
              FilledButton(onPressed: busy ? null : submit, child: Text(register ? 'Register' : 'Sign in')),
              TextButton(onPressed: busy ? null : () => setState(() { register = !register; message = null; }),
                child: Text(register ? 'Already registered? Sign in' : 'Create an account')),
              if (!register) TextButton(onPressed: busy ? null : reset, child: const Text('Forgot password?')),
            ],
            if (busy) const LinearProgressIndicator(),
            if (message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(message!)),
          ]);
        },
      ),
    );
  }
}
