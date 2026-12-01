import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'features/auth/presentation/auth_controller.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/home/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? firebaseError;
  try {
    await Firebase.initializeApp();
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  } catch (e) {
    firebaseError = e.toString();
  }

  runApp(ProviderScope(child: KossiTeedoApp(firebaseError: firebaseError)));
}

class KossiTeedoApp extends ConsumerWidget {
  final String? firebaseError;
  const KossiTeedoApp({super.key, this.firebaseError});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (firebaseError != null) {
      return MaterialApp(
        title: 'Kossi Tèedo',
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Firebase non configuré.\nAjoute google-services.json dans android/app/.\n\nDétail: $firebaseError',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }

    final authState = ref.watch(authStateProvider);
    return MaterialApp(
      title: 'Kossi Tèedo',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: Colors.teal,
      ),
      home: authState.when(
        data: (user) => user == null ? const LoginScreen() : const HomeShell(),
        loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (e, _) => Scaffold(body: Center(child: Text('Erreur: $e'))),
      ),
    );
  }
}
