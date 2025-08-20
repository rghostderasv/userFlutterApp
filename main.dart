// main.dart
import 'package:flutter/material.dart';
import 'pages/users_page.dart';
import 'pages/login_page.dart';
import 'services/api_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Users JWT',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      // ¡Aquí está el cambio! Ahora se llama ValidandoAutenticacion
      home: const ValidandoAutenticacion(),
    );
  }
}

class ValidandoAutenticacion extends StatefulWidget {
  const ValidandoAutenticacion({super.key});

  @override
  State<ValidandoAutenticacion> createState() => _ValidandoAutenticacionState();
}

class _ValidandoAutenticacionState extends State<ValidandoAutenticacion> {
  final ApiService _apiService = ApiService();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _apiService.isTokenValid(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final bool isLoggedIn = snapshot.data ?? false;
        return isLoggedIn ? const UsersPage() : const LoginPage();
      },
    );
  }
}

