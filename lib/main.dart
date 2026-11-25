import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'screens/login_screen.dart';

// Ponto de entrada: prepara o Flutter e aguarda o Firebase antes de mostrar as telas.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const AppGado());
}

/// Configuração global da interface e escolha da tela inicial.
class AppGado extends StatelessWidget {
  const AppGado({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'App Gado',
      home: const LoginScreen(),
    );
  }
}
