import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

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
              const Text('Your local progress remains on this device. Cloud synchronization is not yet enabled.'),
              const SizedBox(height: 16),
              OutlinedButton(onPressed: busy ? null : () => run((a) => a.signOut()), child: const Text('Sign out')),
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
