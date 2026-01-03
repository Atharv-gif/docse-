import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../screens/login_screen.dart';
import '../screens/home_screen.dart';
import '../screens/main_scaffold.dart';

class AuthGate extends StatelessWidget {
  final ValueNotifier<ThemeMode> themeNotifier;

  const AuthGate({super.key, required this.themeNotifier});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          return MainScaffold(themeNotifier: themeNotifier);
        }

        return LoginScreen(themeNotifier: themeNotifier);
      },
    );
  }
}
