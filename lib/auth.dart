
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'main.dart' show Home;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'AIzaSyAKLU9OImjvwq8Ti4c8iX0rs7Mh68R8T9E',
      appId: '1:556326236519:android:eb26aad7e1bec8e4d43fc2',
      messagingSenderId: '556326236519',
      projectId: 'edu-app-893c7',
    ),
  );
  runApp(MaterialApp(
    title: 'ትምህርት',
    theme: ThemeData(colorSchemeSeed: const Color(0xFF1B5E4B)),
    home: StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (snap.data == null) return const Login();
        return Scaffold(
          body: const Home(),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => FirebaseAuth.instance.signOut(),
            label: const Text('ውጣ'),
            icon: const Icon(Icons.logout),
          ),
        );
      },
    ),
  ));
}

class Login extends StatefulWidget {
  const Login({super.key});
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool signUp = false, busy = false;

  Future<void> submit() async {
    setState(() => busy = true);
    try {
      final auth = FirebaseAuth.instance;
      if (signUp) {
        await auth.createUserWithEmailAndPassword(
            email: email.text.trim(), password: password.text);
      } else {
        await auth.signInWithEmailAndPassword(
            email: email.text.trim(), password: password.text);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message ?? e.code)));
      }
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(signUp ? 'ይመዝገቡ' : 'ይግቡ')),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email')),
          TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: 'Password (ቢያንስ 6 ፊደል)')),
          const SizedBox(height: 24),
          FilledButton(
              onPressed: busy ? null : submit,
              child: Text(signUp ? 'Sign up' : 'Login')),
          TextButton(
              onPressed: () => setState(() => signUp = !signUp),
              child: Text(signUp ? 'account አለኝ' : 'አዲስ account ፍጠር')),
        ]),
      );
}
